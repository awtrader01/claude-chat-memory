# Installs the "memory between chats" rules into your global Claude Code instructions
# (~/.claude/CLAUDE.md). Safe to run again: the block between the markers is replaced, not duplicated.
#
#   .\install.ps1              # English rules (trigger: +m / "remember chat")
#   .\install.ps1 -Lang ru     # Russian rules (trigger: +з / «запомни чат»)
#   .\install.ps1 -Uninstall   # remove the block
param(
  [ValidateSet("en", "ru")] [string]$Lang = "en",
  [switch]$Uninstall
)
$ErrorActionPreference = "Stop"

$start = "<!-- claude-chat-memory:start -->"
$end = "<!-- claude-chat-memory:end -->"
# Claude Code reads its config from CLAUDE_CONFIG_DIR when that is set, else from ~/.claude
$dir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME ".claude" }
$target = Join-Path $dir "CLAUDE.md"
$utf8 = New-Object System.Text.UTF8Encoding($false)

New-Item -ItemType Directory -Force $dir | Out-Null
$text = ""
if (Test-Path $target) {
  $text = [IO.File]::ReadAllText($target, $utf8)
  # a start marker without its end marker (an edited file): stop, so nothing is lost or duplicated
  $ns = [regex]::Matches($text, [regex]::Escape($start)).Count
  $ne = [regex]::Matches($text, [regex]::Escape($end)).Count
  if ($ns -ne $ne -or $ns -gt 1) { throw "The markers $start / $end in $target do not pair up; fix the file by hand, nothing was changed." }
  Copy-Item $target "$target.bak" -Force
}

# drop an earlier copy of the block, if any
$pattern = "(?s)\r?\n?" + [regex]::Escape($start) + ".*?" + [regex]::Escape($end) + "\r?\n?"
$text = [regex]::Replace($text, $pattern, "`n").TrimEnd()

if (-not $Uninstall) {
  $rules = [IO.File]::ReadAllText((Join-Path $PSScriptRoot "claude\memory-rules.$Lang.md"), $utf8).Trim()
  if ($text) { $text += "`n`n" }
  $text += "$start`n$rules`n$end"
}
# write a temp file next to the target and swap it in, so a crash never leaves a half-written CLAUDE.md
$tmp = "$target.tmp"
[IO.File]::WriteAllText($tmp, $text + "`n", $utf8)
Move-Item -Force $tmp $target

# slash commands /remember and /recall
foreach ($s in "remember", "recall") {
  $dst = Join-Path $dir "skills\$s"
  if ($Uninstall) { if (Test-Path $dst) { Remove-Item -Recurse -Force $dst } }
  else {
    New-Item -ItemType Directory -Force $dst | Out-Null
    Copy-Item (Join-Path $PSScriptRoot "skills\$s\SKILL.md") $dst -Force
  }
}

if ($Uninstall) { Write-Host "Removed the memory block from $target and the /remember, /recall skills" }
else { Write-Host "Installed ($Lang) into $target (backup: CLAUDE.md.bak) and the /remember, /recall skills" }
