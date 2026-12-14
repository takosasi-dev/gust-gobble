"""効果音 12 個を合成して assets/sfx/<名前>.wav に書く。標準ライブラリだけ・乱数は種を固定(何度回しても同じバイト列)。
16bit PCM・モノラル・44100 Hz。Phase 5 で作り込んだ(重ね・長さ・音の無かった散らばる scatter と邪魔物に当たる clang を足した)。
最大振幅は SOUNDS の dBFS(どれも -1 dBFS より下。tests/test_sfx.gd が割れないことを見る)。音程の揺らしは audio/sfx.gd が鳴らす時に掛ける。
写し元: knock-chain の tools/gen_sfx.py(コミット 533c192。元は parry-duel の tools/gen_sfx.py)。合成の部品を写し、音はこのゲームの物にした。
    python tools/gen_sfx.py
"""

import math
import random
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "sfx"
RATE = 44100
TAU = 2 * math.pi
RELEASE = int(0.003 * RATE)
HEAD_FADE = int(0.0005 * RATE)
TAIL_FADE = int(0.006 * RATE)


def silence(dur):
    return [0.0] * int(dur * RATE)


def tone(buf, at, dur, f0, f1=None, gain=1.0, decay=0.0, attack=0.0, bend=1.0):
    """正弦波 1 本を buf に足す。f0→f1 へ指数で滑り、exp(-decay*t) で消える。"""
    f1 = f1 or f0
    start = int(at * RATE)
    n = min(int(dur * RATE), len(buf) - start)
    phase = 0.0
    for i in range(n):
        t = i / RATE
        e = gain * math.exp(-decay * t) * min(1.0, (n - i) / RELEASE)
        if t < attack:
            e *= t / attack
        buf[start + i] += e * math.sin(phase)
        phase += TAU * f0 * (f1 / f0) ** ((i / n) ** bend) / RATE


def hiss(rng, buf, at, dur, f0, f1, q, gain=1.0, decay=0.0, mode=1):
    """帯域を f0→f1 へ動かしたノイズを buf に足す(状態変数フィルター)。mode: 0 低域・1 帯域・2 高域。"""
    start = int(at * RATE)
    n = min(int(dur * RATE), len(buf) - start)
    low = band = 0.0
    for i in range(n):
        x = i / n
        t = i / RATE
        f = 2 * math.sin(math.pi * min(f0 * (f1 / f0) ** x, 7000.0) / RATE)
        damp = min(1.0 / q, 2.0 / f - 0.5 * f - 0.05)
        high = rng.random() * 2 - 1 - low - damp * band
        band += f * high
        low += f * band
        e = math.exp(-decay * t) * min(1.0, (n - i) / RELEASE)
        buf[start + i] += gain * e * (low, band, high)[mode]


def norm(buf):
    peak = max(abs(s) for s in buf) or 1.0
    for i in range(len(buf)):
        buf[i] /= peak
    return buf


def drive(buf, amount):
    for i in range(len(buf)):
        buf[i] = math.tanh(buf[i] * amount)
    return buf


def mix(dst, src, at=0.0, gain=1.0):
    start = int(at * RATE)
    for i in range(min(len(src), len(dst) - start)):
        dst[start + i] += src[i] * gain


def burst(seed, dur, f0, f1, q, decay, mode=1):
    buf = silence(dur)
    hiss(random.Random(seed), buf, 0, dur, f0, f1, q, decay=decay, mode=mode)
    return norm(buf)


def lowpass(buf, fc, passes=2):
    a = 1 - math.exp(-TAU * fc / RATE)
    for _ in range(passes):
        y = 0.0
        for i in range(len(buf)):
            y += a * (buf[i] - y)
            buf[i] = y
    return buf


def reverb(buf, tail, size=0.7, damp=0.4, wet=0.2):
    """小さな部屋の響き(櫛形 4 本 + 全域通過 2 本)。尻に tail 秒を足し、そこで静かに消す。"""
    n = len(buf) + int(tail * RATE)
    dry = buf + [0.0] * (n - len(buf))
    out = [0.0] * n
    for d in (1116, 1188, 1277, 1356):
        line = [0.0] * d
        idx = 0
        store = 0.0
        for i in range(n):
            y = line[idx]
            store = y * (1 - damp) + store * damp
            line[idx] = dry[i] + store * size
            idx = (idx + 1) % d
            out[i] += y
    for d in (556, 441):
        line = [0.0] * d
        idx = 0
        for i in range(n):
            b = line[idx]
            x = out[i]
            line[idx] = x + b * 0.5
            out[i] = b - x
            idx = (idx + 1) % d
    k = wet * max(abs(s) for s in dry) / max(abs(s) for s in out)
    m = len(buf)
    for i in range(n):
        fade = 1.0 if i < m else 0.5 + 0.5 * math.cos(math.pi * (i - m) / (n - m))
        out[i] = (dry[i] + out[i] * k) * fade
    return out


def thump(dur, f0, f1, decay, amount=2.2):
    """低い胴(f0→f1 へ落ちる正弦 + 2 倍音)をつぶして倍音を足す。"""
    body = silence(dur)
    tone(body, 0, dur, f0, f1, decay=decay, bend=0.45)
    tone(body, 0, dur * 0.6, f0 * 2, f1 * 2, gain=0.5, decay=decay * 1.5, bend=0.45)
    return drive(norm(body), amount)


def pull():
    # 吸い始めの「ヒュッ」: 上がっていく帯のノイズに、細い口笛のような上がる音を薄く重ねる。小物を続けて吸うので短く小さく
    out = silence(0.2)
    hiss(random.Random(11), out, 0, 0.18, 600, 2600, 2.0, decay=10)
    tone(out, 0.02, 0.15, 900, 1700, gain=0.18, decay=14, bend=0.6)
    return lowpass(out, 5500)


def gobble():
    # 巻き込んだ「ポンッ」: 短い上がる音 + 軽い胴 + 頭の粒 + 後ろに小さなきらめき(物の大きさで音程を変えて鳴らす。小さい物ほど高い)
    out = silence(0.24)
    tone(out, 0, 0.16, 420, 820, gain=0.8, decay=16, bend=0.5)
    mix(out, thump(0.08, 220, 140, 40, 1.5), gain=0.5)
    mix(out, burst(21, 0.02, 3000, 2000, 1.2, 200), gain=0.3)
    tone(out, 0.05, 0.16, 1640, gain=0.12, decay=22, attack=0.004)
    tone(out, 0.07, 0.14, 2460, gain=0.07, decay=26, attack=0.004)
    return lowpass(out, 7000)


def bump():
    # 弾かれた「ボヨン」: 低い胴 + 揺れながら下がるゴムの音 + 当たりの粒
    out = silence(0.34)
    mix(out, thump(0.24, 130, 60, 14, 2.4), gain=0.9)
    rub = silence(0.28)
    tone(rub, 0.0, 0.28, 300, 140, gain=1.0, decay=9, bend=0.6)
    for i in range(len(rub)):  # 揺れ(ボヨヨン)
        rub[i] *= 0.75 + 0.25 * math.sin(TAU * 18 * i / RATE)
    mix(out, rub, at=0.02, gain=0.4)
    mix(out, burst(31, 0.03, 1400, 600, 0.9, 90), gain=0.5)
    lowpass(out, 4500)
    return reverb(out, 0.12, size=0.6, damp=0.45, wet=0.15)


def scatter():
    # 散らばる「カラカラッ」: 弾かれて重さを失い、物が周りへ飛ぶ。小さな軽い当たりを時刻をずらして 6 つ(だんだん小さく高く)
    rng = random.Random(91)
    out = silence(0.4)
    for k in range(6):
        at = 0.02 + k * 0.05 + rng.uniform(-0.012, 0.012)
        f = 1200 + k * 180 + rng.uniform(-80, 80)
        tone(out, at, 0.06, f, f * 0.8, gain=0.5 * (1 - k * 0.1), decay=60, attack=0.001)
        mix(out, burst(92 + k, 0.025, 4200, 2500, 1.4, 160), at=at, gain=0.25 * (1 - k * 0.1))
    mix(out, burst(99, 0.2, 2500, 900, 0.8, 12), gain=0.15)  # 風で舞う
    return lowpass(out, 7500)


def milestone():
    # 区切りの大きさを越えた「ゴォーン」: 吹き上がる風 + 上がる掃き + 和音(下に 1 オクターブの支え)
    out = silence(0.95)
    wind = silence(0.85)
    hiss(random.Random(41), wind, 0, 0.85, 200, 1800, 1.5, decay=3)
    mix(out, norm(wind), gain=0.45)
    tone(out, 0.0, 0.3, 300, 900, gain=0.2, decay=4, bend=0.7)
    for f, gain in [(196.0, 0.45), (392.0, 1.0), (493.88, 0.7), (587.33, 0.6), (783.99, 0.35)]:
        tone(out, 0.06, 0.82, f, gain=gain * 0.55, decay=4, attack=0.012)
    lowpass(out, 6500)
    return reverb(out, 0.3, size=0.72, damp=0.4, wet=0.22)


def spit():
    # 吐く「ブフッ」: 短い風の吹き出し + 下がる胴 + 物が飛んでいく下がる風切り
    out = silence(0.3)
    hiss(random.Random(51), out, 0, 0.2, 2200, 500, 1.4, decay=14)
    mix(out, thump(0.12, 180, 90, 22, 1.8), gain=0.6)
    hiss(random.Random(52), out, 0.06, 0.22, 1600, 700, 3.0, gain=0.35, decay=9)
    return lowpass(out, 5000)


def whiff():
    # 空振り(巻き込んだ物が無い時に吐いた、§10): 細く短い息だけ
    out = silence(0.12)
    hiss(random.Random(61), out, 0, 0.12, 1800, 900, 2.5, decay=26)
    return lowpass(out, 4000)


def crash():
    # 建物が割れる・吐いた物が建物に当たる「ガシャン」: 割れるノイズの塊 + 低い胴 + ガラスのきらめき + 遅れて落ちる破片 + 響き
    out = silence(0.6)
    mix(out, thump(0.3, 110, 45, 9, 2.6), gain=0.8)
    for i, at in enumerate((0.0, 0.03, 0.07)):
        mix(out, burst(71 + i, 0.25, 5000, 1200, 0.8, 14), at=at, gain=0.5 - 0.12 * i)
    rng = random.Random(75)
    for k in range(5):  # ガラスのきらめき
        f = rng.uniform(2800, 4200)
        tone(out, 0.02 + k * 0.025, 0.12, f, gain=0.08, decay=30, attack=0.002)
    for k in range(4):  # 遅れて落ちる破片
        mix(out, burst(80 + k, 0.04, 2500, 1500, 1.2, 90), at=0.22 + k * 0.06 + rng.uniform(0, 0.02), gain=0.22 - 0.04 * k)
    lowpass(out, 7500)
    return reverb(out, 0.2, size=0.65, damp=0.4, wet=0.2)


def clang():
    # 吐いた物が放水車・防風壁に当たる「ガン」: 金属の板の鳴り(倍音のずれた正弦の束)+ 当たりの粒 + 低い胴
    out = silence(0.5)
    for f, gain, dec in [(420.0, 1.0, 9), (1130.0, 0.6, 12), (1870.0, 0.4, 16), (2710.0, 0.25, 20)]:
        tone(out, 0.0, 0.48, f, gain=gain * 0.5, decay=dec, attack=0.001)
    mix(out, burst(101, 0.02, 5000, 3000, 1.0, 200), gain=0.6)
    mix(out, thump(0.15, 150, 80, 20, 1.6), gain=0.5)
    lowpass(out, 8000)
    return reverb(out, 0.15, size=0.6, damp=0.35, wet=0.18)


def warn():
    # 建物が揺れ始めた「ゴゴゴ…ミシッ」: 低いうなり + ひびの入るきしみ(BREAK_WARN_TICKS の 0.4 秒に収まる長さ)
    out = silence(0.38)
    hiss(random.Random(81), out, 0, 0.38, 90, 160, 1.2, decay=2, mode=0)
    tone(out, 0, 0.38, 55, 70, gain=0.5, decay=2)
    out = drive(norm(out), 1.8)
    for k, at in enumerate((0.12, 0.24, 0.31)):  # ミシッ
        mix(out, burst(85 + k, 0.03, 3000, 1800, 2.0, 120), at=at, gain=0.25 + 0.1 * k)
    return out


def time_low():
    # 残り 10 秒「ピッピッ」: 2 つ目を少し高く
    out = silence(0.34)
    for at, f in ((0.0, 1320), (0.18, 1480)):
        tone(out, at, 0.12, f, gain=0.6, decay=12, attack=0.004)
        tone(out, at, 0.1, f * 2, gain=0.1, decay=20, attack=0.004)
    return out


def end():
    # 時間切れ「ジャーン」: 下がっていく和音 + 下の支え + 風が収まる
    out = silence(1.1)
    for f, gain in [(261.63, 0.4), (523.25, 1.0), (659.25, 0.7), (783.99, 0.6), (1046.5, 0.3)]:
        tone(out, 0.0, 0.95, f, f * 0.94, gain=gain * 0.55, decay=3, attack=0.01)
    hiss(random.Random(111), out, 0, 0.9, 1400, 200, 1.2, gain=0.15, decay=4)
    lowpass(out, 6500)
    return reverb(out, 0.3, size=0.72, damp=0.4, wet=0.22)


# (名前, 作り方, 最大振幅 dBFS)
SOUNDS = [("pull", pull, -16), ("gobble", gobble, -8), ("bump", bump, -4), ("scatter", scatter, -9), ("milestone", milestone, -3),
          ("spit", spit, -6), ("whiff", whiff, -14), ("crash", crash, -3), ("clang", clang, -5), ("warn", warn, -8),
          ("time_low", time_low, -8), ("end", end, -4)]


def finish(buf, peak_db):
    """頭と尻を短くフェードしてから、最大振幅を peak_db に合わせて 16bit にする。"""
    n = len(buf)
    faded = [s * min(1.0, i / HEAD_FADE, (n - 1 - i) / TAIL_FADE) for i, s in enumerate(buf)]
    scale = 10 ** (peak_db / 20) * 32767 / max(abs(s) for s in faded)
    return struct.pack("<%dh" % n, *(round(s * scale) for s in faded))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, make, peak_db in SOUNDS:
        data = finish(make(), peak_db)
        with wave.open(str(OUT / (name + ".wav")), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(data)
        print("%-10s %4d ms  %5.1f dBFS" % (name, len(data) * 500 // RATE, peak_db))


if __name__ == "__main__":
    main()
