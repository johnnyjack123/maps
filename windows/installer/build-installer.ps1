# Compiles maps.iss into maps-<version>-windows-<arch>-setup.exe.
# Used by CI; installs Inno Setup first when the runner does not have it.
param(
  [Parameter(Mandatory)] [ValidateSet('x64', 'arm64')] [string] $Arch,
  [Parameter(Mandatory)] [string] $Version,
  [Parameter(Mandatory)] [string] $BuildDir,
  [Parameter(Mandatory)] [string] $OutDir
)
$ErrorActionPreference = 'Stop'

function Find-Iscc {
  @(${env:ProgramFiles(x86)}, $env:ProgramFiles, "$env:LOCALAPPDATA\Programs") |
    Where-Object { $_ -and (Test-Path $_) } |
    ForEach-Object { Get-ChildItem $_ -Filter 'Inno Setup*' -Directory } |
    ForEach-Object { Join-Path $_.FullName 'ISCC.exe' } |
    Where-Object { Test-Path $_ } |
    Select-Object -First 1
}

$iscc = Find-Iscc
if (-not $iscc) {
  choco install innosetup -y --no-progress | Out-Null
  $iscc = Find-Iscc
}
if (-not $iscc) { throw 'Inno Setup compiler (ISCC.exe) not found' }

New-Item -ItemType Directory -Force $OutDir | Out-Null
& $iscc /Q "/DAppVersion=$Version" "/DArch=$Arch" "/DBuildDir=$((Resolve-Path $BuildDir).Path)" `
  "/O$((Resolve-Path $OutDir).Path)" (Join-Path $PSScriptRoot 'maps.iss')
if ($LASTEXITCODE -ne 0) { throw "ISCC failed with exit code $LASTEXITCODE" }
Get-ChildItem $OutDir -Filter '*.exe' | ForEach-Object { '{0} ({1:N1} MB)' -f $_.Name, ($_.Length / 1MB) }
