# ============================================================
#  Stick it to the Man - remove only the launcher overrides
#  (use this if you do NOT want to replace mainData, e.g. when
#   using DS4Windows/Steam Input, which emulate an Xbox controller)
# ============================================================
$ErrorActionPreference = "Stop"
$RegPath = "HKCU:\Software\Zoink Games\Stick It To The Man!"

if (-not (Test-Path $RegPath)) {
    Write-Host "Game registry key not found (has the game ever been started?)."
    exit 0
}

$props = (Get-ItemProperty -Path $RegPath).PSObject.Properties |
         Where-Object { $_.Name -like "__Input*" }

if (-not $props) {
    Write-Host "No overrides found. All good."
    exit 0
}

foreach ($p in $props) {
    Remove-ItemProperty -Path $RegPath -Name $p.Name -ErrorAction SilentlyContinue
}
Write-Host "Removed overrides: $($props.Count)"
