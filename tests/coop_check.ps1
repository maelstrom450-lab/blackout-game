# Two real games on this computer play together over a slow line. Prints the results of both.
param([string]$Godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe")
$root = Split-Path $PSScriptRoot
. "$PSScriptRoot\windows.ps1"
Enable-TestWindows $root
try {
$runs = foreach ($o in 'host','guest') {
    $info = New-Object Diagnostics.ProcessStartInfo $Godot, "--audio-driver Dummy --path `"$root`" res://tests/coop_check.tscn -- --$o --no-steam"
    $info.UseShellExecute = $false; $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($info)
    try { $p.PriorityClass = "BelowNormal" } catch {}
    [pscustomobject]@{ Name = $o; Process = $p; Out = $p.StandardOutput.ReadToEndAsync(); Err = $p.StandardError.ReadToEndAsync() }
}
Move-TestWindows $runs.Process.Id
$bad = 0
foreach ($r in $runs) {
    if (-not $r.Process.WaitForExit(120000)) { $r.Process.Kill(); "TIMEOUT $($r.Name)" }
    $r.Out.Result -split "`r?`n" | Where-Object { $_ -match '^  (ok|FAIL|info)' }
    $errors = $r.Err.Result.Trim()
    if ($errors) { $errors.Substring(0, [Math]::Min(1800, $errors.Length)) }
    if ($r.Process.ExitCode -ne 0 -or $r.Out.Result -notmatch 'RESULT \w+ 0 failed' -or $errors -match 'SCRIPT ERROR') { $bad++; "COOP CHECK FAILED: $($r.Name)" }
}
} finally { Disable-TestWindows $root }
"{0} of 2 players passed" -f (2 - $bad)
exit $bad
