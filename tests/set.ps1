# Tests only what a change touches: set.ps1 combat,dims   or a kind of change: set.ps1 balance
# -Play adds the click-through, -Coop the co-op check. -List shows what is in each set without running it.
# Everything: check.ps1, for a big update.
param([string[]]$Names, [switch]$Play, [switch]$Coop, [switch]$List, [int]$At = [Math]::Max(2, [Environment]::ProcessorCount - 12),
    [string]$Godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe")
$root = Split-Path $PSScriptRoot
. "$PSScriptRoot\sets.ps1"
$text = [IO.File]::ReadAllText("$PSScriptRoot\run_tests.gd")
$all = [regex]::Matches([regex]::Match($text, '(?s)const GROUPS: Array\[String\] = \[(.*?)\]').Groups[1].Value, '"(\w+)"') | ForEach-Object { $_.Groups[1].Value }
function Get-SetGroups([string]$Set) { foreach ($g in $all) { foreach ($like in $sets[$Set]) { if ($g -match "^(?:$like)$") { $g; break } } } }
if ($List) {
    foreach ($s in $sets.Keys) { $g = @(Get-SetGroups $s); "{0,-9} {1,3}  {2}" -f $s, $g.Count, ($g -join ' ') }
    $in = $sets.Keys | ForEach-Object { Get-SetGroups $_ }
    "in no set: " + (($all | Where-Object { $_ -notin $in }) -join ' ')
    exit 0
}
$names = ($Names -join ',') -split ',' | Where-Object { $_ } | ForEach-Object { if ($changes.Contains($_)) { $changes[$_] } else { $_ } } | Select-Object -Unique
$groups = @($names | ForEach-Object { if ($sets.Contains($_)) { Get-SetGroups $_ } elseif ($_ -in $all) { $_ } else { Write-Warning "There is no set or group called $_" } } | Select-Object -Unique)
$clock = [Diagnostics.Stopwatch]::StartNew()
$waiting = New-Object Collections.Queue
$groups | ForEach-Object { $waiting.Enqueue($_) }
$live = @(); $bad = 0
while ($waiting.Count -or $live.Count) {
    while ($waiting.Count -and $live.Count -lt $At) {
        $g = $waiting.Dequeue()
        $info = New-Object Diagnostics.ProcessStartInfo $Godot, "--headless --path `"$root`" -s res://tests/run_tests.gd -- --group=$g"
        $info.UseShellExecute = $false; $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
        $p = [Diagnostics.Process]::Start($info)
        try { $p.PriorityClass = "BelowNormal" } catch {}  # give way to whatever else runs on this computer
        $live += [pscustomobject]@{ Name = $g; Process = $p; Out = $p.StandardOutput.ReadToEndAsync(); Err = $p.StandardError.ReadToEndAsync() }
    }
    Start-Sleep -Milliseconds 300
    $next = @()
    foreach ($r in $live) {
        if (-not $r.Process.HasExited) { $next += $r; continue }
        $wrong = @($r.Out.Result -split "`r?`n" | Where-Object { $_ -cmatch '^  FAIL' }) + @($r.Err.Result -split "`r?`n" | Where-Object { $_ -match 'SCRIPT ERROR' } | Select-Object -First 3)
        if ($wrong.Count -or $r.Out.Result -notmatch 'RESULT [1-9]\d* passed, 0 failed') { $bad++; "[$($r.Name)]"; $wrong }
    }
    $live = $next
}
"{0} of {1} groups passed in {2:N0} s" -f ($groups.Count - $bad), $groups.Count, $clock.Elapsed.TotalSeconds
if ($Play) { & "$PSScriptRoot\play_check.ps1" -Godot $Godot | Where-Object { $_ -cmatch '^\[|FAIL|TIMEOUT|passed' }; $bad += $LASTEXITCODE }
if ($Coop) { & "$PSScriptRoot\coop_check.ps1" -Godot $Godot | Where-Object { $_ -cmatch 'FAIL|TIMEOUT|passed' }; $bad += $LASTEXITCODE }
exit $bad