# Where test windows go: on the second monitor when there is one, behind everything else, never taking focus.
# They stay in the taskbar, so you can bring one forward and watch.
Add-Type -AssemblyName System.Windows.Forms
Add-Type @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public class TestWindows {
    delegate bool Each(IntPtr h, IntPtr l);
    public struct Box { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] static extern bool EnumWindows(Each e, IntPtr l);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out Box r);
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int t, uint flags);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    static List<IntPtr> Of(uint id) {
        var found = new List<IntPtr>();
        EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == id && IsWindowVisible(h)) found.Add(h); return true; }, IntPtr.Zero);
        return found;
    }
    // 1 = bottom of the pile; 0x11 = keep the size, don't activate
    public static int Behind(uint id, int x, int y) {
        var all = Of(id);
        foreach (var h in all) SetWindowPos(h, (IntPtr)1, x, y, 0, 0, 0x11);
        return all.Count;
    }
    public static string Where(uint id) {
        var s = "";
        foreach (var h in Of(id)) { Box r; GetWindowRect(h, out r); s += "[" + r.Left + "," + r.Top + "] front=" + (h == GetForegroundWindow()) + " "; }
        return s;
    }
}
'@

# The top left corner for test window number $Number.
function Get-TestCorner([int]$Number = 0) {
    $screen = [Windows.Forms.Screen]::AllScreens | Sort-Object Primary | Select-Object -First 1
    [pscustomobject]@{ X = $screen.WorkingArea.X + 10 + 40 * $Number; Y = $screen.WorkingArea.Y + 10 + 40 * $Number }
}

# Godot counts from the top left corner of all monitors together, Windows from the main one.
function Enable-TestWindows([string]$Root) {
    $corner = Get-TestCorner
    $all = [Windows.Forms.SystemInformation]::VirtualScreen
    $x = $corner.X - $all.X + 8; $y = $corner.Y - $all.Y + 31
    [IO.File]::WriteAllText("$Root\override.cfg", "[display]`nwindow/size/no_focus=true`nwindow/size/initial_position_type=0`nwindow/size/initial_position=Vector2i($x, $y)`n")
}

function Disable-TestWindows([string]$Root) {
    if (Test-Path "$Root\override.cfg") { Remove-Item "$Root\override.cfg" }
}

# Puts the windows these processes (or the games they started) open behind everything else, as soon as they appear.
function Move-TestWindows([int[]]$Started, [int]$Seconds = 15) {
    $waiting = @($Started); $until = (Get-Date).AddSeconds($Seconds)
    while ($waiting.Count -and (Get-Date) -lt $until) {
        $games = @(Get-CimInstance Win32_Process -Filter "Name LIKE 'Godot%'")
        $left = @()
        foreach ($id in $waiting) {
            $corner = Get-TestCorner ([Array]::IndexOf($Started, $id))
            $moved = 0
            foreach ($one in @($id) + @($games | Where-Object { $_.ParentProcessId -eq $id } | ForEach-Object { [int]$_.ProcessId })) { $moved += [TestWindows]::Behind([uint32]$one, $corner.X, $corner.Y) }
            if (-not $moved -and (Get-Process -Id $id -ErrorAction SilentlyContinue)) { $left += $id }
        }
        $waiting = $left
        if ($waiting.Count) { Start-Sleep -Milliseconds 100 }
    }
}
