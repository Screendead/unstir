#!/usr/bin/env python3
# Copyright © 2026 Jack Lusher. All rights reserved.
# Usage: scripts/centroid.py <file.wav>...   Prints each file's spectral centroid in Hz, weighted by each 46 ms frame's
# energy so a tail doesn't pull it, and the frequency under which 95% of its energy lies. Reads any format ffmpeg does.
import subprocess
import sys

import numpy as np

SR = 48000
N = 2048


def samples(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32)


for path in sys.argv[1:]:
    x = samples(path)
    x = np.pad(x, (0, (-len(x)) % N))
    frames = x.reshape(-1, N) * np.hanning(N)
    power = np.abs(np.fft.rfft(frames, axis=1)) ** 2
    freqs = np.fft.rfftfreq(N, 1 / SR)
    energy = power.sum(axis=1)
    keep = energy > 0
    cents = (power[keep] * freqs).sum(axis=1) / energy[keep]
    centroid = (cents * energy[keep]).sum() / energy[keep].sum()
    total = power.sum(axis=0)
    roll = freqs[np.searchsorted(np.cumsum(total), 0.95 * total.sum())]
    print(f"{path}\t{centroid:.0f}\t{roll:.0f}")
