# Turns each *.plan into a tile grid (.txt), a picture (.png) and the copy the game loads (data\plans), and checks that it can be played through.
# Tiles are 2 m. room/hall/fill: x y width height. gate: a door that needs that key. short: opens from the side given last.
param([string]$Only = '*')
Add-Type -AssemblyName System.Drawing
$px = 26; $sides = @(@(0,-1),@(0,1),@(-1,0),@(1,0))
$paint = @{ '#'='2b323b'; '.'='565f69'; '='='8a6a3c'; 'o'='c2541d'; '~'='1f6f78'; 'x'='a07a45'; 'T'='b9c2cc'; '1'='e0c22e'; '2'='4fa3ff'; 'S'='59d185'; 'b'='46505c'; ','='8a8272'; ':'='34443a'; '+'='b48e4e'; 'v'='8fc7cf'; 'd'='c98a2b' }
function New-Color($h){ [Drawing.ColorTranslator]::FromHtml("#$h") }
$plain = $px; $base = $paint.Clone()
foreach ($file in Get-ChildItem "$PSScriptRoot\$Only.plan") {
    $paint = $base.Clone(); $g = $null; $labels = @(); $things = @(); $enemies = @(); $shorts = @(); $doors = @(); $names = @{}; $name = ''; $about = ''; $ranks = ''; $called = ''; $open = $false; $draft = $false; $export = $false; $paint['o'] = 'c2541d'; $paint[':'] = '34443a'; $px = $plain; $quests = @(); $ways = @(); $marks = [ordered]@{}; $paths = @(); $stops = @(); $says = @{}; $links = @(); $many = $false
    foreach ($line in Get-Content $file.FullName) {
        if ($line -match '^# (.*)') { $about = $Matches[1]; continue }
        $p = $line.Trim() -split '\s+'; if (-not $p[0]) { continue }
        switch ($p[0]) {
            'zone' { $name = $p[1..9] -join ' ' }
            'ranks' { $ranks = "$($p[1])-$($p[2])" }
            'named' { $called = $p[1..9] -join ' ' }
            'size' { $w = [int]$p[1]; $h = [int]$p[2]; $g = New-Object 'char[,]' $w,$h; for($x=0;$x -lt $w;$x++){for($y=0;$y -lt $h;$y++){$g[$x,$y]='#'}} }
            'name' { $names[$p[1]] = $p[2..14] -join ' ' }
            'open' { $open = $true; $paint['o'] = '1d4f8a' }
            'draft' { $draft = $true }
            'anyway' { $many = $true }  # there are ways to the boss that need no key
            'export' { $export = $true }
            'scale' { $px = [int]$p[1] }
            'house' { $rx,$ry,$rw,$rh = [int[]]$p[1..4]; for($x=$rx;$x -lt $rx+$rw;$x++){for($y=$ry;$y -lt $ry+$rh;$y++){ $g[$x,$y] = $(if ($x -eq $rx -or $y -eq $ry -or $x -eq $rx+$rw-1 -or $y -eq $ry+$rh-1) { [char]'#' } else { [char]$p[5] }) }}; $labels += ,@($rx,($ry+1),($p[6..12] -join ' ')) }
            'quest' { $quests += [pscustomobject]@{K="Q$($p[1])";N=$p[1];X=[int]$p[2];Y=[int]$p[3];TX=[int]$p[4];TY=[int]$p[5]} }
            # Extra marks for places with their own rules: mark KEY sign color legend. path color legend_with_underscores x y x y ... stop: where the route goes, in order.
            'mark' { $paint[':'] = '3f8a4c'; $marks[$p[1]] = @($p[2],$p[3],($p[4..14] -join ' ')) }
            # paint: what a tile looks like and means in this place. Put it after the marks.
            'paint' { $paint[$p[1]] = $p[2]; $says[$p[1]] = @(($p[3..14] -join ' '),$p[2]) }
            'path' { $paths += [pscustomobject]@{Hue=$p[1];Text=$p[2].Replace('_',' ');At=[int[]]$p[3..($p.Count-1)]} }
            'stop' { $stops += [pscustomobject]@{K='stop';X=[int]$p[1];Y=[int]$p[2]} }
            'way' { $ways += [pscustomobject]@{K='W';X=[int]$p[1];Y=[int]$p[2];Text=($p[3..9] -join ' ')} }
            'label' { $labels += ,@([int]$p[1],[int]$p[2],($p[3..9] -join ' ')) }
            'put' { for($i=2;$i -lt $p.Count;$i+=2){ $things += [pscustomobject]@{K=$p[1];X=[int]$p[$i];Y=[int]$p[$i+1]} } }
            # stairs: letter x y x y name. Connects two tiles, for places with several floors. chute: the same, but one way.
            # trip: a chute that the place's own rules take you through, so the game gets no stairs for it.
            { $_ -in 'stairs','chute','trip' } { $links += [pscustomobject]@{K=$p[1];X=[int]$p[2];Y=[int]$p[3];TX=[int]$p[4];TY=[int]$p[5];One=($p[0] -ne 'stairs');Trip=($p[0] -eq 'trip');Text=($p[6..14] -join ' ')} }
            'enemy' { $enemies += [pscustomobject]@{K=$p[1];X=[int]$p[2];Y=[int]$p[3];Tier=$p[4];Rank=[int]$p[5];N=[int]$p[6];Wakes=$p[8]} }
            'corner' { $a,$b,$cw,$ch,$cut = [int[]]$p[1..5]; for($i=0;$i -lt $cut;$i++){for($j=0;$j -lt $cut-$i;$j++){ $g[($a+$i),($b+$j)]='#'; $g[($a+$cw-1-$i),($b+$j)]='#'; $g[($a+$i),($b+$ch-1-$j)]='#'; $g[($a+$cw-1-$i),($b+$ch-1-$j)]='#' }} }
            default {
                $c = '.'; $o = 1; if ($p[0] -in 'fill','gate','short') { $c = $p[1]; $o = 2 }
                $rx,$ry,$rw,$rh = [int[]]$p[$o..($o+3)]
                for($x=$rx;$x -lt $rx+$rw;$x++){for($y=$ry;$y -lt $ry+$rh;$y++){ $g[$x,$y]=$c }}
                if ($p[0] -eq 'room') { $labels += ,@($rx,$ry,($p[5..9] -join ' ')) }
                if ($p[0] -eq 'gate') { $one = [ordered]@{key=$p[1];rect=@($rx,$ry,$rw,$rh)}; if ($p.Count -gt 7) { $one.from = @([int]$p[6],[int]$p[7]) }; $doors += $one }
                if ($p[0] -eq 'short') { $doors += [ordered]@{key='';rect=@($rx,$ry,$rw,$rh);from=@([int]$p[6],[int]$p[7])} }
                if ($p[0] -eq 'short') { $shorts += ,@($rx,$ry,$rw,$rh,[int]$p[6],[int]$p[7]) }
            }
        }
    }
    $trouble = @()
    foreach ($k in $things.K | Select-Object -Unique) { if (-not $marks.Contains($k) -and $k -notmatch '^([@HVRCLNW]|K\d)$') { $trouble += "put $k needs a mark $k line, or the game never gets it" } }
    $places = $things + $enemies + $quests + $ways + @($quests | ForEach-Object { [pscustomobject]@{K="Site $($_.N)";X=$_.TX;Y=$_.TY} })
    foreach ($t in $places) { if ("$($g[$t.X,$t.Y])" -ne "$($t.Wakes)" -and $g[$t.X,$t.Y] -notin '.','~',',',':','+','v','d' -and -not ($g[$t.X,$t.Y] -eq '=' -and $marks.Contains($t.K))) { $trouble += "$($t.K) at $($t.X),$($t.Y) stands in '$($g[$t.X,$t.Y])'" } }
    # Steps from a tile with some doors open. Returns distance and where each tile was reached from.
    function Get-Steps($from,[string]$unlocked) {
        $d = @{}; $back = @{}; $q = New-Object Collections.Queue; $q.Enqueue(@($from.X,$from.Y)); $d["$($from.X),$($from.Y)"] = 0
        while ($q.Count) { $c = $q.Dequeue()
            foreach ($l in $links) { $to = $(if ($c[0] -eq $l.X -and $c[1] -eq $l.Y) { @($l.TX,$l.TY) } elseif (-not $l.One -and $c[0] -eq $l.TX -and $c[1] -eq $l.TY) { @($l.X,$l.Y) })
                if ($to -and -not $d.ContainsKey($to -join ',')) { $d[$to -join ','] = $d["$($c[0]),$($c[1])"]+1; $back[$to -join ','] = $c; $q.Enqueue($to) } }
            foreach ($s in $sides) { $x=$c[0]+$s[0]; $y=$c[1]+$s[1]
            if ($x -lt 0 -or $y -lt 0 -or $x -ge $w -or $y -ge $h -or $d.ContainsKey("$x,$y")) { continue }
            if ((".~,:+vd$unlocked").IndexOf(($g[$x,$y])) -lt 0) { continue }
            $d["$x,$y"] = $d["$($c[0]),$($c[1])"]+1; $back["$x,$y"] = $c; $q.Enqueue(@($x,$y)) } }
        return $d,$back
    }
    $start = $things | Where-Object K -ceq '@'; $boss = $enemies | Where-Object K -ceq 'B'
    $keys = @($things | Where-Object { $_.K -match '^K\d' } | Sort-Object K)
    $have = ''; $at = $start; $meters = 0; $routes = @()
    if ($open) { $have = '12' }
    foreach ($stop in @($keys + $boss + $stops | Where-Object { $_ })) {
        $d,$back = Get-Steps $at $have
        $here = "$($stop.X),$($stop.Y)"
        if ($stop.K -cne 'B' -and -not $many) { $early,$null = Get-Steps $start $have; if ($early.ContainsKey("$($boss.X),$($boss.Y)")) { $trouble += "The boss can be reached without $($stop.K)" } }
        if (-not $d.ContainsKey($here)) { $trouble += "$($stop.K) can't be reached"; break }
        $meters += $d[$here]*2; $line = @(,@($stop.X,$stop.Y)); $c = $here; while ($back.ContainsKey($c)) { $line += ,$back[$c]; $c = $back[$c] -join ',' }
        $routes += ,$line; $at = $stop; if ($stop.K -match '\d') { $have += $stop.K.Substring(1) }
    }
    foreach ($s in $shorts) { $d,$null = Get-Steps $start $have; if (-not $d.ContainsKey("$($s[4]),$($s[5])")) { $trouble += 'A shortcut has no way to its opening side' } }
    if ($marks.Contains("dial")) { $have += "12" }  # a dial opens these, not a key
    $all,$null = Get-Steps $start "${have}S"
    foreach ($r in $paths) { for($i=0;$i -lt $r.At.Count-2;$i+=2) { $x,$y,$tx,$ty = $r.At[$i..($i+3)]
        if ($x -ne $tx -and $y -ne $ty) { $trouble += "$($r.Text): $x,$y to $tx,$ty is not straight" }
        while ($true) { if (-not $all.ContainsKey("$x,$y")) { $trouble += "$($r.Text) runs into something at $x,$y" }; if ($x -eq $tx -and $y -eq $ty) { break }; $x += [Math]::Sign($tx-$x); $y += [Math]::Sign($ty-$y) } } }
    foreach ($t in $places) { $x=$t.X; $y=$t.Y; if (-not ($all.ContainsKey("$x,$y") -or ($g[$x,$y] -eq '=' -and ($sides | Where-Object { $all.ContainsKey("$($x+$_[0]),$($y+$_[1])") })))) { $trouble += "$($t.K) at $($t.X),$($t.Y) is cut off" } }
    foreach ($a in $enemies) { foreach ($b in $enemies) { if ($a.K -clt $b.K) { $gap=[Math]::Sqrt([Math]::Pow($a.X-$b.X,2)+[Math]::Pow($a.Y-$b.Y,2)); if ($gap -lt 4 -and -not $open) { $trouble += "Groups $($a.K) and $($b.K) are only $([int]($gap*2)) m apart" } } } }
    $rows = for($y=0;$y -lt $h;$y++){ -join (0..($w-1) | ForEach-Object { $g[$_,$y] }) }
    [IO.File]::WriteAllText("$PSScriptRoot\$($file.BaseName).txt", ($rows -join "`n")+"`n")
    # The copy for the game: square, with a space for solid ground that no one can see.
    $n = [Math]::Max($w,$h)
    $tiles = for($y=0;$y -lt $n;$y++){ -join (0..($n-1) | ForEach-Object { $x=$_
        if ($x -lt $w -and $y -lt $h -and $g[$x,$y] -ne '#') { $g[$x,$y] } else {
            $edge = $false; for($i=[Math]::Max(0,$x-1);$i -le [Math]::Min($w-1,$x+1);$i++){for($j=[Math]::Max(0,$y-1);$j -le [Math]::Min($h-1,$y+1);$j++){ if ($g[$i,$j] -ne '#') { $edge=$true } }}
            if ($edge) { '#' } else { ' ' } } }) }
    function Get-Spots($k) { '[' + (($things | Where-Object K -ceq $k | ForEach-Object { "[$($_.X), $($_.Y)]" }) -join ', ') + ']' }
    $low, $high = $ranks.Split('-'); $middle = [Math]::Floor(([int]$low + [int]$high) / 2)
    $groups = @($enemies | ForEach-Object { $one = [ordered]@{key=$_.K;at=@($_.X,$_.Y);tier=$_.Tier;rank=$_.Rank;count=$_.N}; if ($_.Wakes) { $one.wakes = $_.Wakes }; $one })
    foreach ($t in $things | Where-Object { $_.K -match '^(K\d|H)$' }) { $one = [ordered]@{key=$t.K;at=@($t.X,$t.Y);tier='regular';rank=$middle;count=1;holds=$(if($t.K -ceq 'H'){'vault'}else{$t.K.Substring(1)})}; if ($names[$t.K]) { $one.name = $names[$t.K] }; $groups += $one }
    $lines = @("  ""start"": [$($start.X), $($start.Y)]")
    foreach ($k in 'V','R','C','L') { $lines += '  "' + @{V='vault';R='relays';C='caches';L='landmarks'}[$k] + '": ' + (Get-Spots $k) }
    foreach ($t in $things | Where-Object K -ceq 'W') { $lines += "  ""work"": [$($t.X), $($t.Y)]" }
    # Named places in a town: g and s for who sends you and where to, n for services, w for ways out.
    $spots = @($quests | ForEach-Object { """g$($_.N)"": [$($_.X), $($_.Y)]"; """s$($_.N)"": [$($_.TX), $($_.TY)]" })
    $n = 0; $spots += @($things | Where-Object K -ceq 'N' | ForEach-Object { $n++; """n$n"": [$($_.X), $($_.Y)]" })
    $n = 0; $spots += @($ways | ForEach-Object { $n++; """w$n"": [$($_.X), $($_.Y)]" })
    if ($spots) { $lines += '  "spots": {' + ($spots -join ', ') + '}' }
    # Things with their own rules, by kind, and the rounds someone walks.
    $kinds = @($marks.Keys | Where-Object { $_ -notmatch '^K\d' })
    if ($kinds) { $lines += '  "marks": {' + (($kinds | ForEach-Object { """$_"": " + (Get-Spots $_) }) -join ', ') + '}' }
    $steps = @($links | Where-Object { -not $_.Trip })
    if ($steps) { $lines += '  "stairs": [' + (($steps | ForEach-Object { ConvertTo-Json ([ordered]@{key=$_.K;at=@($_.X,$_.Y);to=@($_.TX,$_.TY);one_way=$_.One;name=$_.Text}) -Compress }) -join ', ') + ']' }
    if ($paths) { $lines += '  "paths": [' + (($paths | ForEach-Object { $r = $_.At; '[' + ((0..($r.Count/2-1) | ForEach-Object { "[$($r[$_*2]), $($r[$_*2+1])]" }) -join ', ') + ']' }) -join ', ') + ']' }
    $long = [ordered]@{gates=$doors;groups=$groups;rows=$tiles}
    foreach ($k in $long.Keys) { $lines += "  ""$k"": [`n" + (($long[$k] | ForEach-Object { '    ' + (ConvertTo-Json $_ -Compress) }) -join ",`n") + "`n  ]" }
    $folder = Join-Path (Split-Path $PSScriptRoot) 'data\plans'; New-Item -ItemType Directory -Force $folder | Out-Null
    if (-not $trouble -and ($export -or -not $open) -and -not $draft) { [IO.File]::WriteAllText("$folder\$($file.BaseName).json", "{`n" + ($lines -join ",`n") + "`n}`n") }
    # Picture
    $top = 64; $bmp = New-Object Drawing.Bitmap ($w*$px),($h*$px+$top+$(if ($draft) {136} else {62})); $c = [Drawing.Graphics]::FromImage($bmp)
    $c.SmoothingMode='AntiAlias'; $c.TextRenderingHint='AntiAliasGridFit'; $c.Clear((New-Color '14181d'))
    $big = New-Object Drawing.Font 'Segoe UI Semibold',17; $small = New-Object Drawing.Font 'Segoe UI',10; $mark = New-Object Drawing.Font 'Segoe UI Semibold',10
    $white=[Drawing.Brushes]::White; $gray=New-Object Drawing.SolidBrush (New-Color 'aab4be'); $mid=New-Object Drawing.StringFormat; $mid.Alignment='Center'; $mid.LineAlignment='Center'
    $c.DrawString($(if ($called) { "$name   ($called)" } else { "$name   (ranks $ranks)" }),$big,$white,8,4); $c.DrawString($about,$small,$gray,10,38)
    for($x=0;$x -lt $w;$x++){for($y=0;$y -lt $h;$y++){ $b=New-Object Drawing.SolidBrush (New-Color $paint["$($g[$x,$y])"]); $c.FillRectangle($b,$x*$px,$y*$px+$top,$px-1,$px-1) }}
    $tint = @{0='e0c22e';1='4fa3ff';2='ff5a5a'}; $n=0
    foreach ($r in $routes) { $hue = if ($n -eq $routes.Count-1) {'ff5a5a'} else {$tint[$n]}; $pen=New-Object Drawing.Pen ([Drawing.Color]::FromArgb(150,(New-Color $hue))),3; $o=($n-1)*4
        $pts=[Drawing.PointF[]]($r | ForEach-Object { New-Object Drawing.PointF ($_[0]*$px+$px/2+$o),($_[1]*$px+$px/2+$top+$o) }); for ($i=1;$i -lt $pts.Count;$i++) { if ([Math]::Abs($pts[$i].X-$pts[$i-1].X)+[Math]::Abs($pts[$i].Y-$pts[$i-1].Y) -lt $px*1.5) { $c.DrawLine($pen,$pts[$i-1],$pts[$i]) } }; $n++ }
    function Add-Dot($x,$y,$text,$fill,$ink='White'){ $c.FillEllipse((New-Object Drawing.SolidBrush (New-Color $fill)),$x*$px+1,$y*$px+$top+1,$px-3,$px-3); $c.DrawString($text,$mark,[Drawing.Brushes]::$ink,(New-Object Drawing.RectangleF ($x*$px-4),($y*$px+$top),($px+8),$px),$mid) }
    $look=@{'@'=@('GO','2fa866');'K1'=@('K1','e0c22e');'K2'=@('K2','4fa3ff');'H'=@('VK','d98a1f');'V'=@('V','d98a1f');'R'=@('R','a8562c');'C'=@('C','7a6428');'L'=@('L','3aa0b8');'N'=@('','dfe6ee');'W'=@('W','e04fc0')}
    if ($open) { $look['L'][0]=$(if ($quests) {'B'} else {'B'}); $look['R'][0]='N' }
    foreach ($k in $marks.Keys) { $look[$k] = @($marks[$k][0],$marks[$k][1]) }
    foreach ($r in $paths) { $pen=New-Object Drawing.Pen (New-Color $r.Hue),3; $pen.DashStyle="Dash"; $pen.CustomEndCap=New-Object Drawing.Drawing2D.AdjustableArrowCap 4,5
        $pts=[Drawing.PointF[]]$(for($i=0;$i -lt $r.At.Count;$i+=2){ New-Object Drawing.PointF ($r.At[$i]*$px+$px/2+5),($r.At[$i+1]*$px+$px/2+$top+5) }); $c.DrawLines($pen,$pts) }
    foreach ($l in $links) { Add-Dot $l.X $l.Y $l.K '101418'; Add-Dot $l.TX $l.TY $l.K '101418' }
    foreach ($t in $things) { Add-Dot $t.X $t.Y $look[$t.K][0] $look[$t.K][1] }
    foreach ($e in $enemies) { $f=@{stray='8a4a4a';grunt='8a4a4a';regular='b83a3a';elite='c0307a';boss='ff2020'}[$e.Tier]; Add-Dot $e.X $e.Y $(if($open -and $quests){''}elseif($e.Tier -eq 'boss'){'B'}elseif($e.N -gt 1){"x$($e.N)"}else{''}) $f }
    foreach ($q in $quests) { Add-Dot $q.TX $q.TY $q.N 'd01f2f'; Add-Dot $q.X $q.Y $q.N '1f5fd0' }
    foreach ($v in $ways) { Add-Dot $v.X $v.Y '>' 'e04fc0'; $z=$c.MeasureString($v.Text,$small); $c.DrawString($v.Text,$small,[Drawing.Brushes]::White,[Math]::Max(2,[Math]::Min($w*$px-$z.Width-4,$v.X*$px-$z.Width/2)),($v.Y*$px+$top+$px+2)) }
    foreach ($l in $labels) { $z=$c.MeasureString($l[2],$small); $c.FillRectangle((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(190,10,12,15))),$l[0]*$px,$l[1]*$px+$top-19,$z.Width,18); $c.DrawString($l[2],$small,$white,$l[0]*$px,$l[1]*$px+$top-19) }
    $x=10; $y=$h*$px+$top+8
    $key = @(@('Enemy','b83a3a'),@('Weaker (x = how many)','8a4a4a'),@('Elite','c0307a'),@('Boss','ff2020'),@('K1/K2 key carrier','e0c22e'),@('Locked door','e0c22e'),@('Shortcut, opens from the far side','59d185'),@('VK vault key','d98a1f'),@('V vault','d98a1f'),@('R relay','a8562c'),@('C cache','7a6428'),@('L landmark','3aa0b8'),@('Low cover','8a6a3c'),@('Crates','a07a45'),@('Water','1f6f78'),@('Pit','c2541d'))
    if (-not ($things | Where-Object K -ceq 'V')) { $key[4] = @('K1/K2 what opens the doors','e0c22e'); $key = $key[0..6] + $key[10..15] }
    if ($open -and $quests) { $key = @(@('Who sends you','1f5fd0'),@('Where it happens','d01f2f'),@('Shops and services','dfe6ee'),@('B dead beacon','3aa0b8'),@('Enemies','b83a3a'),@('Way out','e04fc0'),@('Safe street','8a8272'),@('Lit building','b48e4e'),@('Dark building','565f69'),@('Deep water','1d4f8a'),@('Locked','e0c22e')) }
    elseif ($open) { $key = @(@('GO Way in','2fa866'),@('N Signal node','a8562c'),@('Enemies','b83a3a'),@('V vault, opens for 30 s after a surge','d98a1f'),@('B dead beacon','3aa0b8'),@('Low cover','8a6a3c'),@('Crates','a07a45')) }
    if ($marks.Count -or $paths.Count) {
        $key = @(,@("GO Way in","2fa866")) + @($marks.Keys | ForEach-Object { ,@("$($marks[$_][0]) $($marks[$_][2])".Trim(),$marks[$_][1]) }) + @($links | ForEach-Object { ,@("$($_.K)  $($_.Text)","101418") }) + @($paths | ForEach-Object { ,@($_.Text,$_.Hue) })
        $used = $rows -join ""
        foreach ($i in '2','3','T','o') { if ($says[$i] -and $used.Contains($i)) { $key += ,$says[$i] } }
        foreach ($i in @(("1","Locked","e0c22e"),("S","Shortcut, opens from the far side","59d185"),("=","Blocks the way, not the view","8a6a3c"),("x","Crates and wrecks","a07a45"),(":","Ferns to hide in","3f8a4c"),("v","Broken glass, loud","8fc7cf"),("~","Shallow water, loud","1f6f78"),("d","Shutter you can drop","c98a2b")) + $(if ($open) { ,@(",","Safe street","8a8272") + ,@("o","Deep water, no way across","1d4f8a") })) { if ($used.Contains($i[0])) { if ($says[$i[0]]) { $key += ,$says[$i[0]] } else { $key += ,@($i[1],$i[2]) } } }
        if ($names["B"]) { $key += ,@("B $($names["B"])","ff2020") }
        if ($enemies | Where-Object Tier -ne "boss") { $key += ,@("Enemies (x = how many)","b83a3a") }; if ($enemies | Where-Object Tier -eq "elite") { $key += ,@("Elite","c0307a") } }
    foreach ($i in $key) {
        $z=$c.MeasureString([string]$i[0],$small).Width; if ($x+$z+24 -gt $w*$px) { $x=10; $y+=24 }
        $c.FillRectangle((New-Object Drawing.SolidBrush (New-Color $i[1])),$x,$y+3,13,13); $c.DrawString($i[0],$small,$gray,$x+16,$y); $x+=$z+28 }
    $c.Dispose(); $bmp.Save("$PSScriptRoot\$($file.BaseName).png"); $bmp.Dispose()
    if ($quests) { foreach ($q in $quests) { $d,$null = Get-Steps $q '12'; "  quest $($q.N): $($d["$($q.TX),$($q.TY)"]*2) m from giver to site" } }
    "{0}: {1} x {2} m, {3} groups, {4} enemies, shortest full route {5} m" -f $name,($w*2),($h*2),$enemies.Count,(($enemies | Measure-Object N -Sum).Sum+$(if ($open -or -not $boss -or $marks.Count) {0} else {$keys.Count+1})),$meters
    if ($trouble) { $trouble | ForEach-Object { "  PROBLEM $_" } } elseif ($open) { '  Every spot can be reached' } else { $(if ($boss) { '  Every spot can be reached, and the boss only with the keys' } else { '  Every spot can be reached' }) }
}
