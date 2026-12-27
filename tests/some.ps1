# Runs only the named test groups, all at once: some.ps1 maps,town
param([string[]]$Names, [string]$Extra = "", [string]$Godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe")
$root = Split-Path $PSScriptRoot
$runs = foreach ($g in ($Names -join ',') -split ',') {
    $info = New-Object Diagnostics.ProcessStartInfo $Godot, "--headless --path `"$root`" -s res://tests/run_tests.gd -- --group=$g $Extra"
    $info.UseShellExecute = $false; $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($info)
    try { $p.PriorityClass = "BelowNormal" } catch {}  # give way to whatever else runs on this computer
    [pscustomobject]@{ Name = $g; Process = $p; Out = $p.StandardOutput.ReadToEndAsync(); Err = $p.StandardError.ReadToEndAsync() }
}
foreach ($r in $runs) {
    if (-not $r.Process.WaitForExit(240000)) { $r.Process.Kill(); "TIMEOUT $($r.Name)" }
    "[{0}] {1:N0} s" -f $r.Name, ($r.Process.ExitTime - $r.Process.StartTime).TotalSeconds
    $r.Out.Result -split "`r?`n" | Where-Object { $_ -match '^  (ok|FAIL|info)|^RESULT' }
    $r.Err.Result.Trim()
}
