# ============================================================
#  Stick it to the Man - DualShock 4 controls (Windows)
#  Installs the chosen mainData layout and removes launcher overrides.
#  Usage:
#    powershell -ExecutionPolicy Bypass -File install-controls.ps1 -Layout xinput  -GameDir "D:\Games\StickItToTheMan"
#    powershell -ExecutionPolicy Bypass -File install-controls.ps1 -Layout dinput -GameDir "D:\Games\StickItToTheMan"
#  (without -GameDir the script tries to find it; without -Layout it uses xinput)
# ============================================================
param(
    [string]$GameDir = "",
    [ValidateSet("xinput","dinput")]
    [string]$Layout = "xinput"
)

$ErrorActionPreference = "Stop"
$RegPath = "HKCU:\Software\Zoink Games\Stick It To The Man!"
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$SrcMainData = Join-Path $Here ("mainData-" + $Layout)

function Fail($msg) { Write-Host ""; Write-Host "ERROR: $msg" -ForegroundColor Red; exit 1 }

if (-not (Test-Path $SrcMainData)) { Fail "mainData-$Layout not found in the package folder." }

if (-not $GameDir) {
    $cands = @()
    if ($env:ProgramFiles) { $cands += (Join-Path $env:ProgramFiles "Epic Games\StickItToTheMan") }
    if (${env:ProgramFiles(x86)}) { $cands += (Join-Path ${env:ProgramFiles(x86)} "Epic Games\StickItToTheMan") }
    if ($env:ProgramFiles) { $cands += (Join-Path $env:ProgramFiles "Steam\steamapps\common\Stick it to the Man") }
    if (${env:ProgramFiles(x86)}) { $cands += (Join-Path ${env:ProgramFiles(x86)} "Steam\steamapps\common\Stick it to the Man") }
    foreach ($c in $cands) {
        if (Test-Path (Join-Path $c "StickIt.exe")) { $GameDir = $c; break }
    }
}

if (-not $GameDir -or -not (Test-Path (Join-Path $GameDir "StickIt.exe"))) {
    Fail "Game folder not found. Run again with: -GameDir `"C:\path\StickItToTheMan`""
}

$DataDir = Join-Path $GameDir "StickIt_Data"
$DstMainData = Join-Path $DataDir "mainData"
if (-not (Test-Path $DstMainData)) { Fail "mainData not found in $DataDir" }

# 1) backup
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$bak = Join-Path $DataDir ("mainData.bak-" + $stamp)
Copy-Item -LiteralPath $DstMainData -Destination $bak -Force
Write-Host "Backup created: $bak"

# 2) install chosen mainData
try { Set-ItemProperty -LiteralPath $DstMainData -Name IsReadOnly -Value $false } catch {}
Copy-Item -LiteralPath $SrcMainData -Destination $DstMainData -Force
Write-Host "mainData ($Layout) installed at: $DstMainData"

# 3) remove "__Input" launcher overrides
$removed = 0
if (Test-Path $RegPath) {
    $props = (Get-ItemProperty -Path $RegPath).PSObject.Properties |
             Where-Object { $_.Name -like "__Input*" }
    foreach ($p in $props) {
        Remove-ItemProperty -Path $RegPath -Name $p.Name -ErrorAction SilentlyContinue
        $removed++
    }
}
Write-Host "Launcher '__Input' overrides removed: $removed"
Write-Host ""
Write-Host "Done! Launch the game and test:" -ForegroundColor Green
Write-Host "  X=jump  R1/R2=grab  L1/L2=mind read  Square/Circle=stickers"
Write-Host "  Triangle=map  Options=pause  right stick=aim"
if ($Layout -eq "xinput") {
    Write-Host "  (XInput layout: use DS4Windows/Steam Input enabled)"
} else {
    Write-Host "  (DirectInput layout: DS4 plugged directly, no DS4Windows/Steam Input)"
}
