$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
Write-Host "Установка локального голосового помощника для мебельного конструктора" -ForegroundColor Green
if (-not (Get-Command py -ErrorAction SilentlyContinue)) { throw "Не найден Python Launcher. Установи Python 3.11 x64 и повтори запуск." }
py -3.11 -m venv .venv
& .\.venv\Scripts\python.exe -m pip install --upgrade pip
& .\.venv\Scripts\python.exe -m pip install -r requirements.txt
if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) {
  Write-Host "Ollama не найдена. Установи Ollama для Windows с официального сайта: https://ollama.com/download" -ForegroundColor Yellow
  Write-Host "После установки открой PowerShell заново и выполни: ollama pull qwen2.5:3b"
} else {
  Write-Host "Проверяю локальную языковую модель..." -ForegroundColor Cyan
  ollama pull qwen2.5:3b
}
Write-Host "Готово. Модели загружаются один раз; после загрузки работа помощника возможна без интернета." -ForegroundColor Green
