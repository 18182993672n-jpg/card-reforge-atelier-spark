"""Render three original short cues with the Python standard library."""
import math
import struct
import wave
from pathlib import Path

SAMPLE = 44100
CUES = {
    # delay, initial pitch, linear sweep (Hz/s), decay in seconds, amplitude
    'chime': [(0, 1174.66, 0, .075, .45), (.042, 1760, -30, .115, .29), (.08, 2349.32, 0, .09, .14)],
    'ward': [(0, 840, -1720, .12, .27), (0, 205, -710, .065, .46), (.01, 1660, -660, .095, .24)],
    'resonate': [(0, 523, 660, .082, .28), (.057, 783, 750, .104, .34), (.1, 1046, 350, .086, .18)],
}
for name, notes in CUES.items():
    data = bytearray()
    for i in range(SAMPLE // 2):
        t = i / SAMPLE
        val = 0
        for delay, hz, sweep, decay, amplitude in notes:
            x = t - delay
            if x >= 0:
                envelope = (1 - math.exp(-800 * x)) * math.exp(-x / decay) * min(1, (.5 - t) * 80)
                val += amplitude * envelope * math.sin(math.tau * (hz + .5 * sweep * x) * x)
        data.extend(struct.pack('<h', round(val * 30500)))
    with wave.open(str(Path(__file__).resolve().parents[1] / 'audio' / (name + '.wav')), 'wb') as wav:
        wav.setparams((1, 2, SAMPLE, 0, 'NONE', ''))
        wav.writeframes(data)
