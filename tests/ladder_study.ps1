# Runs ladder_study.gd for every class at many ranks, 20 at a time.
param([string]$Classes = "bruiser,operator,breaker", [string]$Ranks = "1,2,3,5,7,10,12,14,16,19,22", [string]$Path = "", [string]$Godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe")
$root = Split-Path $PSScriptRoot
"class  rank | one Regular      | one Elite        | three, rank down | three, same rank | one with Curse   | one Keen"
$todo = foreach ($c in $Classes -split ',') { foreach ($s in $Path -split ',') { foreach ($r in $Ranks -split ',') { "$c $r $s" } } }
$runs = @()
foreach ($t in $todo) {
    while (@($runs | Where-Object { -not $_.P.HasExited }).Count -ge 24) { Start-Sleep -Milliseconds 100 }
    $info = New-Object Diagnostics.ProcessStartInfo $Godot, "--headless --path `"$root`" -s res://tests/ladder_study.gd -- $t"
    $info.UseShellExecute = $false; $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($info)
    $runs += [pscustomobject]@{ P = $p; Out = $p.StandardOutput.ReadToEndAsync(); Err = $p.StandardError.ReadToEndAsync() }
}
foreach ($r in $runs) { $r.P.WaitForExit(); ($r.Out.Result -split "`r?`n") -match '\|'; $r.Err.Result.Trim() | Where-Object { $_ } }