# Runs every headless test group at the same time and prints the results.
param([string]$Godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe")
$root = Split-Path $PSScriptRoot
if (-not (Test-Path "$root\.godot\global_script_class_cache.cfg")) { & $Godot --headless --path $root --import | Out-Null }
$groups = 'rules','sim','group','world','together','gear','save','strikes','maps','trade','glowcaps','tricks','finds','explore','contracts','promotion','paragon','alerts','moves','tempo','signature','vaults','zones','town','errands','places','surge','after_surge_bruiser','after_surge_operator','after_surge_breaker','surge_bruiser_2','surge_bruiser_3','surge_bruiser_4','surge_bruiser_5','surge_bruiser_6','surge_bruiser_7','surge_bruiser_8','surge_bruiser_9','surge_bruiser_10','surge_operator_7','surge_operator_8','surge_operator_9','surge_operator_10','surge_breaker_7','surge_breaker_8','surge_breaker_9','surge_breaker_10','surge_operator_2','surge_operator_3','surge_operator_4','surge_operator_5','surge_operator_6','surge_breaker_2','surge_breaker_3','surge_breaker_4','surge_breaker_5','surge_breaker_6','errands_bruiser','errands_operator','errands_breaker','delve_bruiser','delve_operator','delve_breaker','descent','loom','shaft','shaft_bruiser','shaft_operator','shaft_breaker','journey_bruiser','journey_operator','journey_breaker','paths_bruiser','paths_operator','paths_breaker','hexes','folk','quests','melee','field_bruiser','field_operator','field_breaker','drone', 'field_drone', 'split_drone', 'immunity', 'threshold', 'keeper_bruiser', 'keeper_operator', 'keeper_breaker', 'keeper_drone', 'lastlab', 'templar','weapons', 'ranks_drone','ranks_drone_late','ranks_bruiser_late','ranks_bruiser_top','ranks_operator_late','ranks_operator_top','ranks_breaker_late','field_bruiser_tough','field_operator_tough','field_breaker_tough','field_drone_tough', 'boss_drone','boss_bruiser_2','boss_bruiser_3','boss_operator_2','boss_operator_3','boss_breaker_2','boss_breaker_3','boss_drone_2','boss_drone_3', 'ranks_bruiser','ranks_operator','ranks_breaker','boss_bruiser','boss_operator','boss_breaker','full_bruiser','full_operator','full_breaker','heist_operator_7','heist_operator_6','heist_breaker_7','heist_breaker_6','heist_bruiser_6','heist_bruiser_7','heist','den','den_bruiser','den_operator','den_breaker','academy','academy_three','academy_four','academy_solo','notes','cleanroom','showroom','payroll','site1_bruiser','site1_operator','site1_breaker','site2_bruiser','site2_operator','site2_breaker','site3_bruiser','site3_operator','site3_breaker','exchange','exchange_bruiser_1','exchange_bruiser_2','exchange_bruiser_3','exchange_operator_1','exchange_operator_2','exchange_operator_3','exchange_breaker_1','exchange_breaker_2','exchange_breaker_3','road','secret','later','meek','field_bruiser_b','field_bruiser_c','field_bruiser_tough_b','field_operator_b','field_operator_c','field_operator_tough_b','field_breaker_b','field_breaker_c','field_breaker_tough_b','field_drone_b','field_drone_c','field_drone_tough_b','out_duo_drivein','out_duo_motel','out_duo_farm','out_duo_mile19','out_duo_dam','out_bruiser_drivein','out_bruiser_motel','out_bruiser_farm','out_bruiser_mile19','out_bruiser_dam','out_bruiser_walk','out_operator_drivein','out_operator_motel','out_operator_farm','out_operator_mile19','out_operator_dam','out_operator_walk','out_breaker_drivein','out_breaker_motel','out_breaker_farm','out_breaker_mile19','out_breaker_dam','out_breaker_walk'
$clock = [Diagnostics.Stopwatch]::StartNew()
# The long ones first, and never more at once than leaves some of the computer free.
$most = [Math]::Max(2, [Environment]::ProcessorCount - 8)
$groups = @($groups | Where-Object { $_ -match '^(full|boss|field|keeper|ranks|shaft_|split|journey|heist_|out_|exchange_)' }) + @($groups | Where-Object { $_ -notmatch '^(full|boss|field|keeper|ranks|shaft_|split|journey|heist_|out_|exchange_)' })
$busy = @()
$runs = foreach ($g in $groups) {
    while ($busy.Count -ge $most) { Start-Sleep -Milliseconds 100; $busy = @($busy | Where-Object { -not $_.HasExited }) }
    $info = New-Object Diagnostics.ProcessStartInfo $Godot, "--headless --path `"$root`" -s res://tests/run_tests.gd -- --group=$g"
    $info.UseShellExecute = $false; $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($info)
    try { $p.PriorityClass = "BelowNormal" } catch {}  # give way to whatever else runs on this computer
    $busy += $p
    [pscustomobject]@{ Name = $g; Process = $p; Out = $p.StandardOutput.ReadToEndAsync(); Err = $p.StandardError.ReadToEndAsync() }
}
$bad = 0
foreach ($r in $runs) {
    if (-not $r.Process.WaitForExit(240000)) { $r.Process.Kill(); "TIMEOUT $($r.Name)" }
    $r.Out.Result -split "`r?`n" | Where-Object { $_ -match '^\[|^  (ok|FAIL|info)' }
    $errors = $r.Err.Result.Trim()
    if ($errors) { $errors }
    if ($r.Process.ExitCode -ne 0 -or $r.Out.Result -notmatch 'RESULT [1-9]\d* passed, 0 failed' -or $errors -match 'ERROR') { $bad++; "GROUP FAILED: $($r.Name)" }
}
"Slowest: " + (($runs | Sort-Object { $_.Process.ExitTime - $_.Process.StartTime } -Descending | Select-Object -First 12 | ForEach-Object { "{0} {1:N0} s" -f $_.Name, ($_.Process.ExitTime - $_.Process.StartTime).TotalSeconds }) -join ", ")
"{0} of {1} groups passed in {2:N0} s" -f ($groups.Count - $bad), $groups.Count, $clock.Elapsed.TotalSeconds
exit $bad