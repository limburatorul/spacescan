# Packs SpaceScan.exe (build.cmd first) into store\SpaceScan-<version>.msix for the Microsoft Store.
# The Store signs the package itself. MSIX_IDENTITY / MSIX_PUBLISHER / MSIX_NAME override the defaults
# (Partner Center's Product identity page for the reserved name). -Register installs the staged folder
# unsigned instead (Developer Mode), to test it as the Store copy.
param([switch]$Register)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$version = (Get-Item "$root\SpaceScan.exe").VersionInfo.FileVersion
$fill = @{
  IDENTITY          = if ($env:MSIX_IDENTITY) { $env:MSIX_IDENTITY } else { 'ProtagonistLabs.SpaceScan' }
  PUBLISHER         = if ($env:MSIX_PUBLISHER) { $env:MSIX_PUBLISHER } else { 'CN=C4032B21-C98C-427C-8800-A733AAC42CA2' }
  PUBLISHER_DISPLAY = 'Protagonist Labs'
  DISPLAY_NAME      = if ($env:MSIX_NAME) { $env:MSIX_NAME } else { 'SpaceScan' }
  VERSION           = "$version.0"   # the Store wants the fourth part 0
}
$manifest = [regex]::Replace((Get-Content "$root\appx\AppxManifest.xml" -Raw), '\$\{(\w+)\}',
  { param($m) [Security.SecurityElement]::Escape($fill[$m.Groups[1].Value]) })

$stage = "$root\store\stage"
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force "$stage\assets" | Out-Null
Copy-Item "$root\SpaceScan.exe" $stage
Copy-Item "$root\appx\*.png" "$stage\assets"
[IO.File]::WriteAllText("$stage\AppxManifest.xml", $manifest)

if ($Register) { Add-AppxPackage -Register "$stage\AppxManifest.xml"; "registered $($fill.IDENTITY) $($fill.VERSION)"; return }

$kit = Get-ChildItem 'C:\Program Files (x86)\Windows Kits\10\bin' -Directory -Filter '10.*' | Sort-Object Name | Select-Object -Last 1
$out = "$root\store\SpaceScan-$version.msix"
& "$($kit.FullName)\x64\makeappx.exe" pack /o /d $stage /p $out | Select-Object -Last 2
if ($LASTEXITCODE) { exit $LASTEXITCODE }
"$out`n$($fill.IDENTITY) $($fill.VERSION) $($fill.PUBLISHER)"
