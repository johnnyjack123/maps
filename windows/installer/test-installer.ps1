# Installs a setup file, opens links with it and removes it again.
# For CI: it changes the installed programs of the computer it runs on.
param(
  [Parameter(Mandatory)] [string] $Setup,
  # Receives a screenshot after each link.
  [Parameter(Mandatory)] [string] $OutDir
)
$ErrorActionPreference = 'Stop'
$app = "$env:LOCALAPPDATA\Programs\johnnyjack123 Maps"
$scheme = 'HKCU:\Software\Classes\jjmaps'
New-Item -ItemType Directory -Force $OutDir | Out-Null

function Wait-Until([string] $What, [int] $Seconds, [scriptblock] $Condition) {
  $deadline = (Get-Date).AddSeconds($Seconds)
  while (-not (& $Condition)) {
    if ((Get-Date) -gt $deadline) { throw "Timed out waiting for: $What" }
    Start-Sleep -Milliseconds 500
  }
}

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace Native -Name Window -MemberDefinition @'
[StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr window, IntPtr target, uint flags);
'@

# Draws the window itself: the setup screens of a fresh Windows can cover it.
function Save-Screenshot([string] $Name) {
  $window = (Get-App)[0].MainWindowHandle
  $rect = New-Object Native.Window+Rect
  [void] [Native.Window]::GetWindowRect($window, [ref] $rect)
  $image = New-Object System.Drawing.Bitmap ($rect.Right - $rect.Left), ($rect.Bottom - $rect.Top)
  $canvas = [System.Drawing.Graphics]::FromImage($image)
  $target = $canvas.GetHdc()
  # PW_RENDERFULLCONTENT includes what the graphics card draws.
  [void] [Native.Window]::PrintWindow($window, $target, 2)
  $canvas.ReleaseHdc($target)
  $image.Save((Join-Path (Resolve-Path $OutDir) "$Name.png"))
}

function Get-App { @(Get-Process maps -ErrorAction SilentlyContinue) }

$silent = '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART'
$run = Start-Process (Resolve-Path $Setup) $silent -Wait -PassThru
if ($run.ExitCode -ne 0) { throw "Setup failed with exit code $($run.ExitCode)" }
$command = (Get-Item "$scheme\shell\open\command").GetValue('')
if ($command -ne "`"$app\maps.exe`" `"%1`"") { throw "Links are registered to: $command" }

Start-Process 'jjmaps://place?at=51.05196,13.74162,Frauenkirche&kind=place_of_worship'
Wait-Until 'the window' 60 { (Get-App | Where-Object MainWindowHandle -ne 0).Count -gt 0 }
Start-Sleep 12
Save-Screenshot 'place'
$first = (Get-App)[0].Id

Start-Process 'jjmaps://route?by=car&stop=51.05040,13.73730,Altmarkt&stop=51.16625,13.47144,Dom%20zu%20Mei%C3%9Fen'
Start-Sleep 12
Save-Screenshot 'route'
$running = Get-App
if ($running.Count -ne 1 -or $running[0].Id -ne $first) { throw 'The second link did not go to the open window.' }
if (-not $running[0].Responding) { throw 'The app hangs.' }

$running | Stop-Process -Force
Wait-Until 'the app to end' 20 { (Get-App).Count -eq 0 }
Start-Process "$app\unins000.exe" $silent -Wait
Wait-Until 'the uninstaller' 30 { -not (Test-Path "$app\maps.exe") -and -not (Test-Path $scheme) }
'Installed, opened two links in one window and uninstalled.'
