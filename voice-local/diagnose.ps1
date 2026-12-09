$ErrorActionPreference = "Continue"
Set-Location -LiteralPath $PSScriptRoot

$python = Join-Path $PSScriptRoot ".venv\Scripts\python.exe"
$log = Join-Path $PSScriptRoot "diagnostic.txt"

if (-not (Test-Path -LiteralPath $python)) {
    Write-Host "Virtual environment is missing. Run install.ps1 first." -ForegroundColor Red
    exit 1
}

@'
import os, sys, traceback, importlib.metadata, faulthandler
faulthandler.enable()
print("=== PYTHON ===", sys.version, flush=True)
print("=== PACKAGES ===", flush=True)
for name in ("fastapi", "uvicorn", "faster-whisper", "ctranslate2", "requests"):
    try:
        print(name, importlib.metadata.version(name), flush=True)
    except Exception as exc:
        print(name, "ERROR:", repr(exc), flush=True)

print("=== OLLAMA ===", flush=True)
try:
    import requests
    r = requests.get("http://127.0.0.1:11434/api/tags", timeout=4)
    print("Ollama HTTP", r.status_code, flush=True)
    print("Ollama response", r.text[:1000], flush=True)
except BaseException:
    traceback.print_exc()

print("=== WHISPER TINY LOAD ===", flush=True)
try:
    from faster_whisper import WhisperModel
    model = WhisperModel("tiny", device="cpu", compute_type="int8")
    print("WHISPER LOAD OK", flush=True)
except BaseException:
    traceback.print_exc()
    sys.exit(21)

print("=== DIAGNOSTIC COMPLETE ===", flush=True)
'@ | & $python -u -X faulthandler - 2>&1 | Tee-Object -FilePath $log

$code = $LASTEXITCODE
Write-Host ""
Write-Host "Diagnostic exit code: $code" -ForegroundColor Yellow
Write-Host "Full report saved to: $log" -ForegroundColor Green
Write-Host "Send me the contents of diagnostic.txt." -ForegroundColor Cyan
