"""Generate personal calib WAV clips via Windows SAPI."""
import json
import sys
from pathlib import Path

try:
    import win32com.client  # type: ignore
except ImportError:
    win32com = None

ROOT = Path(__file__).resolve().parents[1]
TEXTS = ROOT / "scripts" / "personal_calib_audio_texts.json"
OUT = ROOT / "assets" / "sounds" / "personal_calib" / "zh-CN" / "v1"


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    data = json.loads(TEXTS.read_text(encoding="utf-8"))

    if win32com is None:
        # Fallback: copy eyes_open_cue as placeholder for each key
        cue = ROOT / "assets" / "sounds" / "eyes_open_cue.wav"
        if not cue.exists():
            print("No SAPI and no cue wav; skip audio generation", file=sys.stderr)
            return 1
        for key in data:
            dest = OUT / f"{key}.wav"
            dest.write_bytes(cue.read_bytes())
            print(f"placeholder {dest}")
        return 0

    speaker = win32com.client.Dispatch("SAPI.SpVoice")
    stream = win32com.client.Dispatch("SAPI.SpFileStream")
    for key, text in data.items():
        path = str(OUT / f"{key}.wav")
        stream.Open(path, 3)  # SSFMCreateForWrite
        speaker.AudioOutputStream = stream
        speaker.Speak(text)
        stream.Close()
        print(f"wrote {path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
