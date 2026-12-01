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
[IO.File]::WriteAllText($target, $text + "`n", $utf8)

if ($Uninstall) { Write-Host "Removed the memory block from $target" }
else { Write-Host "Installed ($Lang) into $target. Backup of the old file: $target.bak" }
