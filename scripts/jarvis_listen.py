#!/usr/bin/env python3
import shutil
import subprocess
import sys

WAV_PATH = "/tmp/jarvis_voice.wav"

def record_audio():
    if shutil.which("ffmpeg"):
        cmd = ["ffmpeg", "-y", "-loglevel", "quiet", "-f", "pulse", "-i", "default", "-t", "4", "-ar", "16000", "-ac", "1", WAV_PATH]
    elif shutil.which("pw-record"):
        cmd = ["timeout", "4", "pw-record", "--rate=16000", "--channels=1", "--format=s16", WAV_PATH]
    else:
        return False, "No audio recorder (ffmpeg/pw-record) found."
    subprocess.run(cmd, check=False)
    return True, ""

def transcribe():
    # 1. Try local whisper-cli or whisper
    for bin_name in ("whisper-cli", "whisper"):
        if shutil.which(bin_name):
            out = subprocess.run([bin_name, WAV_PATH, "--language", "en"], capture_output=True, text=True)
            txt = (out.stdout or "").strip()
            if txt:
                return txt, ""

    # 2. Try python SpeechRecognition if installed
    try:
        import speech_recognition as sr
        r = sr.Recognizer()
        with sr.AudioFile(WAV_PATH) as src:
            audio = r.record(src)
        return r.recognize_google(audio), ""
    except ImportError:
        return "", "NO_STT"
    except Exception as e:
        return "", f"Could not understand audio ({e})"

def main():
    ok, err = record_audio()
    if not ok:
        print(f"ERR:{err}")
        sys.exit(0)
    txt, err = transcribe()
    if err == "NO_STT":
        print("ERR:Voice recorded, but install 'whisper' or 'python3Packages.SpeechRecognition' for speech-to-text.")
    elif err:
        print(f"ERR:{err}")
    elif txt:
        print(f"OK:{txt}")
    else:
        print("ERR:No speech detected.")

if __name__ == "__main__":
    main()
