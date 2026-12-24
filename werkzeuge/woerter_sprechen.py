"""Einzelwoerter mit der Drachenstimme (Chatterbox) im Traegersatz sprechen: so werden sie deutlicher als allein.

Aufruf: python3 woerter_sprechen.py <stimmprobe.wav> <zielordner> <startwert> Affe Mond ...
Danach das Wort an der Pause nach „heisst“ ausschneiden, um 14 % anheben und mit Whisper und Phonemerkennung pruefen.
"""
import gc, os, sys, soundfile as sf, torch
from chatterbox.mtl_tts import ChatterboxMultilingualTTS
torch.set_num_threads(2)
probe, ziel, start = sys.argv[1], sys.argv[2], int(sys.argv[3])
m = ChatterboxMultilingualTTS.from_pretrained(device="cpu"); os.makedirs(ziel, exist_ok=True)
for w in sys.argv[4:]:
    f = f"{ziel}/{w.lower()}_{start}.wav"
    if os.path.exists(f): continue
    torch.manual_seed(start)
    y = m.generate(f"Das Wort heißt: {w}. Noch einmal: {w}.", language_id="de", audio_prompt_path=probe, exaggeration=.5, cfg_weight=.5, temperature=.6)
    sf.write(f, y.squeeze(0).numpy(), m.sr); print(f, flush=True); gc.collect()
