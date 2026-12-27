# Copies the project (without caches, screenshots or older backups) to .backups\<number>_<name>.
param([Parameter(Mandatory)][string]$Name)
$root = Split-Path $PSScriptRoot
$home_ = "$root\.backups"
New-Item -ItemType Directory -Force $home_ | Out-Null
$n = (Get-ChildItem $home_ -Directory | Measure-Object).Count + 1
$to = "{0}\{1:D2}_{2}" -f $home_, $n, $Name
robocopy $root $to /E /XD "$root\.godot" $home_ "$root\screenshots" "$root\build" /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { "Backup FAILED"; exit 1 }
"Backed up to $to ({0} files)" -f (Get-ChildItem $to -Recurse -File).Count
exit 0