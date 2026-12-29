# Plays the real game once for each origin, at the same time, and prints the results.
param([string]$Godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe", [string[]]$Origins = @("bruiser","operator","breaker"))
$root = Split-Path $PSScriptRoot
. "$PSScriptRoot\windows.ps1"
Enable-TestWindows $root
try {
$runs = foreach ($o in $Origins) {
    $info = New-Object Diagnostics.ProcessStartInfo $Godot, "--audio-driver Dummy --path `"$root`" res://tests/play_check.tscn -- --origin=$o --no-steam"
    $info.UseShellExecute = $false; $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($info)
    [pscustomobject]@{ Name = $o; Process = $p; Out = $p.StandardOutput.ReadToEndAsync(); Err = $p.StandardError.ReadToEndAsync() }
}
Move-TestWindows $runs.Process.Id
$bad = 0
foreach ($r in $runs) {
    if (-not $r.Process.WaitForExit(260000)) { $r.Process.Kill(); "TIMEOUT $($r.Name)" }
    "[$($r.Name)]"
    $r.Out.Result -split "`r?`n" | Where-Object { $_ -match '^  (ok|FAIL)' }
    $errors = $r.Err.Result.Trim()
    if ($errors) { $errors.Substring(0, [Math]::Min(1500, $errors.Length)) }
    if ($r.Process.ExitCode -ne 0 -or $r.Out.Result -notmatch 'RESULT \w+ 0 failed' -or $errors -match 'SCRIPT ERROR') { $bad++; "PLAY CHECK FAILED: $($r.Name)" }
}
} finally { Disable-TestWindows $root }
"{0} of {1} origins passed" -f ($Origins.Count - $bad), $Origins.Count
exit $bad