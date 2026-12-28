# Puts what pack.ps1 made in build\upload on GitHub as the newest release. Players' games find it by themselves.
# The source code goes along first (source.ps1), so the release's "Source code" files hold it.
param([switch]$Check)  # only looks whether everything is ready, publishes nothing
$root = $PSScriptRoot
$from = "$root\build\upload"
$gh = @("$env:ProgramFiles\GitHub CLI\gh.exe", "$env:LOCALAPPDATA\Programs\GitHub CLI\gh.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $gh) { "GitHub's tool is missing. Install it with: winget install --id GitHub.cli -e"; exit 1 }
$repo = (Get-Content "$root\updates.json" -Raw | ConvertFrom-Json).repo
& $gh auth status --hostname github.com | Out-Null
if ($LASTEXITCODE) { "Not signed in to GitHub. Sign in with: gh auth login"; exit 1 }

# The three files have to belong together, or every game would throw the update away.
$files = "Blackout.zip", "Blackout.pck", "update.json" | ForEach-Object { "$from\$_" }
foreach ($f in $files) { if (-not (Test-Path $f)) { "$f is missing. Run pack.ps1 first."; exit 1 } }
$note = Get-Content "$from\update.json" -Raw -Encoding UTF8 | ConvertFrom-Json
if ((Get-FileHash "$from\Blackout.pck" -Algorithm SHA256).Hash -ne $note.sha256) { "The files in build\upload don't belong together. Run pack.ps1 again."; exit 1 }

$about = & $gh api "repos/$repo" | ConvertFrom-Json
if ($LASTEXITCODE) { "Can't reach $repo with this account."; exit 1 }
if ($about.private) { "$repo is private, so the game can't see it. Make it public first."; exit 1 }
if (-not $about.permissions.push) { "This account isn't allowed to publish to $repo."; exit 1 }
$n = [string]$note.number
$tag = "{0}-{1}-{2}-{3}" -f $n.Substring(0, 4), $n.Substring(4, 2), $n.Substring(6, 2), $n.Substring(8)
$there = @(& $gh release list --repo $repo --limit 100 --json tagName | ConvertFrom-Json | ForEach-Object { $_ } | ForEach-Object { $_.tagName })
if ($there | Where-Object { $_ -match '^\d{4}-\d\d-\d\d-\d{6}$' -and $_ -ge $tag }) { "This build, or a newer one, is already out. Run pack.ps1 to make a new one."; exit 1 }
if ($Check) { "Ready to publish $tag to $repo"; exit 0 }

# GitHub can't make a release in an empty repository. The address is GitHub's own stand-in, so no real one becomes public.
$branches = @(& $gh api "repos/$repo/branches" | ConvertFrom-Json | ForEach-Object { $_ })
if ($branches.Count -eq 0) {
    $me = & $gh api user | ConvertFrom-Json
    $who = @{ name = $me.login; email = "$($me.id)+$($me.login)@users.noreply.github.com" }
    $text = "# Blackout`n`nA free sci-fi RPG for friends.`n`nTo play, download **Blackout.zip** from [Releases](https://github.com/$repo/releases/latest), unzip it and start Blackout.exe. After that the game updates itself.`n`nCombat rules and numbers from The Last Gate, built on the Mercenaries of Astonia engine by Daniel Brockhaus. Free to play, never for sale.`n"
    $body = @{ message = "Add a README"; content = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($text)); author = $who; committer = $who } | ConvertTo-Json
    $temp = [IO.Path]::GetTempFileName()
    [IO.File]::WriteAllText($temp, $body)
    & $gh api --method PUT "repos/$repo/contents/README.md" --input $temp | Out-Null
    $bad = $LASTEXITCODE
    Remove-Item $temp
    if ($bad) { "Couldn't add the README."; exit 1 }
}
& "$root\source.ps1"
if ($LASTEXITCODE) { "The source could not go along, so nothing was published."; exit 1 }
$temp = [IO.Path]::GetTempFileName()
[IO.File]::WriteAllText($temp, [string]$note.notes)
& $gh release create $tag $files --repo $repo --title "Blackout $($note.day)" --notes-file $temp --latest
$bad = $LASTEXITCODE
Remove-Item $temp
if ($bad) { "Publishing failed. Players keep the version they have."; exit 1 }

# Kept, so that the next version still shows these notes.
$kept = "$root\data\releases.json"
$before = [IO.File]::ReadAllText($kept) | ConvertFrom-Json
$all = @([ordered]@{ number = [long]$note.number; day = [string]$note.day; notes = [string]$note.notes }) + @($before.releases | ForEach-Object { [ordered]@{ number = [long]$_.number; day = [string]$_.day; notes = [string]$_.notes } })
[IO.File]::WriteAllText($kept, (@{ releases = [object[]]$all } | ConvertTo-Json -Depth 5).Replace("`r", ""))

# Look at it the way the game does.
[Net.ServicePointManager]::SecurityProtocol = "Tls12"
$web = New-Object Net.WebClient
$seen = [Text.Encoding]::UTF8.GetString($web.DownloadData("https://github.com/$repo/releases/latest/download/update.json")) | ConvertFrom-Json
if ($seen.number -eq $note.number) { "Published: https://github.com/$repo/releases/tag/$tag" } else { "Published, but GitHub still shows the version before it. Look again in a minute." }