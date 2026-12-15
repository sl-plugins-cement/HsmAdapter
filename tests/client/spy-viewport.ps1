param($Context)
$ErrorActionPreference = 'Stop'

# Use the mirror's real, persistent ReinforcementsSystem objective. Resize only this
# windowed lab client, between takes (the recorder requires a fixed framebuffer).
if (-not ('HintViewport' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class HintViewport {
    [StructLayout(LayoutKind.Sequential)] struct Rect { public int left, top, right, bottom; }
    [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr window, out Rect rect);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr window, out Rect rect);
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int w, int h, uint flags);
    public static void Resize(IntPtr window, int width, int height) {
        Rect outer, inner;
        if (!GetWindowRect(window, out outer) || !GetClientRect(window, out inner) ||
            !SetWindowPos(window, IntPtr.Zero, 0, 0, width + outer.right - outer.left - inner.right,
                height + outer.bottom - outer.top - inner.bottom, 0x16)) // no move, z-order or activation
            throw new InvalidOperationException("Could not resize the lab client");
    }
}
'@
}

# Let opening special roles settle before providing a human cover identity.
$null = Start-LabScene -Role Tutorial
$null = Invoke-LabInput @{frames=300}
$scene = Start-LabScene -Role Scientist -Round keep
$actorId = $scene.me.id
$initial = (Invoke-LabInput @{frames=2}).screen
$window = (Get-Process -Id $Context.ClientId).MainWindowHandle
function Set-SpyViewport([int]$Width, [int]$Height) {
    [HintViewport]::Resize($window, $Width, $Height)
    $null = Wait-LabCondition {
        param($receipt)
        $screen = $receipt.screen
        $screen.width -eq $Width -and $screen.height -eq $Height
    } -Message "Framebuffer did not reach ${Width}x${Height}" -Seconds 6
}

try {
    Set-SpyViewport 1024 768
    $null = Invoke-LabServer "/reinforcements spy $actorId" -Expect 'as the hidden GOC spy|already the GOC spy'
    $null = Invoke-LabScreenshot -Name spy-initial-4-3 -Frames 420
    Set-SpyViewport 1280 720
    $null = Invoke-LabScreenshot -Name spy-wide -Frames 90
    Set-SpyViewport 1280 800
    $null = Invoke-LabScreenshot -Name spy-16-10 -Frames 90
    Set-SpyViewport 1024 768
    $null = Invoke-LabScreenshot -Name spy-4-3 -Frames 90
    Invoke-LabTake 'spy-4-3' {
        $null = Invoke-LabInput @{frames=180;capture=$true}
    }
    Set-SpyViewport 1280 720
    $null = Invoke-LabScreenshot -Name spy-restored -Frames 90
} finally {
    Set-SpyViewport $initial.width $initial.height
}
$null = Start-LabScene -Role Tutorial -Round keep
$null = Invoke-LabScreenshot -Name spy-cleared -Frames 90
