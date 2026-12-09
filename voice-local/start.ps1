$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
if (-not (Test-Path ".\.venv\Scripts\python.exe")) { throw "Сначала запусти install.ps1" }
if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) { throw "Ollama не установлена" }
try { Invoke-RestMethod http://127.0.0.1:11434/api/tags -TimeoutSec 2 | Out-Null } catch { Start-Process "ollama" -ArgumentList "serve" -WindowStyle Hidden; Start-Sleep -Seconds 4 }
Write-Host "Запускаю локальный мост на http://127.0.0.1:8765" -ForegroundColor Green
& .\.venv\Scripts\python.exe server.py
