# Starts the app on Windows. The Windows version of run.sh + setup.sh: double-click Start.bat, or
# in PowerShell:
#
#   .\run.ps1               server only; open http://localhost:8200 in your browser. Ctrl-C to stop.
#   .\run.ps1 --open        the same, and opens it in your normal browser.
#   .\run.ps1 --app         opens the app in its own window (Microsoft Edge's app mode).
#                           Closing the window stops the server. (This is what Start.bat does.)
#   .\run.ps1 --port 9000   use another port.
#
# The first time, it sets up Python in .venv (installing Python from python.org first, with your
# OK, if this computer doesn't have 3.10 or newer). API keys: every <name>_key.txt file in this
# folder becomes the environment variable <NAME>_API_KEY. The app's name and port come from
# config.sh, the same file the Mac/Linux scripts use.
#
# Written for Windows PowerShell 5.1 (built into Windows 10 and 11).

$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$Root = (Get-Location).Path

# ---------------------------------------------------------------- settings (from config.sh)
function Read-Config {
    # Each line like:  export APP_NAME="${APP_NAME:-My App}"   -> default "My App",
    # unless the environment already has a value.
    $config = @{}
    foreach ($line in Get-Content -LiteralPath (Join-Path $Root 'config.sh')) {
        if ($line -match '^\s*export\s+(\w+)="\$\{\w+:-(.*)\}"\s*$') {
            $name = $Matches[1]; $default = $Matches[2]
            $current = [Environment]::GetEnvironmentVariable($name)
            if ([string]::IsNullOrEmpty($current)) { $config[$name] = $default } else { $config[$name] = $current }
        }
    }
    return $config
}
$Config = Read-Config
$AppName = $Config['APP_NAME']; if (-not $AppName) { $AppName = 'My App' }
$Port = $Config['APP_PORT']; if (-not $Port) { $Port = '8200' }
$OpenClaude = $Config['OPEN_CLAUDE_ON_FIRST_START']; if (-not $OpenClaude) { $OpenClaude = '1' }

# ---------------------------------------------------------------- options
$Mode = 'server'
$PassThrough = @()
for ($i = 0; $i -lt $args.Count; $i++) {
    $a = [string]$args[$i]
    if ($a -eq '--app' -or $a -eq '--app=edge' -or $a -eq '--app=chrome') { $Mode = 'app'; continue }
    if ($a -eq '--open') { $Mode = 'open'; continue }
    if ($a -like '--port=*') { $Port = $a.Substring(7); continue }
    if ($a -eq '--port' -and ($i + 1) -lt $args.Count) { $i++; $Port = [string]$args[$i]; continue }
    $PassThrough += $a
}
$env:APP_NAME = $AppName
$env:APP_PORT = $Port
$Url = "http://localhost:$Port"

# ---------------------------------------------------------------- API keys
$loaded = @()
foreach ($f in Get-ChildItem -LiteralPath $Root -Filter '*_key.txt' -File -ErrorAction SilentlyContinue) {
    $name = ($f.Name -replace '_key\.txt$', '').ToUpper().Replace('-', '_') + '_API_KEY'
    $value = (Get-Content -LiteralPath $f.FullName -Raw).Trim()
    [Environment]::SetEnvironmentVariable($name, $value, 'Process')
    $loaded += $name
}
if ($loaded.Count -gt 0) { Write-Host "${AppName}: loaded $($loaded -join ' ')" }

# ---------------------------------------------------------------- Python (3.10 or newer)
function Test-PythonOk([string[]]$cmd) {
    # True if this Python command runs and is 3.10+. (Windows' "python" shortcut that sends you to
    # the Microsoft Store just fails here, quietly.)
    try {
        $exe = $cmd[0]; $rest = @(); if ($cmd.Count -gt 1) { $rest = $cmd[1..($cmd.Count - 1)] }
        & $exe @rest -c 'import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)' 2>$null | Out-Null
        return ($LASTEXITCODE -eq 0)
    } catch { return $false }
}

function Find-Python {
    $candidates = @(@('py', '-3'), @('python'), @('python3'))
    # Where the python.org installer puts it for one user, in case PATH isn't updated yet.
    $userDir = Join-Path $env:LOCALAPPDATA 'Programs\Python'
    if (Test-Path -LiteralPath $userDir) {
        Get-ChildItem -LiteralPath $userDir -Directory | Sort-Object Name -Descending | ForEach-Object {
            $exe = Join-Path $_.FullName 'python.exe'
            if (Test-Path -LiteralPath $exe) { $candidates += , @($exe) }
        }
    }
    foreach ($c in $candidates) {
        if ((Test-PythonOk $c)) { return , $c }
    }
    return $null
}

$Venv = Join-Path $Root '.venv'
$VenvPy = Join-Path $Venv 'Scripts\python.exe'
$Marker = Join-Path $Venv '.made-in'   # which folder this .venv was made in
$Requirements = Join-Path $Root 'requirements.txt'

# A .venv made in another folder (it came along in a copy), with an old Python, or by the Mac
# scripts, is rebuilt.
if (Test-Path -LiteralPath $Venv) {
    $madeIn = ''
    if (Test-Path -LiteralPath $Marker) { $madeIn = (Get-Content -LiteralPath $Marker -Raw).Trim() }
    if ($madeIn -ne $Root -or -not (Test-Path -LiteralPath $VenvPy) -or -not (Test-PythonOk @($VenvPy))) {
        Write-Host "${AppName}: rebuilding .venv for this folder"
        Remove-Item -LiteralPath $Venv -Recurse -Force
    }
}

function New-Venv($py) {
    Write-Host "${AppName}: setting up Python in .venv (first time only, under a minute)"
    $exe = $py[0]; $rest = @(); if ($py.Count -gt 1) { $rest = $py[1..($py.Count - 1)] }
    & $exe @rest -m venv $Venv
    if ($LASTEXITCODE -ne 0) { throw "couldn't create .venv" }
    $env:PIP_DISABLE_PIP_VERSION_CHECK = '1'
    & $VenvPy -m pip install -q -r $Requirements
    if ($LASTEXITCODE -ne 0) { Remove-Item -LiteralPath $Venv -Recurse -Force; throw "couldn't install the packages in requirements.txt" }
    Set-Content -LiteralPath $Marker -Value $Root
}

if (-not (Test-Path -LiteralPath $VenvPy)) {
    $py = Find-Python
    if (-not $py) {
        Write-Host ""
        Write-Host "  $AppName needs Python 3.10 or newer, and this computer doesn't have it yet."
        & (Join-Path $Root 'app\install-python.ps1')
        if ($LASTEXITCODE -eq 0) { $py = Find-Python }
        if (-not $py) {
            Write-Host ""
            Write-Host "  Python isn't installed, so $AppName can't start. You can get it from"
            Write-Host "  https://www.python.org/downloads/ (tick 'Add python.exe to PATH'), then start $AppName again."
            exit 1
        }
    }
    try { New-Venv $py } catch { Write-Host "${AppName}: $($_.Exception.Message) (see the messages above)"; exit 1 }
} elseif ((Get-Item -LiteralPath $Requirements).LastWriteTime -gt (Get-Item -LiteralPath $Marker).LastWriteTime) {
    Write-Host "${AppName}: requirements.txt changed; updating .venv"
    $env:PIP_DISABLE_PIP_VERSION_CHECK = '1'
    & $VenvPy -m pip install -q -r $Requirements
    if ($LASTEXITCODE -eq 0) { Set-Content -LiteralPath $Marker -Value $Root } else { Write-Host "${AppName}: couldn't update .venv" }
}

# ---------------------------------------------------------------- helpers
function Test-Up {
    try { Invoke-WebRequest -Uri "$Url/api/status" -UseBasicParsing -TimeoutSec 1 | Out-Null; return $true } catch { return $false }
}

function Get-OpenPages {
    try { return [int]((Invoke-WebRequest -Uri "$Url/api/app/pages" -UseBasicParsing -TimeoutSec 1).Content | ConvertFrom-Json).open }
    catch { return -1 }
}

# The first time this app's folder starts (and the Claude desktop app is installed), open a new
# Claude Code session on it, with a first message typed in for the person to send. A copy of the
# folder counts as a new app. Never for the template folder itself. Turn off in config.sh.
function Open-ClaudeOnce {
    if ($OpenClaude -ne '1') { return }
    if (((Split-Path -Leaf $Root) -like '*app-template') -or ((Split-Path -Leaf $Root) -like '*app-template-*')) {
        Write-Host "Tip: this is the template itself. Copy the folder and give the copy your app's name;"
        Write-Host "starting the copy opens Claude on it, ready for you to describe your app."
        return
    }
    $markerFile = Join-Path $Root '.claude-opened'
    if ((Test-Path -LiteralPath $markerFile) -and ((Get-Content -LiteralPath $markerFile -Raw).Trim() -eq $Root)) { return }
    Set-Content -LiteralPath $markerFile -Value $Root
    if (Test-Path -LiteralPath 'Registry::HKEY_CLASSES_ROOT\claude') {
        $q = "I just made this app, `"$AppName`", from the app template, and I'm not a programmer. Please read README.md and CLAUDE.md, then ask me what I'd like this app to do."
        $link = 'claude://code/new?folder=' + [uri]::EscapeDataString($Root) + '&q=' + [uri]::EscapeDataString($q)
        try {
            Start-Process $link
            Write-Host "Opened a new Claude session on this folder: confirm the folder, then press Enter to send the first message."
        } catch { }
    } else {
        Write-Host "Next: open this folder in the Claude desktop app (Code tab) and describe the app you want."
        Write-Host "Get Claude at https://claude.ai/download"
    }
}

function Find-Edge {
    foreach ($p in @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
                     "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
                     "$env:LOCALAPPDATA\Microsoft\Edge\Application\msedge.exe")) {
        if ($p -and (Test-Path -LiteralPath $p)) { return $p }
    }
    return $null
}

# ---------------------------------------------------------------- start the server
$server = $null
function Stop-Server {
    if ($server -and -not $server.HasExited) {
        Write-Host "Stopping $AppName."
        Stop-Process -Id $server.Id -ErrorAction SilentlyContinue
    }
}

if (Test-Up) {
    Write-Host "$AppName is already running on $Url."
    if ($Mode -eq 'server') { exit 0 }
} else {
    $serverArgs = @('server.py', '--port', $Port) + $PassThrough
    $quoted = ($serverArgs | ForEach-Object { '"' + ($_ -replace '"', '\"') + '"' }) -join ' '
    $server = Start-Process -FilePath $VenvPy -ArgumentList $quoted -NoNewWindow -PassThru
    $ready = $false
    for ($i = 0; $i -lt 60; $i++) {
        if (Test-Up) { $ready = $true; break }
        if ($server.HasExited) { Write-Host "The server didn't start (see the messages above)."; exit 1 }
        Start-Sleep -Milliseconds 500
    }
    if (-not $ready) { Write-Host "The server didn't answer on $Url."; Stop-Server; exit 1 }
}
Open-ClaudeOnce

try {
    if ($Mode -eq 'server') {
        Write-Host "$AppName is running at $Url. Press Ctrl-C to stop."
        $server.WaitForExit()
        exit 0
    }

    $edge = Find-Edge
    if ($Mode -eq 'open' -or -not $edge) {
        if ($Mode -eq 'app') { Write-Host "Microsoft Edge wasn't found, so no app window: opening $Url in your browser." }
        Start-Process $Url
        Write-Host "$AppName is running at $Url. Press Ctrl-C here (or close this window) to stop."
        if ($server) { $server.WaitForExit() }
        exit 0
    }

    # Its own Edge profile, so your normal browser's windows and tabs aren't touched.
    $profileDir = Join-Path $env:LOCALAPPDATA (($AppName.ToLower() -replace '[^a-z0-9]+', '-') + '-app')
    $edgeArgs = "--app=$Url --user-data-dir=`"$profileDir`" --no-first-run --no-default-browser-check --start-maximized"
    Start-Process -FilePath $edge -ArgumentList $edgeArgs | Out-Null
    Write-Host "$AppName is open in its own window. Close the window (or press Ctrl-C here) to stop."

    # Every open page keeps a connection to the server (/api/app/live). Once a page has been seen,
    # no open page for ~3 s (a reload reconnects well within that) means the window was closed.
    $seen = $false; $gone = 0
    while ($true) {
        Start-Sleep -Seconds 1
        if ($server -and $server.HasExited) { break }
        $n = Get-OpenPages
        if ($n -lt 0) { continue }
        if ($n -gt 0) { $seen = $true; $gone = 0 }
        elseif ($seen) { $gone++; if ($gone -ge 3) { break } }
    }
    # Close this app's Edge profile (only that one; your other Edge windows stay).
    Get-CimInstance Win32_Process -Filter "Name = 'msedge.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -and $_.CommandLine.Contains($profileDir) } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -ErrorAction SilentlyContinue }
} finally {
    Stop-Server
}
