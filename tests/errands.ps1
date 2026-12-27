# Plays the places with a job of their own, every class and way at once. errands.ps1 -Trace follows one run of each.
param([switch]$Trace, [string[]]$Only = @('scrapyard','levers','chase','careful','steady','bell','bouts','listen','search'), [string]$Godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe")
$root = Split-Path $PSScriptRoot
$runs = foreach ($o in 'bruiser','operator','breaker') { foreach ($w in ($Only -join ',') -split ',') {
    $info = New-Object Diagnostics.ProcessStartInfo $Godot, "--headless --path `"$root`" -s res://tests/run_tests.gd -- --group=errands_$o --only=$w $(if ($Trace) {'--trace'})"
    $info.UseShellExecute = $false; $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($info)
    [pscustomobject]@{ Process = $p; Out = $p.StandardOutput.ReadToEndAsync(); Err = $p.StandardError.ReadToEndAsync() }
} }
foreach ($r in $runs) {
    if (-not $r.Process.WaitForExit(120000)) { $r.Process.Kill(); 'TIMEOUT' }
    $r.Out.Result -split "`r?`n" | Where-Object { $_ -match '^  (ok|FAIL|info)' }
    $r.Err.Result.Trim() -split "`n" | Select-Object -First 4
}
