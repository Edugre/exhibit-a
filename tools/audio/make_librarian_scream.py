"""Renders assets/characters/librarian_scream.wav: the librarian's jumpscare shriek.

Synthesized from scratch (no samples), about 1.7 s:
  - an impact: a low boom with a burst of noise, the moment she's in your face
  - the shriek: three distorted, detuned voices a tritone apart, gliding up fast, then wobbling
  - a stinger: a dissonant string cluster that hits with the boom and rings under the shriek
  - a breathy hiss on top

Run from the repo root:  python tools/audio/make_librarian_scream.py
Needs numpy. Writes 16-bit mono, 44.1 kHz.
"""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
SECONDS = 1.75
N = int(SECONDS * RATE)
OUT = Path(__file__).resolve().parents[2] / "assets" / "characters" / "librarian_scream.wav"

rng = np.random.default_rng(13)
t = np.arange(N) / RATE


def lowpass(sig: np.ndarray, cutoff: float) -> np.ndarray:
	a = np.exp(-2.0 * np.pi * cutoff / RATE)
	out = np.empty_like(sig)
	y = 0.0
	for k, x in enumerate(sig):
		y = (1.0 - a) * x + a * y
		out[k] = y
	return out


def bandpass(sig: np.ndarray, low: float, high: float) -> np.ndarray:
	return lowpass(sig, high) - lowpass(sig, low)


def saw_from_phase(phase: np.ndarray, harmonics: int = 18) -> np.ndarray:
	out = np.zeros_like(phase)
	for h in range(1, harmonics + 1):
		out += np.sin(h * phase) / h
	return out


# --- Impact -------------------------------------------------------------------------------------------
boom_pitch = 42.0 * (1.0 + 3.0 * np.exp(-t / 0.04))
boom = np.sin(2.0 * np.pi * np.cumsum(boom_pitch) / RATE) * np.exp(-t / 0.35)
burst = lowpass(rng.standard_normal(N), 2500.0) * np.exp(-t / 0.06)
impact = np.tanh(2.5 * (boom + 0.7 * burst))

# --- Shriek -------------------------------------------------------------------------------------------
glide = 330.0 + 560.0 * (1.0 - np.exp(-t / 0.09))           # shoots up from 330 Hz to ~890 Hz
wobble = 1.0 + 0.05 * np.sin(2.0 * np.pi * 8.5 * t) + 0.02 * np.sin(2.0 * np.pi * 23.0 * t)
crack = 1.0 + 0.03 * lowpass(rng.standard_normal(N), 30.0) * 8.0  # a raw, unsteady voice
f0 = glide * wobble * crack
shriek = np.zeros(N)
for ratio, gain in ((1.0, 1.0), (1.414, 0.7), (2.03, 0.45), (0.995, 0.6)):
	phase = 2.0 * np.pi * np.cumsum(f0 * ratio) / RATE
	shriek += gain * saw_from_phase(phase)
shriek = np.tanh(3.0 * shriek)                                # torn, overdriven
shriek = 0.6 * bandpass(shriek, 600.0, 5200.0) + 0.4 * bandpass(shriek, 2200.0, 3800.0)  # a nasal "ee" formant
shriek_env = np.minimum(t / 0.015, 1.0) * np.clip((SECONDS - 0.05 - t) / 0.55, 0.0, 1.0)
shriek *= shriek_env

# --- Stinger: a string cluster ------------------------------------------------------------------------
stinger = np.zeros(N)
for midi in (62, 63, 68, 74, 75, 80):
	f = 440.0 * 2.0 ** ((midi - 69.0) / 12.0)
	vib = 1.0 + 0.006 * np.sin(2.0 * np.pi * (5.0 + midi * 0.05) * t)
	stinger += saw_from_phase(2.0 * np.pi * np.cumsum(f * vib) / RATE, 12)
stinger = lowpass(stinger, 3500.0) * np.minimum(t / 0.008, 1.0) * np.exp(-t / 0.9)

# --- Hiss ---------------------------------------------------------------------------------------------
hiss = bandpass(rng.standard_normal(N), 3000.0, 9000.0) * np.minimum(t / 0.02, 1.0) * np.exp(-t / 0.5)

mix = 0.9 * impact + 1.0 * shriek + 0.22 * stinger + 0.25 * hiss
mix /= np.max(np.abs(mix)) + 1e-9
mix = np.tanh(1.6 * mix) / np.tanh(1.6)
mix *= np.clip((SECONDS - t) / 0.03, 0.0, 1.0)  # no click at the end
mix *= 0.95

OUT.parent.mkdir(parents=True, exist_ok=True)
with wave.open(str(OUT), "wb") as f:
	f.setnchannels(1)
	f.setsampwidth(2)
	f.setframerate(RATE)
	f.writeframes((mix * 32767.0).astype("<i2").tobytes())
print(f"wrote {OUT} ({SECONDS:.2f} s)")
