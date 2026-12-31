# Lean Claude: one-paste installer for Windows.
# Copyright 2026 GymBuddy India Software Studio. MIT licence, see LICENSE.
#   irm https://gymbuddyindia.com/lean.ps1 | iex
# Shows what it will do and asks once. Every file it edits is copied first.
function Install-LeanClaude {
  $ErrorActionPreference = 'Stop'
  $ProgressPreference = 'SilentlyContinue'
  $repo = 'https://codeload.github.com/gymbuddyindia-hue/lean-claude/zip/refs/heads/main'
  $cfg = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $env:USERPROFILE '.claude' }
  $dest = Join-Path $cfg 'lean-claude'
  $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
  $tmp = $null

  function Find-Claude {
    $c = Get-Command claude -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($c) { return $c.Source }
    $p = Join-Path $env:USERPROFILE '.local\bin\claude.exe'
    if (Test-Path -LiteralPath $p) { return $p }
  }
  # Runs Claude Code and stops on failure, showing its output only then.
  function Invoke-Claude {
    $ErrorActionPreference = 'Continue'
    $out = & $claude @args 2>&1 | ForEach-Object { "$_" } | Out-String
    if ($LASTEXITCODE -ne 0) { throw "claude $args failed:`n$out" }
  }
  # Text of a file and whether it starts with a byte order mark. Fails if it is not UTF-8.
  function Read-Text($path) {
    $b = [IO.File]::ReadAllBytes($path)
    $bom = $b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF
    $skip = if ($bom) { 3 } else { 0 }
    @{ text = (New-Object Text.UTF8Encoding($false, $true)).GetString($b, $skip, $b.Length - $skip); bom = $bom }
  }
  function Backup($path) {
    if (Test-Path -LiteralPath $path) { Copy-Item -LiteralPath $path "$path.bak-$stamp"; Write-Host "  Backup: $path.bak-$stamp" }
  }
  function Save-Text($path, $text, $bom) {
    [IO.File]::WriteAllText($path, $text, (New-Object Text.UTF8Encoding([bool]$bom)))
  }

  try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $claude = Find-Claude
    Write-Host "`nLean Claude, by GymBuddy India Software Studio`n"
    Write-Host 'This will:'
    if (-not $claude) { Write-Host '  - install Claude Code, with the official installer from claude.ai' }
    Write-Host '  - add the Lean Claude plugin to Claude Code'
    Write-Host "  - add a short block of working rules to $cfg\CLAUDE.md"
    Write-Host '  - switch off two extras in settings.json: next-prompt guesses and the recap after a break'
    Write-Host "`nYour own rules and settings stay. A dated copy is kept of each of those two files it changes.`n"
    if ((Read-Host 'Go ahead? (y/n)') -notmatch '^\s*y') { Write-Host 'Nothing was changed.'; return }

    $fresh = -not $claude
    if ($fresh) {
      Write-Host "`nInstalling Claude Code. This can take a few minutes."
      # In its own process, so that installer cannot close this window.
      & powershell.exe -NoProfile -Command 'irm https://claude.ai/install.ps1 | iex'
      $claude = Find-Claude
      if (-not $claude) { throw 'Claude Code did not install. See https://code.claude.com/docs/en/setup, then paste the line again.' }
    }

    Write-Host "`nAdding the plugin"
    $tmp = [IO.Path]::GetTempFileName()
    Invoke-WebRequest -UseBasicParsing $repo -OutFile $tmp
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($tmp)
    try {
      foreach ($e in $zip.Entries) {
        $rel = $e.FullName.Substring($e.FullName.IndexOf('/') + 1)
        if (-not $e.Name -or $rel -notmatch '^(\.claude-plugin|plugins)/' -or $rel -match '\.\.') { continue }
        $to = Join-Path $dest $rel
        [void][IO.Directory]::CreateDirectory((Split-Path $to))
        [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $to, $true)
      }
    } finally { $zip.Dispose() }
    $lean = Join-Path $dest 'plugins\lean'
    # The guard version that needs no Node.js.
    Copy-Item -LiteralPath "$lean\hooks\no-node\windows.json" "$lean\hooks\hooks.json" -Force
    # Claude Code writes to settings.json too when it adds a plugin, so the copy is made before that.
    $settings = Join-Path $cfg 'settings.json'
    if (Test-Path -LiteralPath $settings) {
      $before = [IO.File]::ReadAllText($settings)
      if (@('lean@lean-claude', 'promptSuggestionEnabled', 'awaySummaryEnabled') | Where-Object { -not $before.Contains("`"$_`"") }) { Backup $settings }
    }
    Invoke-Claude plugin marketplace add $dest
    Invoke-Claude plugin install 'lean@lean-claude'
    Invoke-Claude plugin update 'lean@lean-claude'

    Write-Host "`nWorking rules"
    $file = Join-Path $cfg 'CLAUDE.md'
    $rules = (Read-Text "$lean\rules.md").text.Trim() -replace "`r", ''
    $old = if (Test-Path -LiteralPath $file) { Read-Text $file } else { @{ text = ''; bom = $false } }
    if ($old.text.Contains("`r`n")) { $rules = $rules -replace "`n", "`r`n" }
    $nl = if ($old.text.Contains("`r`n")) { "`r`n" } else { "`n" }
    $a = $old.text.IndexOf('<!-- lean:start'); $b = $old.text.IndexOf('<!-- lean:end -->')
    if ($a -ge 0 -and $b -gt $a) { $new = $old.text.Substring(0, $a) + $rules + $old.text.Substring($b + 17) }
    elseif ($old.text.Trim()) { $new = $old.text.TrimEnd() + $nl + $nl + $rules + $nl }
    else { $new = $rules + $nl }
    if ($new -ceq $old.text) { Write-Host '  Already there.' } else { Backup $file; Save-Text $file $new $old.bom; Write-Host '  Added.' }

    Write-Host "`nSettings"
    # Adds the two lines as text, so nothing else in the file is rewritten.
    $file = $settings
    $old = if (Test-Path -LiteralPath $file) { Read-Text $file } else { @{ text = '{}'; bom = $false } }
    $add = @('promptSuggestionEnabled', 'awaySummaryEnabled') | Where-Object { -not $old.text.Contains("`"$_`"") } | ForEach-Object { "  `"$_`": false" }
    $ok = $old.text -match '^\s*\{'
    try { [void](ConvertFrom-Json $old.text) } catch { $ok = $false }
    if (-not $ok) { Write-Host '  settings.json is not plain JSON, so it was left alone.' }
    elseif (-not $add) { Write-Host '  Already set.' }
    else {
      $i = $old.text.IndexOf('{') + 1
      $rest = $old.text.Substring($i)
      $new = $old.text.Substring(0, $i) + "`n" + ($add -join ",`n") + $(if ($rest.Trim() -eq '}') { "`n}`n" } else { ',' + $rest })
      [void](ConvertFrom-Json $new)
      Save-Text $file $new $old.bom
      Write-Host '  Done.'
    }

    Write-Host "`nLean Claude is installed." -ForegroundColor Green
    if ($fresh) { Write-Host 'Open a new terminal window, type  claude  and sign in with your Claude account.' }
    else { Write-Host 'Open a new Claude Code session and it is on. There is nothing else to set up.' }
    Write-Host 'Optional: type  /lean:setup  in Claude Code to find connectors and plugins you do not use.'
  } catch {
    Write-Host "`nIt stopped: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'It is safe to paste the line again. Help: hello@gymbuddyindia.com'
  } finally {
    if ($tmp) { [IO.File]::Delete($tmp) }
  }
}
Install-LeanClaude
