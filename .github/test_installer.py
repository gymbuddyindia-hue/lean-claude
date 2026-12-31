"""Runs the installer the way a visitor does, on a clean machine, and checks the result."""
import json, os, pathlib, pty, re, shutil, subprocess, sys

HOME = pathlib.Path.home()
CFG = HOME / ".claude"
LIVE = "curl -fsSL https://gymbuddyindia.com/lean.sh | sh"
LOCAL = "cat get.sh | sh"


def run(line, cfg=None, answer=b"y\n"):
    """Runs the line in a real terminal and answers its one question."""
    pid, fd = pty.fork()
    if pid == 0:
        if cfg:
            os.environ["CLAUDE_CONFIG_DIR"] = str(cfg)
        os.execvp("sh", ["sh", "-c", line])
    out, sent = b"", False
    while True:
        try:
            chunk = os.read(fd, 4096)
        except OSError:
            break
        if not chunk:
            break
        out += chunk
        if not sent and b"(y/n)" in out:
            os.write(fd, answer)
            sent = True
    code = os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1])
    print(f"\n$ {line}   (exit {code})\n" + out.decode(errors="replace"), flush=True)
    return code, out.decode(errors="replace")


def check(name, ok):
    print(("PASS  " if ok else "FAIL  ") + name, flush=True)
    results.append(ok)


def backups(cfg):
    return sorted(p.name for p in cfg.glob("*.bak-*"))


results = []
print(sys.platform, os.uname().release, "| claude before:", shutil.which("claude"))
check("clean machine: no Claude Code yet", not shutil.which("claude") and not (HOME / ".local/bin/claude").exists())

code, out = run(LOCAL, answer=b"n\n")
check("answering n changes nothing", code == 0 and "Nothing was changed" in out and not (CFG / "lean-claude").exists())

code, out = run(LIVE)
claude = shutil.which("claude") or str(HOME / ".local/bin/claude")
check("live line finishes", code == 0 and "Lean Claude is installed." in out)
check("Claude Code was really downloaded", "Installing Claude Code" in out and os.path.exists(claude))
print(subprocess.run([claude, "--version"], capture_output=True, text=True).stdout)
listed = subprocess.run([claude, "plugin", "list"], capture_output=True, text=True).stdout
print(listed)
check("plugin is listed", "lean@lean-claude" in listed)
settings = json.loads((CFG / "settings.json").read_text())
check("settings are right", settings["enabledPlugins"]["lean@lean-claude"] is True
      and settings["promptSuggestionEnabled"] is False and settings["awaySummaryEnabled"] is False)
check("rules added once", (CFG / "CLAUDE.md").read_text().count("<!-- lean:start") == 1)

before = backups(CFG), (CFG / "CLAUDE.md").read_bytes(), (CFG / "settings.json").read_bytes()
code, out = run(LOCAL)
check("second run changes nothing", code == 0 and "Already there." in out and "Already set." in out
      and before == (backups(CFG), (CFG / "CLAUDE.md").read_bytes(), (CFG / "settings.json").read_bytes()))

crlf = HOME / "crlf-config"
crlf.mkdir()
(crlf / "CLAUDE.md").write_bytes(b"# mine\r\nrule one\r\n")
(crlf / "settings.json").write_bytes(b'{\r\n  "theme": "dark"\r\n}\r\n')
run(LOCAL, crlf)
first = backups(crlf), (crlf / "CLAUDE.md").read_bytes()
code, out = run(LOCAL, crlf)
check("Windows line endings: own rules kept, no extra backup", code == 0
      and first == (backups(crlf), (crlf / "CLAUDE.md").read_bytes())
      and first[1].startswith(b"# mine\r\nrule one\r\n")
      and json.loads((crlf / "settings.json").read_text())["theme"] == "dark")

# The guard: a made-up session of 180k tokens must give the warning.
log = HOME / "session.jsonl"
log.write_text(json.dumps({"type": "assistant", "timestamp": "2099-01-01T00:00:00.000Z", "message": {
    "model": "test", "usage": {"input_tokens": 180000, "output_tokens": 5}}}, separators=(",", ":")) + "\n")
hook = json.dumps({"session_id": "t1", "transcript_path": str(log), "prompt": "hello"}, separators=(",", ":"))
installed = [p for p in CFG.rglob("guard.sh")]
got = subprocess.run(["sh", str(installed[0])], input=hook, capture_output=True, text=True,
                     env={**os.environ, "CLAUDE_PLUGIN_DATA": str(HOME / "guard-data")})
print(got.stdout, got.stderr)
check("guard warns at 180k tokens", bool(re.search(r"at 180k tokens", json.loads(got.stdout or "{}").get("systemMessage", ""))))

print(f"\n{sum(results)} of {len(results)} passed")
sys.exit(0 if all(results) else 1)
