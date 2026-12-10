#!/usr/bin/env python3
"""Tạo 4 file âm thanh của app (T-204, FR-012 AC3–AC5, AC8).

Âm thanh được tổng hợp hoàn toàn bằng toán (không lấy mẫu từ đâu), tác giả
dành tặng vào phạm vi công cộng theo CC0 1.0. Chạy lại:

    python3 tool/generate_sounds.py

Ra: assets/sounds/{place,win,lose,draw}.wav — WAV PCM 16-bit mono 44,1 kHz.
Chỉ dùng thư viện chuẩn của Python, kết quả cố định (seed cố định).
"""

import math
import os
import random
import struct
import wave

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sounds')


def note(freq, start, dur, total, amp=0.5, decay=6.0, harmonics=(1.0, 0.35, 0.12)):
    """Một nốt có bao âm attack ngắn + tắt dần theo hàm mũ."""
    buf = [0.0] * int(total * RATE)
    s0 = int(start * RATE)
    n = int(dur * RATE)
    attack = int(0.008 * RATE)
    for i in range(n):
        if s0 + i >= len(buf):
            break
        t = i / RATE
        env = min(1.0, i / attack) * math.exp(-decay * t)
        v = sum(h * math.sin(2 * math.pi * freq * (k + 1) * t) for k, h in enumerate(harmonics))
        buf[s0 + i] += amp * env * v
    return buf


def mix(total, *tracks):
    out = [0.0] * int(total * RATE)
    for tr in tracks:
        for i, v in enumerate(tr):
            out[i] += v
    peak = max(abs(v) for v in out) or 1.0
    gain = 0.85 / peak
    # Fade-out 15 ms cuối để không bị "tách".
    fade = int(0.015 * RATE)
    for i in range(fade):
        out[-1 - i] *= i / fade
    return [v * gain for v in out]


def place():
    total = 0.14
    rnd = random.Random(42)
    out = [0.0] * int(total * RATE)
    for i in range(len(out)):
        t = i / RATE
        body = math.sin(2 * math.pi * 190 * t) * math.exp(-38 * t)
        ring = 0.45 * math.sin(2 * math.pi * 720 * t) * math.exp(-60 * t)
        click = rnd.uniform(-1, 1) * math.exp(-400 * t)
        out[i] = body + ring + 0.6 * click
    return mix(total, out)


def win():
    total = 1.5
    # Hợp âm trưởng đi lên: C5 E5 G5 rồi C6 ngân dài.
    notes = [(523.25, 0.00, 0.5), (659.25, 0.13, 0.5), (783.99, 0.26, 0.5), (1046.5, 0.40, 1.1)]
    return mix(total, *[note(f, s, d, total, decay=3.5) for f, s, d in notes])


def lose():
    total = 1.6
    # Đi xuống, giọng thứ: G4 Eb4 C4, nốt cuối trầm và chậm tắt.
    notes = [(392.0, 0.00, 0.6), (311.13, 0.28, 0.6), (261.63, 0.56, 1.04)]
    return mix(total, *[note(f, s, d, total, decay=3.0, harmonics=(1.0, 0.5, 0.25, 0.1)) for f, s, d in notes])


def draw():
    total = 1.0
    # Hai nốt cùng cao độ, trung tính.
    notes = [(440.0, 0.00, 0.4), (440.0, 0.30, 0.7)]
    return mix(total, *[note(f, s, d, total, decay=5.0, harmonics=(1.0, 0.2)) for f, s, d in notes])


def write(name, samples):
    path = os.path.join(OUT, name)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, v)) * 32767)) for v in samples))
    print(f'{path}: {len(samples) / RATE:.2f} s')


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    write('place.wav', place())
    write('win.wav', win())
    write('lose.wav', lose())
    write('draw.wav', draw())
