"""Renders assets/music/chase_loop.wav: the librarian's chase music.

A seamless 8-bar loop in D minor at 138 BPM, synthesized from scratch (no samples):
  - spiccato low strings: a driving 16th-note ostinato that climbs D -> Bb -> A
  - taiko-style low drums, with a fill into the loop point
  - a high dissonant string tremolo (D/Eb) that swells every two bars
  - low brass stabs on the downbeats, a ticking clock on the 8ths

Run from the repo root:  python tools/audio/make_chase_music.py
Needs numpy. Writes 16-bit stereo, 44.1 kHz.
"""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
BPM = 138.0
BARS = 8
BEAT = 60.0 / BPM
SIXTEENTH = BEAT / 4.0
LOOP_SECONDS = BARS * 4 * BEAT
N = int(round(LOOP_SECONDS * RATE))
TAIL = int(2.0 * RATE)  # rendered past the loop end and wrapped onto the start, so it loops seamlessly
OUT = Path(__file__).resolve().parents[2] / "assets" / "music" / "chase_loop.wav"

rng = np.random.default_rng(7)
left = np.zeros(N + TAIL)
right = np.zeros(N + TAIL)


def hz(midi: float) -> float:
	return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def place(sig: np.ndarray, at: float, gain: float = 1.0, pan: float = 0.0) -> None:
	"""Mixes `sig` in at `at` seconds. pan -1 left .. 1 right."""
	i = int(round(at * RATE))
	j = min(i + len(sig), len(left))
	if j <= i:
		return
	lg = gain * np.sqrt(0.5 * (1.0 - pan))
	rg = gain * np.sqrt(0.5 * (1.0 + pan))
	left[i:j] += sig[: j - i] * lg
	right[i:j] += sig[: j - i] * rg


def lowpass(sig: np.ndarray, cutoff: float) -> np.ndarray:
	a = np.exp(-2.0 * np.pi * cutoff / RATE)
	out = np.empty_like(sig)
	y = 0.0
	for k, x in enumerate(sig):
		y = (1.0 - a) * x + a * y
		out[k] = y
	return out


def saw(freq: float, seconds: float, harmonics: int = 24) -> np.ndarray:
	t = np.arange(int(seconds * RATE)) / RATE
	out = np.zeros_like(t)
	for h in range(1, harmonics + 1):
		if freq * h > RATE * 0.45:
			break
		out += np.sin(2.0 * np.pi * freq * h * t) / h
	return out * 0.6


def envelope(length: int, attack: float, decay: float) -> np.ndarray:
	t = np.arange(length) / RATE
	return np.minimum(t / max(attack, 1e-4), 1.0) * np.exp(-t / decay)


# --- Spiccato strings: 16ths, an octave pair, accent on each beat -------------------------------------
# Per bar: the root, and the neighbour note the figure flicks to on the 4th 16th of each beat.
progression = [(38, 39), (38, 39), (38, 41), (38, 39), (34, 36), (34, 35), (33, 34), (33, 37)]
for bar, (root, flick) in enumerate(progression):
	for s in range(16):
		note = flick if s % 4 == 3 else root
		at = (bar * 16 + s) * SIXTEENTH
		length = SIXTEENTH * 0.8
		tone = saw(hz(note), length) + 0.5 * saw(hz(note + 12), length)
		tone = lowpass(tone, 1400.0 if s % 4 == 0 else 900.0)
		tone *= envelope(len(tone), 0.004, 0.07)
		place(tone, at, 0.55 if s % 4 == 0 else 0.38, pan=-0.25)


# --- Taiko-ish drums --------------------------------------------------------------------------------
def drum(seconds: float = 0.6, base: float = 62.0) -> np.ndarray:
	t = np.arange(int(seconds * RATE)) / RATE
	pitch = base * (1.0 + 1.4 * np.exp(-t / 0.03))
	body = np.sin(2.0 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t / 0.22)
	skin = lowpass(rng.standard_normal(len(t)), 900.0) * np.exp(-t / 0.025) * 0.8
	return np.tanh(1.8 * (body + skin))


big = drum(0.8, 55.0)
mid = drum(0.5, 78.0)
# Sixteenth slots in a bar: a gallop on the low drum, answers on the higher one.
low_hits = [0, 3, 6, 8, 10]
mid_hits = [12, 14]
for bar in range(BARS):
	for s in low_hits:
		place(big, (bar * 16 + s) * SIXTEENTH, 0.9 if s in (0, 8) else 0.6, pan=0.1)
	for s in mid_hits:
		place(mid, (bar * 16 + s) * SIXTEENTH, 0.5, pan=0.35)
# A fill into the loop point
for s in range(8, 16):
	place(mid, (7 * 16 + s) * SIXTEENTH, 0.35 + 0.05 * (s - 8), pan=0.35 - 0.1 * (s - 8))


# --- High dissonant tremolo: swells over each two bars --------------------------------------------
for pair in range(BARS // 2):
	at = pair * 8 * BEAT
	length = 8 * BEAT
	t = np.arange(int(length * RATE)) / RATE
	cluster = np.zeros_like(t)
	for note, detune in ((74, 0.0), (75, 1.5), (86, -1.0)):
		f = hz(note)
		vibrato = 1.0 + 0.004 * np.sin(2.0 * np.pi * 5.5 * t)
		cluster += np.sin(2.0 * np.pi * np.cumsum(f * vibrato + detune) / RATE)
	tremolo = 0.55 + 0.45 * np.sin(2.0 * np.pi * (BPM / 60.0 * 4.0) * t)  # 16th-note tremolo
	swell = (t / length) ** 1.6
	cluster *= tremolo * swell * np.minimum((length - t) / 0.05, 1.0)
	place(cluster, at, 0.12, pan=0.4)


# --- Low brass stabs on bars 1, 3, 5, 7 ---------------------------------------------------------------
for bar, root in ((0, 38), (2, 38), (4, 34), (6, 33)):
	length = BEAT * 1.4
	chord = saw(hz(root), length, 30) + saw(hz(root + 7), length, 30) + 0.7 * saw(hz(root + 13), length, 30)
	chord = lowpass(chord, 1100.0)
	n = len(chord)
	env = np.minimum(np.arange(n) / (0.01 * RATE), 1.0) * np.exp(-np.arange(n) / (0.35 * RATE))
	place(np.tanh(1.5 * chord * env), bar * 4 * BEAT, 0.32, pan=-0.1)


# --- Ticking clock on the 8ths --------------------------------------------------------------------
tick_len = int(0.03 * RATE)
tick = rng.standard_normal(tick_len)
tick = tick - lowpass(tick, 3000.0)  # high-passed
tick *= np.exp(-np.arange(tick_len) / (0.006 * RATE))
for e in range(BARS * 8):
	place(tick, e * 2 * SIXTEENTH, 0.18 if e % 2 == 0 else 0.11, pan=0.6 if e % 2 == 0 else -0.6)


# --- Wrap the tail onto the start, master and write ----------------------------------------------
mix = np.stack([left, right], axis=1)
mix[:TAIL] += mix[N:N + TAIL]
mix = mix[:N]
mix /= np.max(np.abs(mix)) + 1e-9
mix = np.tanh(1.4 * mix) / np.tanh(1.4)  # gentle glue
mix *= 0.89

OUT.parent.mkdir(parents=True, exist_ok=True)
with wave.open(str(OUT), "wb") as f:
	f.setnchannels(2)
	f.setsampwidth(2)
	f.setframerate(RATE)
	f.writeframes((mix * 32767.0).astype("<i2").tobytes())
print(f"wrote {OUT} ({LOOP_SECONDS:.2f} s, {N} frames)")
