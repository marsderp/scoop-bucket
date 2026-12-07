# Temporary: captures Nidi screenshots on a fresh Windows runner for the README.
$ErrorActionPreference = 'Stop'
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class W {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int hh, bool r);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
  [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out RECT r, int s);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Ansi)] public struct DEVMODE {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmDeviceName;
    public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra; public int dmFields;
    public int dmPositionX, dmPositionY, dmDisplayOrientation, dmDisplayFixedOutput;
    public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmFormName;
    public short dmLogPixels; public int dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency;
    public int dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight; }
  [DllImport("user32.dll")] public static extern int EnumDisplaySettings(string d, int m, ref DEVMODE dm);
  [DllImport("user32.dll")] public static extern int ChangeDisplaySettings(ref DEVMODE dm, int f);
}
"@
Add-Type -AssemblyName System.Drawing
[W]::SetProcessDPIAware() | Out-Null
$out = "$env:GITHUB_WORKSPACE\out"; New-Item -ItemType Directory -Force $out | Out-Null

# Bigger screen if the virtual display allows it.
$dm = New-Object W+DEVMODE; $dm.dmSize = [Runtime.InteropServices.Marshal]::SizeOf($dm)
[W]::EnumDisplaySettings($null, -1, [ref]$dm) | Out-Null
foreach ($size in @(@(1920,1080), @(1600,900), @(1366,768))) {
  $dm.dmPelsWidth = $size[0]; $dm.dmPelsHeight = $size[1]; $dm.dmFields = 0x180000
  $r = [W]::ChangeDisplaySettings([ref]$dm, 0)
  Write-Host "resolution $($size -join 'x'): $r"
  if ($r -eq 0) { break }
}
$sw = [W]::GetSystemMetrics(0); $sh = [W]::GetSystemMetrics(1); Write-Host "screen ${sw}x${sh}"

function Rect() { $r = New-Object W+RECT; [W]::DwmGetWindowAttribute($script:h, 9, [ref]$r, 16) | Out-Null; $r }
function Shot($name) {
  $r = Rect
  $bmp = New-Object System.Drawing.Bitmap $sw, $sh
  [System.Drawing.Graphics]::FromImage($bmp).CopyFromScreen(0, 0, 0, 0, $bmp.Size)
  $bmp.Save("$out\$name-full.png", [System.Drawing.Imaging.ImageFormat]::Png)
  $w = $r.R - $r.L; $hh = $r.B - $r.T
  $crop = $bmp.Clone((New-Object System.Drawing.Rectangle $r.L, $r.T, $w, $hh), $bmp.PixelFormat)
  $crop.Save("$out\$name.png", [System.Drawing.Imaging.ImageFormat]::Png)
  Write-Host "saved $name ${w}x${hh} at $($r.L),$($r.T)"
}
function Click($x, $y) {
  $r = Rect
  $px = if ($x -lt 0) { $r.R + $x } else { $r.L + $x }
  $py = if ($y -lt 0) { $r.B + $y } else { $r.T + $y }
  [W]::SetCursorPos($px, $py) | Out-Null; Start-Sleep -Milliseconds 200
  [W]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); [W]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
  Start-Sleep -Milliseconds 300
  [W]::SetCursorPos($r.R + 200, $r.T + 200) | Out-Null   # park the pointer outside the window
}
function Full($name) {
  $bmp = New-Object System.Drawing.Bitmap $sw, $sh
  [System.Drawing.Graphics]::FromImage($bmp).CopyFromScreen(0, 0, 0, 0, $bmp.Size)
  $bmp.Save("$out\$name.png", [System.Drawing.Imaging.ImageFormat]::Png)
}
function Keys([byte[]]$mods, [byte]$key) {
  [W]::SetForegroundWindow($script:h) | Out-Null; Start-Sleep -Milliseconds 300
  foreach ($m in $mods) { [W]::keybd_event($m, 0, 0, [UIntPtr]::Zero) }
  [W]::keybd_event($key, 0, 0, [UIntPtr]::Zero); [W]::keybd_event($key, 0, 2, [UIntPtr]::Zero)
  [array]::Reverse($mods); foreach ($m in $mods) { [W]::keybd_event($m, 0, 2, [UIntPtr]::Zero) }
}
$CTRL = 0x11

# Install
$v = (Get-Content "$env:GITHUB_WORKSPACE\bucket\nidi.json" | ConvertFrom-Json).version
Invoke-WebRequest "https://nidi.marsdoo.com/v$v/Nidi_${v}_x64_en-US.msi" -OutFile "$env:RUNNER_TEMP\nidi.msi"
$p = Start-Process msiexec.exe -ArgumentList '/i', "`"$env:RUNNER_TEMP\nidi.msi`"", '/qn', '/norestart' -Wait -PassThru
Write-Host "msiexec exit $($p.ExitCode)"

# Demo config, then light theme (dark set later)
$cfgDir = "$env:APPDATA\com.marsderp.nidi"; New-Item -ItemType Directory -Force $cfgDir | Out-Null
Copy-Item "$env:GITHUB_WORKSPACE\.github\shots\config.json" "$cfgDir\config.json"

foreach ($theme in @('warmup', 'light', 'dark')) {
  $val = if ($theme -eq 'light') { 1 } else { 0 }
  $k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
  New-Item -Force $k -ErrorAction SilentlyContinue | Out-Null
  Set-ItemProperty $k AppsUseLightTheme $val -Type DWord; Set-ItemProperty $k SystemUsesLightTheme $val -Type DWord

  $exe = Get-ChildItem "$env:ProgramFiles\Nidi\*.exe" | Where-Object { $_.Name -notmatch 'unins' } | Select-Object -First 1
  (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 2
  $proc = Start-Process $exe.FullName -PassThru
  $script:h = [IntPtr]::Zero
  for ($i = 0; $i -lt 60 -and $script:h -eq [IntPtr]::Zero; $i++) {
    Start-Sleep 1
    $script:h = (Get-Process -Id $proc.Id).MainWindowHandle
  }
  Write-Host "window $script:h"
  $ww = [Math]::Min(1280, $sw - 40); $wh = [Math]::Min(800, $sh - 80)
  [W]::ShowWindow($script:h, 9) | Out-Null
  [W]::MoveWindow($script:h, 20, 20, $ww, $wh, $true) | Out-Null
  [W]::SetForegroundWindow($script:h) | Out-Null
  Start-Sleep 30
  Shot "start-$theme"
  if ($theme -eq 'warmup') { Click 34 333; Start-Sleep 20; Shot "warmup-click" }
  if ($theme -ne 'warmup') {
  Click 34 333; Start-Sleep 25; Shot "main-chatgpt-$theme"
  Click 34 441; Start-Sleep 25; Shot "main-perplexity-$theme"
  Click 34 387; Start-Sleep 20; Shot "main-claude-$theme"
  Click 34 333; Start-Sleep 3
  Click 34 486; Start-Sleep 3; Shot "drawer-$theme"; Click 34 486; Start-Sleep 2
  Click 34 -35; Start-Sleep 4; Shot "settings-$theme"
  Click 412 122; Start-Sleep 3; Shot "settings-services-$theme"
  Click 504 122; Start-Sleep 3; Shot "settings-workspaces-$theme"
  }
  Start-Process $exe.FullName -ArgumentList '--quit' -Wait
  Start-Sleep 8
  Get-Process -Id $proc.Id -ErrorAction SilentlyContinue | Stop-Process -Force
}
