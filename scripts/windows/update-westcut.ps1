<#
.SYNOPSIS
    Installs or updates Westcut from the latest GitHub release.

.DESCRIPTION
    Downloads the newest westcut-x64_*.zip from github.com/CalvinWest/Westcut,
    swaps it into the install folder (default: C:\Program Files\qimgv, which is
    where qimgv's file associations point) and keeps your settings (conf\*.ini).
    The previous version is kept as "<install folder>-previous" for rollback.

.PARAMETER InstallDir
    Where Westcut lives. Default: C:\Program Files\qimgv

.PARAMETER Force
    Reinstall even if the newest version is already installed.

.PARAMETER Rollback
    Swap the previous version back in.
#>
param(
    [string]$InstallDir = "C:\Program Files\qimgv",
    [switch]$Force,
    [switch]$Rollback
)

$ErrorActionPreference = "Stop"
$Repo = "CalvinWest/Westcut"
$VersionFile = "westcut-version.txt"
$PreviousDir = "$InstallDir-previous"

function Pause-AndExit([int]$code) {
    Write-Host ""
    Read-Host "Press Enter to close"
    exit $code
}

# --- run elevated, from a temp copy (so the install folder isn't in use) ----
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$tempCopy = Join-Path $env:TEMP "update-westcut.ps1"
if (-not $isAdmin -or $PSCommandPath -ne $tempCopy) {
    if ($PSCommandPath -ne $tempCopy) { Copy-Item $PSCommandPath $tempCopy -Force }
    $argList = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$tempCopy`"",
                 "-InstallDir", "`"$InstallDir`"")
    if ($Force)    { $argList += "-Force" }
    if ($Rollback) { $argList += "-Rollback" }
    if ($isAdmin) {
        & powershell.exe @argList
    } else {
        Start-Process powershell.exe -Verb RunAs -ArgumentList $argList
    }
    exit
}
Set-Location $env:TEMP

Write-Host "Westcut updater" -ForegroundColor Cyan
Write-Host "Install folder: $InstallDir"
Write-Host ""

# --- make sure Westcut/qimgv isn't running from the install folder ----------
function Stop-Westcut {
    $running = Get-Process -Name qimgv, mpv, ffmpeg -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -and $_.Path.StartsWith($InstallDir, [StringComparison]::OrdinalIgnoreCase) }
    if ($running) {
        Write-Host "Westcut is running. It needs to be closed to update." -ForegroundColor Yellow
        $answer = Read-Host "Close it now? (y/n)"
        if ($answer -notmatch '^[yY]') { Pause-AndExit 1 }
        $running | Stop-Process -Force
        Start-Sleep -Seconds 1
    }
}

# --- rollback ---------------------------------------------------------------
if ($Rollback) {
    if (-not (Test-Path $PreviousDir)) {
        Write-Host "No previous version found at $PreviousDir" -ForegroundColor Red
        Pause-AndExit 1
    }
    Stop-Westcut
    $swap = "$InstallDir-swap"
    if (Test-Path $InstallDir) { Rename-Item $InstallDir (Split-Path $swap -Leaf) }
    Rename-Item $PreviousDir (Split-Path $InstallDir -Leaf)
    if (Test-Path $swap) { Rename-Item $swap (Split-Path $PreviousDir -Leaf) }
    Write-Host "Rolled back. (The version you rolled back from is now in $PreviousDir.)" -ForegroundColor Green
    Pause-AndExit 0
}

# --- find the newest release ------------------------------------------------
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Write-Host "Checking GitHub for the newest build..."
$releases = Invoke-RestMethod "https://api.github.com/repos/$Repo/releases?per_page=30" `
                -Headers @{ "User-Agent" = "westcut-updater" }
$candidates = foreach ($r in $releases) {
    if ($r.draft) { continue }
    $asset = $r.assets | Where-Object { $_.name -like "westcut-x64_*.zip" } | Select-Object -First 1
    if ($asset) {
        [pscustomobject]@{ Tag = $r.tag_name; Published = [datetime]$r.published_at; Asset = $asset }
    }
}
$latest = $candidates | Sort-Object Published -Descending | Select-Object -First 1
if (-not $latest) {
    Write-Host "No downloadable Westcut build (.zip) found in the releases." -ForegroundColor Red
    Pause-AndExit 1
}
Write-Host "Newest build: $($latest.Tag)  ($($latest.Published.ToLocalTime()))"

$installed = $null
if (Test-Path (Join-Path $InstallDir $VersionFile)) {
    $installed = (Get-Content (Join-Path $InstallDir $VersionFile) -Raw).Trim()
    Write-Host "Installed:    $installed"
} elseif (Test-Path (Join-Path $InstallDir "qimgv.exe")) {
    Write-Host "Installed:    unknown version (qimgv or an older Westcut)"
} else {
    Write-Host "Installed:    nothing yet (fresh install)"
}
if ($installed -eq $latest.Tag -and -not $Force) {
    Write-Host ""
    Write-Host "Already up to date." -ForegroundColor Green
    Pause-AndExit 0
}

# --- download and extract ---------------------------------------------------
$work = Join-Path $env:TEMP "westcut-update"
if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory $work | Out-Null
$zip = Join-Path $work $latest.Asset.name
$sizeMB = [math]::Round($latest.Asset.size / 1MB)
Write-Host ""
Write-Host "Downloading $($latest.Asset.name) ($sizeMB MB)..."
$ProgressPreference = "SilentlyContinue"   # the progress bar makes downloads very slow in PS 5.1
Invoke-WebRequest $latest.Asset.browser_download_url -OutFile $zip -UseBasicParsing
$ProgressPreference = "Continue"

Write-Host "Extracting..."
Add-Type -AssemblyName System.IO.Compression.FileSystem
$extractDir = Join-Path $work "extracted"
[IO.Compression.ZipFile]::ExtractToDirectory($zip, $extractDir)
$newDir = Get-ChildItem $extractDir -Recurse -Filter qimgv.exe | Select-Object -First 1 | ForEach-Object { $_.DirectoryName }
if (-not $newDir -or -not (Test-Path (Join-Path $newDir "ffmpeg.exe"))) {
    Write-Host "The download doesn't look like a Westcut build. Nothing was changed." -ForegroundColor Red
    Pause-AndExit 1
}

# --- swap -------------------------------------------------------------------
Stop-Westcut
if (Test-Path $InstallDir) {
    if (Test-Path $PreviousDir) { Remove-Item $PreviousDir -Recurse -Force }
    Rename-Item $InstallDir (Split-Path $PreviousDir -Leaf)
}
try {
    Move-Item $newDir $InstallDir
} catch {
    Copy-Item $newDir $InstallDir -Recurse   # e.g. TEMP on another drive
}
if (Test-Path (Join-Path $PreviousDir "conf")) {
    New-Item -ItemType Directory (Join-Path $InstallDir "conf") -Force | Out-Null
    Copy-Item (Join-Path $PreviousDir "conf\*.ini") (Join-Path $InstallDir "conf") -Force -ErrorAction SilentlyContinue
    Write-Host "Kept your settings."
}
Set-Content (Join-Path $InstallDir $VersionFile) $latest.Tag
Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "Westcut updated to $($latest.Tag)." -ForegroundColor Green
if (Test-Path $PreviousDir) {
    Write-Host "Previous version kept in $PreviousDir (run with -Rollback to go back)."
}
if (-not $installed -and -not (Test-Path (Join-Path $PreviousDir "qimgv.exe"))) {
    Write-Host ""
    Write-Host "Fresh install: to open files with Westcut, right-click a photo or video >" -ForegroundColor Yellow
    Write-Host "Open with > Choose another app > Choose an app on your PC > $InstallDir\qimgv.exe > Always." -ForegroundColor Yellow
}
Pause-AndExit 0
