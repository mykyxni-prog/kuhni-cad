$ErrorActionPreference = "Stop"
Set-Location -LiteralPath $PSScriptRoot

Write-Host "Installing the local voice assistant..." -ForegroundColor Green

$pythonLauncher = Get-Command py -ErrorAction SilentlyContinue
if (-not $pythonLauncher) {
    throw "Python Launcher was not found. Install Python 3.11 x64, then run this installer again."
}

try {
    & py -3.11 --version
    if ($LASTEXITCODE -ne 0) {
        throw "Python 3.11 was not found. Run: py install 3.11"
    }
} catch {
    throw "Python 3.11 is required. Run: py install 3.11"
}

Write-Host "Creating the virtual environment..." -ForegroundColor Cyan
& py -3.11 -m venv .venv
if ($LASTEXITCODE -ne 0) { throw "Could not create the Python virtual environment." }

$python = Join-Path $PSScriptRoot ".venv\Scripts\python.exe"
Write-Host "Installing Python packages..." -ForegroundColor Cyan
& $python -m pip install --upgrade pip
if ($LASTEXITCODE -ne 0) { throw "Could not upgrade pip." }

& $python -m pip install -r (Join-Path $PSScriptRoot "requirements.txt")
if ($LASTEXITCODE -ne 0) { throw "Could not install the required Python packages." }

if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) {
    Write-Host "Ollama was not found. Install it from https://ollama.com/download and then run: ollama pull qwen2.5:3b" -ForegroundColor Yellow
} else {
    Write-Host "Downloading the local language model. This may take some time..." -ForegroundColor Cyan
    ollama pull qwen2.5:3b
    if ($LASTEXITCODE -ne 0) { throw "Ollama could not download qwen2.5:3b." }
}

Write-Host "Installation completed." -ForegroundColor Green
Write-Host "The speech model will be downloaded on the first server start." -ForegroundColor Yellow
