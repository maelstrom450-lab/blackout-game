# Runs the headless tests and all three play checks and the two-player check at the same time. Prints only problems and totals.
param([string]$Godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe")
$root = Split-Path $PSScriptRoot
# New scripts are registered first. A script that does not load stops everything here, because every group would fail on it.
$text = & $Godot --headless --path $root --import | Out-String
$start = New-Object Diagnostics.ProcessStartInfo $Godot, "--headless --path `"$root`" -s res://tests/load_check.gd"
$start.UseShellExecute = $false; $start.RedirectStandardError = $true; $start.RedirectStandardOutput = $true
$p = [Diagnostics.Process]::Start($start)
$errors = $p.StandardError.ReadToEndAsync(); $printed = $p.StandardOutput.ReadToEndAsync()
if (-not $p.WaitForExit(60000)) { $p.Kill() }
if ($printed.Result -notmatch "ALL SCRIPTS LOAD") { "SCRIPTS DO NOT LOAD"; $errors.Result -split "`n" | Select-Object -First 30; $printed.Result; exit 1 }
$jobs = 'run_tests', 'play_check', 'coop_check' | ForEach-Object { Start-Job -ArgumentList "$root\tests\$_.ps1" { param($f) powershell -ExecutionPolicy Bypass -File $f } }
Wait-Job $jobs -Timeout 240 | Out-Null
$out = $jobs | ForEach-Object { Receive-Job $_ }
$out | Where-Object { $_ -match 'FAIL|TIMEOUT|passed|ERROR|at:|res://' }
Remove-Job $jobs -Force
# Both totals must be there and complete, so nothing is backed up after a failed run.
$text = $out -join "`n"
if ($text -notmatch "(\d+) of \1 groups passed" -or $text -notmatch "3 of 3 origins passed" -or $text -notmatch "2 of 2 players passed") { "CHECK FAILED"; exit 1 }
exit 0