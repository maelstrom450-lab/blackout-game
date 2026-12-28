# Makes a folder you can give to a friend: build\Blackout. They unzip it and start Blackout.exe, nothing to install.
# It is Godot's own program with the game packed beside it, so no export templates are needed.
param([string]$Godot = "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe",
    [string]$To = "$PSScriptRoot\build",  # the tests pack somewhere else
    [string]$Repo = "")  # where updates come from, when it is not the one in updates.json
$root = $PSScriptRoot
$final = "$To\Blackout"
$out = Join-Path $env:TEMP "blackout_out_$PID\Blackout"  # finished here first, so a game that is open is never touched
$copy = Join-Path $env:TEMP "blackout_pack_$PID"
New-Item -ItemType Directory -Force $out, $copy, $final | Out-Null
"" | Out-File "$To\.gdignore" -Encoding ascii
# A copy, so packing never touches the project itself. It gets a stamp made from the rules, so two different builds never join each other.
robocopy $root $copy /E /XD .backups .godot screenshots design docs tests build /NFL /NDL /NJH /NJS | Out-Null
$rules = (Get-ChildItem "$copy\sim\*.gd", "$copy\rules\*.gd", "$copy\game\net.gd" | Sort-Object Name | Get-FileHash -Algorithm MD5).Hash -join ""
$stamp = [BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash([Text.Encoding]::ASCII.GetBytes($rules))).Replace("-", "").Substring(0, 6).ToLower()
[IO.File]::WriteAllText("$copy\data\build.json", ('{"rules": "' + $stamp + '", "day": "' + (Get-Date -Format "yyyy-MM-dd") + '"}'))
# What the updater needs to know: where to look, how new this build is, and whether the engine or Steam's files changed.
$program = @($Godot -replace '_console\.exe$', '.exe') + @(Get-ChildItem "$root\addons" -Recurse -Filter *.dll -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match 'win64' } | Sort-Object Name | ForEach-Object FullName)
$program = (($program | ForEach-Object { (Get-FileHash $_ -Algorithm MD5).Hash.Substring(0, 8) }) -join "").ToLower()
$number = (Get-Date).ToUniversalTime().ToString("yyyyMMddHHmmss")
if (-not $Repo) { $Repo = (Get-Content "$root\updates.json" -Raw | ConvertFrom-Json).repo }
[IO.File]::WriteAllText("$copy\updates.json", ('{"repo": "' + $Repo + '", "number": ' + $number + ', "program": "' + $program + '"}'))
# The notes: the first part of docs\whats-new.md is what players read before they update. The game itself holds those of every release.
$text = [IO.File]::ReadAllText("$root\docs\whats-new.md").Replace("`r", "")
$part = ($text -split "(?m)^## ")[1]
$notes = (($part -split "`n", 2)[1]).Trim() -replace "\*\*", "" -replace "(?m)^- ", ([string][char]0x2022 + " ")
$day = Get-Date -Format "yyyy-MM-dd"
$before = [IO.File]::ReadAllText("$root\data\releases.json") | ConvertFrom-Json
$releases = @([ordered]@{ number = [long]$number; day = $day; notes = $notes }) + @($before.releases | ForEach-Object { [ordered]@{ number = [long]$_.number; day = [string]$_.day; notes = [string]$_.notes } })
[IO.File]::WriteAllText("$copy\data\releases.json", (@{ releases = [object[]]$releases } | ConvertTo-Json -Depth 5))
@"
[preset.0]

name="Windows"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter="*.json"
exclude_filter=""
export_path=""

[preset.0.options]

binary_format/architecture="x86_64"
"@ | Out-File "$copy\export_presets.cfg" -Encoding ascii
if (Test-Path "$out\Blackout.pck") { Remove-Item "$out\Blackout.pck" }
$log = & $Godot --headless --path $copy --export-pack Windows "$out\Blackout.pck" | Out-String
Remove-Item -Recurse -Force $copy
if (-not (Test-Path "$out\Blackout.pck")) { "Packing failed:"; $log; exit 1 }
Copy-Item ($Godot -replace '_console\.exe$', '.exe') "$out\Blackout.exe" -Force
$libraries = Get-ChildItem "$root\addons" -Recurse -Filter *.dll -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match 'win64' }
$libraries | Copy-Item -Destination $out -Force
if (Test-Path "$root\addons\godotsteam") { "480" | Out-File "$out\steam_appid.txt" -Encoding ascii -NoNewline }
Copy-Item "$root\docs\Blackout Walkthrough.pdf" $out  # for new players, who can waste a lot of XP without it
Compress-Archive "$out\*" "$To\Blackout.zip" -Force
# The files for the download page.
$upload = "$To\upload"
if ($Repo) {
    New-Item -ItemType Directory -Force $upload | Out-Null
    $pck = Get-Item "$out\Blackout.pck"
    $note = [ordered]@{ number = [long]$number; day = $day; program = $program; bytes = $pck.Length; sha256 = (Get-FileHash $pck.FullName -Algorithm SHA256).Hash.ToLower(); notes = $notes; releases = [object[]]($releases | Select-Object -First 25) }
    [IO.File]::WriteAllText("$upload\update.json", ($note | ConvertTo-Json -Depth 5))
    Copy-Item $pck.FullName, "$To\Blackout.zip" $upload -Force
}
$playing = Get-Process Blackout -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$final\*" }
if ($playing) { "Blackout is open, so $final keeps the old version. Close the game and run this again, or use the zip." }
else { Copy-Item "$out\*" $final -Recurse -Force; "$final is up to date" }
Remove-Item -Recurse -Force (Split-Path $out)
"Ready: $To\Blackout.zip, {0:N0} MB" -f ((Get-Item "$To\Blackout.zip").Length / 1MB)
if ($Repo) { "For the download page: everything in $upload" } else { "No address in updates.json yet, so this build does not look for updates." }