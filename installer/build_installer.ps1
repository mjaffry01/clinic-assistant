# Gathers the app, the server and the Microsoft C++ files, then makes the installer.
# First: flutter build windows --release, and dart compile exe for the server (see the READMEs).
# -App and -Server: the built files, if they are not in the usual folders. release.ps1 calls this with -Version.
param([string]$App, [string]$Server, [string]$Version)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot; $root = Split-Path $here; $files = Join-Path $here 'files'
if (Test-Path $files) { Remove-Item $files -Recurse -Force }
New-Item -ItemType Directory "$files\server" -Force | Out-Null
if (-not $App) { $App = "$root\clinic_app\build\windows\x64\runner\Release" }
Copy-Item "$App\*" $files -Recurse
Copy-Item "$root\medicine-list\ClinicAssistantMedicineList.txt" $files -ErrorAction Stop
if (-not $Server) { $Server = "$root\clinic_server\clinic_server.exe" }
Copy-Item $Server "$files\server\clinic_server.exe"
$crt = Get-ChildItem "$env:ProgramFiles\Microsoft Visual Studio\*\*\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT" -Directory | Sort-Object FullName | Select-Object -Last 1
foreach ($f in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') { Copy-Item (Join-Path $crt.FullName $f) $files }
# Nothing personal may travel with the installer.
$bad = Get-ChildItem $files -Recurse -File | Where-Object { $_.Name -match 'claude_key|access_code|shared_preferences|\.env$' }
if ($bad) { throw "Private file found: $($bad.Name)" }
'Files: {0}, {1:N1} MB' -f (Get-ChildItem $files -Recurse -File).Count, ((Get-ChildItem $files -Recurse -File | Measure-Object Length -Sum).Sum / 1MB)
$iscc = "$env:USERPROFILE\develop\inno-setup\ISCC.exe", "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe", "$env:ProgramFiles\Inno Setup 7\ISCC.exe", "$env:LOCALAPPDATA\Programs\Inno Setup 7\ISCC.exe" | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { throw 'Inno Setup is not installed.' }
$more = @(); if ($Version) { $more += "/DAppVersion=$Version" }
& $iscc /Qp @more "$here\clinic_assistant.iss"
if ($LASTEXITCODE) { throw 'The installer could not be made.' }
