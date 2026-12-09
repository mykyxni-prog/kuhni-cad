from __future__ import annotations
import json, os, tempfile
from pathlib import Path
from typing import Any
import requests
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from faster_whisper import WhisperModel

APP_DIR = Path(__file__).resolve().parent
WHISPER_SIZE = os.getenv("WHISPER_MODEL", "small")
OLLAMA_MODEL = os.getenv("OLLAMA_MODEL", "qwen2.5:3b")
OLLAMA_URL = os.getenv("OLLAMA_URL", "http://127.0.0.1:11434")
whisper: WhisperModel | None = None

app = FastAPI(title="Furniture CAD Offline Voice Bridge")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["https://mykyxni-prog.github.io"],
    allow_origin_regex=r"https?://(localhost|127\\.0\\.0\\.1)(:\\d+)?",
    allow_credentials=False, allow_methods=["GET", "POST", "OPTIONS"], allow_headers=["*"],
)

SYSTEM_PROMPT = """Ты — русскоязычный помощник мебельного CAD-конструктора.
Понимай обычную разговорную речь, учитывай историю текущего проекта из контекста.
Не требуй специальных фраз. Если пользователь говорит «её», «там», «такую же»,
определи объект по выбранному элементу и состоянию сцены. Не выдумывай детали,
которых нет в контексте. Если действие неоднозначно — задай короткий уточняющий
вопрос и верни пустой actions. Если просьба понятна — выполни её планом действий.
Все размеры в миллиметрах. Не удаляй и не очищай проект автоматически.
Верни только JSON следующего вида:
{"reply":"короткое подтверждение или уточняющий вопрос","actions":[...]}
Разрешённые действия:
- {"type":"add_module","name":"base|drawers2|drawers3|drawers4|sink|oven|wardrobe|upper|corner|corner_mirror|countertop|refrigerator","width":800,"height":720,"depth":520}
- {"type":"select_part","part_id":123,"individual":false}
- {"type":"set_module_dimensions","width":800,"height":720,"depth":520}
- {"type":"set_part_dimensions","width":600,"height":16,"depth":500,"x":0,"y":500,"z":0,"material":"oak"}
- {"type":"duplicate_selected"}
- {"type":"rotate_selected","direction":"left|right"}
- {"type":"add_shelf"}
- {"type":"add_facade"}
Включай только поля, которые действительно нужны. Не возвращай действия для неподдерживаемых операций.
Если пользователь просит переместить целый модуль, изменить петли, фасадную разбивку,
сделать сложную угловую конструкцию или выполнить не поддерживаемую операцию —
не имитируй выполнение: задай уточнение или объясни, что функция ещё не подключена.
"""

@app.get("/health")
def health() -> dict[str, Any]:
    try:
        ollama = requests.get(f"{OLLAMA_URL}/api/tags", timeout=2).ok
    except requests.RequestException:
        ollama = False
    return {"ready": whisper is not None and ollama, "whisper": WHISPER_SIZE,
            "ollama_model": OLLAMA_MODEL, "ollama_available": ollama}

@app.on_event("startup")
def load_whisper() -> None:
    global whisper
    whisper = WhisperModel(WHISPER_SIZE, device="cpu", compute_type="int8")

@app.post("/api/voice")
async def voice(audio: UploadFile = File(...), context: str = Form("{}")) -> dict[str, Any]:
    if whisper is None:
        raise HTTPException(503, "Модель распознавания ещё загружается")
    try:
        scene = json.loads(context)
    except json.JSONDecodeError:
        scene = {}
    suffix = Path(audio.filename or "audio.webm").suffix or ".webm"
    with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as tmp:
        tmp.write(await audio.read())
        audio_path = tmp.name
    try:
        segments, info = whisper.transcribe(audio_path, language="ru", beam_size=3, vad_filter=True)
        transcript = " ".join(segment.text.strip() for segment in segments).strip()
    finally:
        Path(audio_path).unlink(missing_ok=True)
    if not transcript:
        raise HTTPException(400, "Не удалось распознать речь")
    prompt = "ТЕКУЩЕЕ СОСТОЯНИЕ ПРОЕКТА:\n" + json.dumps(scene, ensure_ascii=False) + "\n\nЗАПРОС ПОЛЬЗОВАТЕЛЯ:\n" + transcript
    try:
        response = requests.post(f"{OLLAMA_URL}/api/chat", json={
            "model": OLLAMA_MODEL, "stream": False, "format": "json",
            "messages": [{"role":"system","content":SYSTEM_PROMPT},{"role":"user","content":prompt}],
            "options": {"temperature": 0.15}
        }, timeout=180)
        response.raise_for_status()
        raw = response.json().get("message", {}).get("content", "{}")
        result = json.loads(raw)
    except (requests.RequestException, json.JSONDecodeError, ValueError) as exc:
        raise HTTPException(502, f"Локальная модель не ответила корректно: {exc}")
    actions = result.get("actions", [])
    if not isinstance(actions, list):
        actions = []
    allowed = {"add_module","select_part","set_module_dimensions","set_part_dimensions",
               "duplicate_selected","rotate_selected","add_shelf","add_facade"}
    actions = [a for a in actions if isinstance(a, dict) and a.get("type") in allowed][:6]
    return {"transcript": transcript, "reply": str(result.get("reply",""))[:500], "actions": actions}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="127.0.0.1", port=8765)
