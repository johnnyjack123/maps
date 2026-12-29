<#
.SYNOPSIS
Creates the Android signing key of the app and stores it as GitHub Actions secrets.

.DESCRIPTION
Android installs an update only over an app that is signed with the same key. The release action
(.github/workflows/release.yml) signs with the key in the secrets ANDROID_KEYSTORE_BASE64 and
ANDROID_KEYSTORE_PASSWORD; without them it uses a stand-in that can change.

Run it once, best before the app is on a phone. The key file and its password stay in -OutDir,
outside the repository. Back both up, for example in a password manager: GitHub never shows a secret
again. The password is not printed.

Needs gh (signed in) and openssl (part of Git for Windows).

.EXAMPLE
powershell -ExecutionPolicy Bypass -File tool\android-signing-key.ps1
#>
param(
  [string] $Repo = 'johnnyjack123/maps',
  [string] $OutDir = (Join-Path $env:USERPROFILE 'maps-signing')
)
$ErrorActionPreference = 'Stop'

$openssl = @(
  (Get-Command openssl -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source),
  "$env:ProgramFiles\Git\mingw64\bin\openssl.exe",
  "$env:ProgramFiles\Git\clangarm64\bin\openssl.exe",
  "$env:ProgramFiles\Git\usr\bin\openssl.exe"
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $openssl) { throw 'openssl not found. Git for Windows contains it.' }

$existing = @(gh secret list -R $Repo --json name --jq '.[].name')
if ($LASTEXITCODE -ne 0) { throw "Cannot read the secrets of $Repo. Sign in with: gh auth login" }
if ($existing -contains 'ANDROID_KEYSTORE_BASE64') {
  throw "$Repo already has a signing key. With a new one, every phone would have to reinstall the app."
}
if (Test-Path $OutDir) { throw "$OutDir already exists and may hold a key. Move it away first." }
New-Item -ItemType Directory $OutDir | Out-Null

# 24 random bytes as base64url: 32 characters that need no quoting anywhere.
$bytes = New-Object byte[] 24
[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
$password = [Convert]::ToBase64String($bytes).Replace('+', '-').Replace('/', '_')

$keystore = Join-Path $OutDir 'maps-release.p12'
$work = Join-Path $OutDir 'work'
New-Item -ItemType Directory $work | Out-Null
# openssl reads the password from the environment, so it never shows up on a command line.
$env:MAPS_KEY_PASSWORD = $password
try {
  & $openssl req -x509 -newkey rsa:4096 -sha256 -days 10000 -subj '/CN=maps' -quiet `
    -keyout "$work\key.pem" -passout env:MAPS_KEY_PASSWORD -out "$work\cert.pem"
  if ($LASTEXITCODE -ne 0) { throw 'openssl could not create the key.' }
  # Java reads the name in the file as the alias of the key.
  & $openssl pkcs12 -export -name maps -inkey "$work\key.pem" -passin env:MAPS_KEY_PASSWORD `
    -in "$work\cert.pem" -passout env:MAPS_KEY_PASSWORD -out $keystore
  if ($LASTEXITCODE -ne 0) { throw 'openssl could not write the key file.' }
} finally {
  Remove-Item -Recurse -Force $work
  Remove-Item Env:\MAPS_KEY_PASSWORD
}
Set-Content (Join-Path $OutDir 'password.txt') $password -NoNewline -Encoding ascii

# Through standard input, for the same reason. The key goes last: the action uses the secrets as
# soon as it is there.
$password | gh secret set ANDROID_KEYSTORE_PASSWORD -R $Repo
if ($LASTEXITCODE -ne 0) { throw 'Could not store the password.' }
[Convert]::ToBase64String([IO.File]::ReadAllBytes($keystore)) | gh secret set ANDROID_KEYSTORE_BASE64 -R $Repo
if ($LASTEXITCODE -ne 0) { throw 'Could not store the key.' }

Write-Host 'Done. The next release is signed with the new key.' -ForegroundColor Green
Write-Host "Back up both files in $OutDir, for example in your password manager."
Write-Host 'If the app is already on a phone, uninstall it there once.'
