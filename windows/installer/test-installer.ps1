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

function Save-Screenshot([string] $Name) {
  Add-Type -AssemblyName System.Drawing, System.Windows.Forms
  $area = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $image = New-Object System.Drawing.Bitmap $area.Width, $area.Height
  [System.Drawing.Graphics]::FromImage($image).CopyFromScreen($area.Location, [System.Drawing.Point]::Empty, $area.Size)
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
