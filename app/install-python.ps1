# Installs Python from python.org on Windows, with the person's OK. run.ps1 uses this when no
# new-enough Python (3.10+) is found; you can also run it yourself in PowerShell:
#   powershell -ExecutionPolicy Bypass -File app\install-python.ps1
#
# What it does:
#   1. Finds the newest stable Windows installer on python.org (64-bit Intel/AMD, or ARM).
#   2. Downloads it and checks Windows' signature check says it's from the Python Software Foundation.
#   3. Installs it for you only (no administrator password needed), showing a progress window.
#
#   -Yes          don't ask first
#   $env:INSTALL_PYTHON_DRY_RUN = '1'   do everything except run the installer (for testing)
#
# Exit codes: 0 installed, 1 failed, 2 the person said no.
# Written for Windows PowerShell 5.1 (built into Windows 10 and 11).
param([switch]$Yes)

$ErrorActionPreference = 'Stop'
$dry = ($env:INSTALL_PYTHON_DRY_RUN -eq '1')
$appName = $env:APP_NAME; if (-not $appName) { $appName = 'This app' }

if (-not $Yes) {
    Write-Host ""
    Write-Host "  I can install Python for you from python.org, the official site. It installs for your"
    Write-Host "  Windows account only, so no administrator password is needed. It takes a minute or two."
    Write-Host ""
    $answer = Read-Host "  Install Python now? [Y/n]"
    if ($answer -match '^[nN]') {
        Write-Host "  OK, not installing. You can get it later from https://www.python.org/downloads/"
        exit 2
    }
}

# Older Windows PowerShell may not use modern secure connections by default.
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }

# 1. The newest stable installer for this computer's kind of processor.
$arch = 'amd64'
if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { $arch = 'arm64' }
Write-Host "Finding the newest Python for Windows on python.org..."
try {
    $page = (Invoke-WebRequest -Uri 'https://www.python.org/downloads/windows/' -UseBasicParsing -TimeoutSec 30).Content
} catch {
    Write-Host "Couldn't reach python.org (is the internet connected?). Get Python from https://www.python.org/downloads/"
    exit 1
}
$pattern = "https://www\.python\.org/ftp/python/(\d+\.\d+\.\d+)/python-\d+\.\d+\.\d+-$arch\.exe"
$found = [regex]::Matches($page, $pattern) | ForEach-Object {
    [pscustomobject]@{ Url = $_.Value; Version = [version]$_.Groups[1].Value }
} | Sort-Object Version -Descending | Select-Object -First 1
if (-not $found) {
    Write-Host "Couldn't find a Python installer for this computer on python.org. Get it from https://www.python.org/downloads/"
    exit 1
}
$version = $found.Version.ToString()

# 2. Download and check the signature.
$exe = Join-Path $env:TEMP "python-$version-$arch.exe"
Write-Host "Downloading Python $version (about 30 MB)..."
try {
    $ProgressPreference = 'SilentlyContinue'   # the progress bar makes downloads very slow in PowerShell 5.1
    Invoke-WebRequest -Uri $found.Url -OutFile $exe -UseBasicParsing -TimeoutSec 900
} catch {
    Write-Host "The download failed. Try again, or get Python from https://www.python.org/downloads/"
    exit 1
}
$sig = Get-AuthenticodeSignature -FilePath $exe
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Python Software Foundation') {
    Write-Host "The download isn't signed by the Python Software Foundation, so I won't run it."
    Write-Host "Get Python from https://www.python.org/downloads/ instead."
    Remove-Item -LiteralPath $exe -Force -ErrorAction SilentlyContinue
    exit 1
}
Write-Host "Checked: it's the official installer, signed by the Python Software Foundation."

if ($dry) {
    Write-Host "[dry run] Would now install Python $version for this user only."
    Remove-Item -LiteralPath $exe -Force -ErrorAction SilentlyContinue
    exit 0
}

# 3. Install for this user only, with a progress window and no questions. Adds Python to PATH and
#    installs the "py" launcher, which is how run.ps1 finds it.
Write-Host "Installing Python $version (a progress window opens; it closes by itself)..."
$installArgs = '/passive InstallAllUsers=0 PrependPath=1 Include_launcher=1 InstallLauncherAllUsers=0 Include_test=0'
$proc = Start-Process -FilePath $exe -ArgumentList $installArgs -Wait -PassThru
Remove-Item -LiteralPath $exe -Force -ErrorAction SilentlyContinue
if ($proc.ExitCode -ne 0) {
    Write-Host "The installer stopped with code $($proc.ExitCode). Get Python from https://www.python.org/downloads/ instead."
    exit 1
}
Write-Host "Python $version is installed."
exit 0
