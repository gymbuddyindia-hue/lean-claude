# Lean Claude. Copyright 2026 GymBuddy India Software Studio. MIT licence, see LICENSE.
# The long-session guard for Windows without Node.js. Same behaviour as
# ../guard.js, which explains it. Never blocks a prompt; any error exits silently.
$ErrorActionPreference = 'Stop'
function Get-Setting($value, $fallback) { $n = 0; if ([int]::TryParse($value, [ref]$n) -and $n -gt 0) { $n } else { $fallback } }
function Get-Whole($x) { [math]::Floor($x + 0.5) }

# Size, time and model of the last main-conversation response.
function Get-LastUsage($file) {
  $fs = New-Object IO.FileStream($file, 'Open', 'Read', 'ReadWrite, Delete')
  try {
    $len = [int][math]::Min($fs.Length, 4MB)
    [void]$fs.Seek(-$len, 'End')
    $buf = New-Object byte[] $len
    $got = 0
    while ($got -lt $len) { $r = $fs.Read($buf, $got, $len - $got); if ($r -le 0) { break }; $got += $r }
  } finally { $fs.Close() }
  $lines = [Text.Encoding]::UTF8.GetString($buf, 0, $got).Split("`n")
  for ($i = $lines.Length - 1; $i -ge 0; $i--) {
    if (-not ($lines[$i].Contains('"compact_boundary"') -or $lines[$i].Contains('"usage"'))) { continue }
    try { $d = ConvertFrom-Json $lines[$i] } catch { continue }
    if ($d.isSidechain) { continue }
    if ($d.subtype -eq 'compact_boundary') { return $null }
    $u = $d.message.usage
    if (-not $u) { continue }
    $passes = @($u.iterations | Where-Object { $_ -and $_.type -eq 'message' })
    if ($passes.Count) { $u = $passes[-1] }
    $tokens = [long]$u.input_tokens + [long]$u.cache_creation_input_tokens + [long]$u.cache_read_input_tokens
    if (-not $tokens) { continue }
    return @{ tokens = $tokens; at = $d.timestamp; model = [string]$d.message.model }
  }
}

try {
  $in = New-Object IO.StreamReader([Console]::OpenStandardInput(), (New-Object Text.UTF8Encoding $false))
  $j = ConvertFrom-Json $in.ReadToEnd()
  if ($j.agent_id -or -not $j.transcript_path -or $j.prompt -match '^\s*/') { exit 0 }
  $last = Get-LastUsage $j.transcript_path
  if (-not $last) { exit 0 }
  $tokens = $last.tokens

  $win = $j.context_window.context_window_size
  if (-not ($win -gt 0)) { $win = if ($env:CLAUDE_CODE_DISABLE_1M_CONTEXT -eq '1' -or $last.model -match '-4-[0-6](\b|-)') { 200000 } else { 1000000 } }
  $nudge = [math]::Min((Get-Setting $env:LEAN_NUDGE_TOKENS 150000), $win * 0.6)
  $strong = [math]::Max($nudge, [math]::Min((Get-Setting $env:LEAN_STRONG_TOKENS 250000), $win * 0.8))
  $k = Get-Whole ($tokens / 1000)
  $inv = [Globalization.CultureInfo]::InvariantCulture
  $hours = 0
  try { $hours = ([DateTimeOffset]::UtcNow - [DateTimeOffset]::Parse($last.at, $inv)).TotalHours } catch {}
  $notes = @()

  if ($tokens -ge 60000 -and $hours -ge 1) {
    $gap = if ($hours -lt 48) { $hours.ToString('F1', $inv) + ' hours' } else { "$(Get-Whole ($hours / 24)) days" }
    $notes += "This session sat idle for $gap, so its ${k}k tokens are being re-read at full price. Next time, run /lean:save before a long break and start fresh after it."
  }

  if ($tokens -ge $nudge) {
    $dir = if ($env:CLAUDE_PLUGIN_DATA) { $env:CLAUDE_PLUGIN_DATA } else { Join-Path ([IO.Path]::GetTempPath()) 'lean-claude' }
    $id = ([string]$j.session_id) -replace '[^\w-]', ''
    if (-not $id) { $id = 'unknown' }
    $file = Join-Path $dir "$id.txt"
    $seen = 0
    try { $seen = [long][IO.File]::ReadAllText($file) } catch {}
    if ($tokens -lt $seen - 50000) { $seen = 0 }
    if (-not $seen -or ($tokens -ge $strong -and $seen -lt $strong) -or $tokens -ge $seen + 50000) {
      [void][IO.Directory]::CreateDirectory($dir)
      [IO.File]::WriteAllText($file, "$tokens")
      $notes += if ($tokens -ge $strong) {
        "This session is at ${k}k tokens and every message re-sends all of it. Finish the current step, then /lean:save, /clear, /lean:resume."
      } else { "This session is at ${k}k tokens. When this task is done, run /lean:save, then /clear." }
    }
  }

  if ($notes.Count) {
    $text = $notes -join ' '
    # Only plain text goes in, so the JSON needs no escaping.
    [Console]::Out.Write('{"systemMessage":"Lean Claude: ' + $text + '","hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"Session-length note: ' + $text +
      " Do the user's request in full as normal, then tell the user this in one short closing line. These are commands only the user can type: never offer or claim to run them yourself. Do not cut the work short because of it." + '"}}')
  }
} catch {}
exit 0
