# Checks install.ps1 in a throw-away CLAUDE_CONFIG_DIR: install twice gives one block, uninstall restores
# the user's text, and a broken marker pair stops the installer without changes.
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$dir = Join-Path ([IO.Path]::GetTempPath()) ("ccm-test-" + [guid]::NewGuid())
New-Item -ItemType Directory $dir | Out-Null
$env:CLAUDE_CONFIG_DIR = $dir
$f = Join-Path $dir "CLAUDE.md"
$start = "<!-- claude-chat-memory:start -->"
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Fail($m) { throw "FAIL: $m" }
function Count($t, $s) { [regex]::Matches($t, [regex]::Escape($s)).Count }
try {
  [IO.File]::WriteAllText($f, "# My rules`n`nkeep this line`n", $utf8)
  & (Join-Path $root "install.ps1") | Out-Null
  & (Join-Path $root "install.ps1") -Lang ru | Out-Null
  $t = [IO.File]::ReadAllText($f, $utf8)
  if ((Count $t $start) -ne 1) { Fail "two installs must leave one block" }
  if ($t -notmatch "keep this line") { Fail "user text lost on install" }
  if (-not (Test-Path (Join-Path $dir "skills\remember\SKILL.md"))) { Fail "skill not copied" }

  & (Join-Path $root "install.ps1") -Uninstall | Out-Null
  $t = [IO.File]::ReadAllText($f, $utf8)
  if ($t -ne "# My rules`n`nkeep this line`n") { Fail "uninstall must restore the user's text" }
  if (Test-Path (Join-Path $dir "skills\remember")) { Fail "skill not removed" }

  $broken = "before`n$start`nafter the broken marker`n"
  [IO.File]::WriteAllText($f, $broken, $utf8)
  $stopped = $false
  try { & (Join-Path $root "install.ps1") | Out-Null } catch { $stopped = $true }
  if (-not $stopped) { Fail "a start marker without an end must stop the installer" }
  if ([IO.File]::ReadAllText($f, $utf8) -ne $broken) { Fail "a broken file must stay unchanged" }
  Write-Host "install.ps1: all checks passed"
} finally {
  Remove-Item -Recurse -Force $dir
  Remove-Item Env:CLAUDE_CONFIG_DIR
}
