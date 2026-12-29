# Puts the game's source code in the public repository, so that a release's "Source code" files hold it.
# Planning notes, walkthrough, pictures and backups stay on this computer. publish.ps1 runs this before each release.
param([switch]$Look)  # only gathers the files in build\source, sends nothing
$root = $PSScriptRoot
$to = "$root\build\source"
$git = @("$env:ProgramFiles\Git\cmd\git.exe", "$env:LOCALAPPDATA\Programs\Git\cmd\git.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
$gh = @("$env:ProgramFiles\GitHub CLI\gh.exe", "$env:LOCALAPPDATA\Programs\GitHub CLI\gh.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $git -or -not $gh) { "Git or GitHub's tool is missing."; exit 1 }
$repo = (Get-Content "$root\updates.json" -Raw | ConvertFrom-Json).repo
if (-not (Test-Path "$to\.git")) {
    & $git clone --quiet "https://github.com/$repo.git" $to
    if ($LASTEXITCODE) { "Can't fetch the repository."; exit 1 }
}
# This folder only holds gathered copies, so it starts from what is on GitHub each time. Everything below is copied in again.
& $git -C $to fetch --quiet origin
if ($LASTEXITCODE) { "Can't reach the repository. Nothing was sent."; exit 1 }
& $git -C $to reset --quiet --hard "@{u}"
if ($LASTEXITCODE) { "The gathered copy could not be renewed. Nothing was sent."; exit 1 }
& $git -C $to clean -fdxq  # files gathered last time that no longer belong
if ($LASTEXITCODE) { "The gathered copy could not be tidied. Nothing was sent."; exit 1 }
foreach ($part in "addons", "data", "design", "game", "rules", "sim", "tests") {
    robocopy "$root\$part" "$to\$part" /MIR /XF *.html *.pdf *.TMP /NJH /NJS /NDL /NFL /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { "Couldn't copy $part."; exit 1 }
}
foreach ($file in "project.godot", "pack.ps1", "publish.ps1", "source.ps1", "updates.json") { Copy-Item "$root\$file" $to -Force }
Copy-Item "$root\design\public_readme.md" "$to\README.md" -Force
[IO.File]::WriteAllText("$to\.gitignore", ".godot/`nbuild/`nscreenshots/`n")

# Nothing personal goes out: no user folder, address or key.
$bad = Get-ChildItem $to -Recurse -File -Include *.gd, *.json, *.md, *.ps1, *.txt, *.import, *.gdshader, *.godot | Select-String -Pattern "Users\\\\?$env:USERNAME", "$env:USERNAME@", '[\w.]+@(gmail|outlook|hotmail)\.', 'gh[pousr]_[A-Za-z0-9]{20}', 'BEGIN [A-Z ]*PRIVATE KEY'
if ($bad) { "These lines look personal, so nothing was sent:"; $bad | Select-Object -First 10 | ForEach-Object { "$($_.Path):$($_.LineNumber)" }; exit 1 }
if ($Look) { "Gathered in $to"; exit 0 }

& $git -C $to add -A
& $git -C $to diff --cached --quiet
if ($LASTEXITCODE -eq 0) { "The source is already up to date."; exit 0 }
# GitHub's own stand-in address, so no real one becomes public.
$me = & $gh api user | ConvertFrom-Json
& $git -C $to -c "user.name=$($me.login)" -c "user.email=$($me.id)+$($me.login)@users.noreply.github.com" -c core.safecrlf=false commit --quiet -m "Source of $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
& $git -C $to push --quiet
if ($LASTEXITCODE) { "Couldn't send the source."; exit 1 }
"The source is up to date."