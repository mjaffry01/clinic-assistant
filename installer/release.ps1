# Tests, builds, signs and publishes a new version. Installed apps then offer it to the doctor.
#   .\installer\release.ps1 -Version 1.3.0 -Notes "What changed, in plain words"
# Add -Draft to build and sign without publishing.
param([Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version, [Parameter(Mandatory)][string]$Notes, [switch]$Draft)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot; $root = Split-Path $here; $app = "$root\clinic_app"; $repo = 'mjaffry01/clinic-assistant-releases'
$env:PATH = "$env:USERPROFILE\develop\flutter\bin;$env:PATH"
function Invoke-Step([string]$Name, [scriptblock]$Do) {
  Write-Host "== $Name"
  $ErrorActionPreference = 'Continue'; & $Do; $ok = $LASTEXITCODE -eq 0; $ErrorActionPreference = 'Stop'
  if (-not $ok) { throw "Stopped at: $Name. Nothing was published." }
}
function Set-Text([string]$Path, [string]$Find, [string]$New) {
  $s = [IO.File]::ReadAllText($Path)
  if (-not [regex]::IsMatch($s, $Find)) { throw "Version not found in $Path" }
  [IO.File]::WriteAllText($Path, [regex]::Replace($s, $Find, $New))
}
$old = [regex]::Match([IO.File]::ReadAllText("$app\lib\version.dart"), "appVersion = '([\d.]+)'").Groups[1].Value
if ([version]$Version -lt [version]$old) { throw "Version $Version must not be older than $old." }
if (git -C $root tag --list "v$Version") { throw "Version $Version is already published. Use a higher one." }
if (-not $Draft -and (git -C $root status --porcelain)) { throw 'Commit your changes first, so that the published version can be found again.' }
Set-Text "$app\lib\version.dart" "appVersion = '[\d.]+'" "appVersion = '$Version'"
Set-Text "$app\pubspec.yaml" '(?m)^version: [\d.]+\+(\d+)' "version: $Version+1"
Push-Location $app
try {
  Invoke-Step 'Tests' { flutter test --no-pub --reporter failures-only }
  Invoke-Step 'App' { flutter build windows --release --no-pub }
  Push-Location "$root\clinic_server"
  try { Invoke-Step 'Server' { dart compile exe bin/clinic_server.dart -o "$here\clinic_server_release.exe" } } finally { Pop-Location }
  Invoke-Step 'Installer' { powershell -NoProfile -ExecutionPolicy Bypass -File "$here\build_installer.ps1" -Version $Version -Server "$here\clinic_server_release.exe" }
  $setup = "$here\output\ClinicAssistantSetup-$Version.exe"; $info = "$here\output\update.json"; $text = "$here\output\notes.txt"
  [IO.File]::WriteAllText($text, $Notes)
  Invoke-Step 'Signature' { dart run tool/sign_update.dart sign $setup $Version $text $info }
  if ($Draft) { Write-Host "Ready, not published: $setup"; exit 0 }
  Invoke-Step 'Save the version' { git -C $root commit -q --allow-empty -am "Release $Version"; git -C $root tag "v$Version"; git -C $root push -q origin HEAD "v$Version" }
  Invoke-Step 'Publish' { gh release create "v$Version" $setup $info --repo $repo --title "Clinic Assistant $Version" --notes-file $text --latest }
  Write-Host "Published $Version. Installed apps will offer it."
} finally { Pop-Location; Remove-Item "$here\clinic_server_release.exe" -ErrorAction SilentlyContinue }
