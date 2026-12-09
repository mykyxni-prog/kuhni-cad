$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)
Write-Host "Открой http://127.0.0.1:8000/voice-preview.html" -ForegroundColor Green
Write-Host "Не закрывай это окно, пока работаешь с конструктором." -ForegroundColor Yellow
py -3.11 -m http.server 8000 --bind 127.0.0.1
