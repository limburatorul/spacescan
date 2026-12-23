<#
    Builds SpaceScan and wraps it in an installer.

    Output: dist\SpaceScan-<version>-setup.exe

    The version lives in App.cs (AssemblyFileVersion) alone, so a release is bumped in one place.
#>
[CmdletBinding()]
param(
    [switch]$SkipInstaller
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
# Signs with the studio's certificate; a checkout without the tools folder beside it builds unsigned.
$sign = "$(Split-Path $root)\tools\sign.ps1"; if (Test-Path $sign) { . $sign } else { $innoSign = @(); function Set-Signature { } }

cmd /c "`"$root\build.cmd`""
if ($LASTEXITCODE -ne 0) { throw "compile failed" }
Set-Signature "$root\SpaceScan.exe"

$version = [Diagnostics.FileVersionInfo]::GetVersionInfo("$root\SpaceScan.exe").FileVersion
if (-not $version) { throw "no version on SpaceScan.exe" }
Write-Host "SpaceScan $version" -ForegroundColor Cyan
Write-Host ("  compiled: {0:N0} KB" -f ((Get-Item "$root\SpaceScan.exe").Length / 1KB)) -ForegroundColor DarkGray

if ($SkipInstaller) { return }

$iscc = "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
if (-not (Test-Path $iscc)) { throw "Inno Setup 6 not found at $iscc" }
& $iscc /Q @innoSign "/DAppVersion=$version" "$root\installer\SpaceScan.iss"
if ($LASTEXITCODE -ne 0) { throw "installer failed" }
$setup = "$root\dist\SpaceScan-$version-setup.exe"
Write-Host ("  installer: {0} ({1:N1} MB)" -f $setup, ((Get-Item $setup).Length / 1MB)) -ForegroundColor DarkGray
