"""タイトルとメニューの曲 1 つと、区域ごとの BGM 4 曲(公園・住宅街・港・都心)を合成して assets/bgm/<名前>.wav に書く。標準ライブラリだけ・乱数は種を固定(何度回しても同じバイト列)。
16bit PCM・モノラル・22050 Hz。曲は 1 周ぴったりの長さで、最後の小節で音を切っておき、頭と尻を数 ms で 0 へ寄せる(繰り返しの継ぎ目で切れない)。
曲の WAV は git に入れない(tools/gd.py の import・test・export・smoke の前に、無ければ作る)。音の作り込みは Phase 5(仕様書 §12)。
写し元: parry-duel の tools/gen_bgm.py(コミット df8197f)。音を置く put・撥弦の pluck・波形表の考え方を写し、曲はこのゲームの物にした。
    python tools/gen_bgm.py           無い曲だけ作る
    python tools/gen_bgm.py --force   全部作り直す
"""

import math
import random
import struct
import sys
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "bgm"
RATE = 22050
TAU = 2 * math.pi
PEAK_DB = -10.0  # 効果音(最大 -3〜-16 dBFS)より下に置く
EDGE = 0.004  # 頭と尻を 0 へ寄せる長さ(秒)
SIZE = 2048  # 波形表の長さ


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def put(dst, src, at, gain=1.0):
    """src を dst の at サンプル目から足す。1 周の終わりを越えた分は頭へ回す(尾が切れない)。"""
    n = len(dst)
    at %= n
    for i, s in enumerate(src):
        dst[(at + i) % n] += s * gain


_tables = {}


def table(amps):
    """1 周期の波形(amps[k-1] が k 倍音の大きさ)。補間のために頭の 1 点を尻に足す。"""
    if amps not in _tables:
        t = [sum(a * math.sin(TAU * k * j / SIZE) for k, a in enumerate(amps, 1)) for j in range(SIZE)]
        peak = max(abs(v) for v in t)
        _tables[amps] = [v / peak for v in t] + [t[0] / peak]
    return _tables[amps]


def osc(amps, m, dur, attack, release, decay=0.0, cents=(0,), vib=0.0):
    """波形表の音 1 つ。attack 秒で上がり、dur 秒の後 release 秒で消える。decay は持続中の減り(1/秒)。cents をずらして重ねるとうなる。"""
    tab = table(amps)
    n = int((dur + release) * RATE)
    out = [0.0] * n
    for c in cents:
        inc = SIZE * hz(m) * 2 ** (c / 1200) / RATE
        p = 0.0
        for i in range(n):
            j = int(p)
            a = tab[j]
            out[i] += a + (tab[j + 1] - a) * (p - j)
            p += inc * (1.0 + vib * math.sin(TAU * 5.5 * i / RATE)) if vib else inc
            while p >= SIZE:
                p -= SIZE
    a, d = max(1, int(attack * RATE)), int(dur * RATE)
    k = 1.0 / len(cents)
    for i in range(n):
        e = min(1.0, i / a) * math.exp(-decay * i / RATE)
        if i >= d:
            e *= 0.5 + 0.5 * math.cos(math.pi * (i - d) / max(1, n - d))
        out[i] *= e * k
    return out


def pluck(m, dur, decay, seed):
    """弦をはじく音(Karplus-Strong)。decay 秒で -60 dB。dur 秒の後は 0.05 秒で消す。"""
    period = RATE / hz(m)
    size = max(2, int(period))
    rng = random.Random(seed)
    line = [rng.random() * 2 - 1 for _ in range(size)]
    mean = sum(line) / size
    line = [x - mean for x in line]
    g = 0.001 ** (period / (decay * RATE))
    n = int((dur + 0.05) * RATE)
    out = [0.0] * n
    idx, prev = 0, 0.0
    for i in range(n):
        x = line[idx]
        out[i] = x
        line[idx] = g * 0.5 * (x + prev)
        prev = x
        idx = (idx + 1) % size
    r = int(0.05 * RATE)
    for i in range(n - r, n):
        out[i] *= (n - i) / r
    return out


def kick(seed):
    n = int(0.3 * RATE)
    out, ph = [0.0] * n, 0.0
    for i in range(n):
        t = i / RATE
        ph += TAU * (45 + 75 * math.exp(-t * 30)) / RATE
        out[i] = math.sin(ph) * math.exp(-t * 9)
    return out


def noise_hit(seed, dur, decay, bright):
    """ノイズの打音。bright が大きいほど高い所だけ(高域を残す 1 次のフィルター)。"""
    rng = random.Random(seed)
    n = int(dur * RATE)
    out, low = [0.0] * n, 0.0
    for i in range(n):
        x = rng.random() * 2 - 1
        low += (x - low) * (1.0 - bright)
        out[i] = (x - low) * math.exp(-decay * i / RATE)
    return out


def echo(buf, delay, fb, wet):
    """1 本の遅れの響き(繰り返しの頭へも回す)。"""
    n, d = len(buf), int(delay * RATE)
    out = buf[:]
    tail = [0.0] * n
    for _ in range(2):  # 2 周回して、尻の響きを頭へ回す
        for i in range(n):
            tail[i] = buf[(i - d) % n] + tail[(i - d) % n] * fb
    return [a + b * wet for a, b in zip(out, tail)]


# ---- 曲 ---------------------------------------------------------------------------------------------

def song(bpm, bars, chords, bass_pat, melody, voice, drums, seed, swing=0.0, keys_pat=None, swell=0.0):
    """chords は小節ごとの [根音, 3 和音...]、bass_pat は 1 小節の 8 分の並び(根音からの半音、None は休み)、
    melody は [(拍, 長さ, 音)]、voice は旋律の音色、drums は 16 分の文字列 3 本(k: 大太鼓・s: 小太鼓・h: 刻み)。最後の小節は 3 拍目で切る。"""
    beat = 60.0 / bpm
    n = int(round(bars * 4 * beat * RATE))
    out = [0.0] * n
    rng = random.Random(seed)
    end_beat = bars * 4 - 1.0  # 最後の 1 拍は鳴らさない(繰り返しの前の息つぎ)

    def at(b):
        sw = swing * beat * 0.5 if (b * 2) % 2 == 1 else 0.0
        return int((b * beat + sw) * RATE)

    pad = (1.0, 0.45, 0.25, 0.12, 0.08, 0.05)
    for bar, ch in enumerate(chords):
        b0 = bar * 4
        if b0 >= end_beat:
            break
        length = min(4.0, end_beat - b0) * beat
        for m in ch[1:]:
            put(out, osc(pad, m, length, 0.25, 0.4, cents=(-6, 6)), at(b0), 0.11)
        for k, step in enumerate(bass_pat):
            b = b0 + k * 0.5
            if step is not None and b < end_beat:
                put(out, pluck(ch[0] + step, beat * 0.45, 0.6, rng.randrange(99)), at(b), 0.32)
        for k, hit in enumerate(keys_pat or ""):
            b = b0 + k * 0.5
            if hit == "x" and b < end_beat:
                for m in ch[1:]:
                    put(out, osc((1.0, 0.5, 0.1), m + 12, beat * 0.3, 0.005, 0.15, decay=6.0), at(b), 0.06)
    for b, length, m in melody:
        if b < end_beat:
            put(out, osc(voice, m, min(length, end_beat - b) * beat * 0.92, 0.02, 0.12, decay=0.6, vib=0.004), at(b), 0.2)
    k, s, h = drums
    kicks = kick(1)
    snares = [noise_hit(10 + i, 0.18, 22, 0.55) for i in range(3)]
    hats = [noise_hit(20 + i, 0.05, 70, 0.88) for i in range(4)]
    for bar in range(bars):
        for i in range(16):
            b = bar * 4 + i * 0.25
            if b >= end_beat:
                continue
            if k[i] == "k":
                put(out, kicks, at(b), 0.5)
            if s[i] == "s":
                put(out, snares[rng.randrange(3)], at(b), 0.22)
            if h[i] == "h":
                put(out, hats[rng.randrange(4)], at(b), 0.09 * rng.uniform(0.7, 1.0))
    if swell:  # 港の波: ゆっくり大きくなって引く低いノイズ(1 周で 2 回)
        w = noise_hit(99, n / RATE, 0.0, 0.0)
        low = 0.0
        for i in range(n):
            low += (w[i] - low) * 0.02
            out[i] += low * swell * (0.5 - 0.5 * math.cos(TAU * 2 * i / n))
    return echo(out, beat * 0.75, 0.3, 0.25)


def park():
    """公園: 120 BPM・ハ長調・16 小節(32 秒)。明るい撥弦の低音と口笛のような旋律、軽い刻み。"""
    C, F, G, Am = [36, 60, 64, 67], [41, 60, 65, 69], [43, 59, 62, 67], [45, 60, 64, 69]
    chords = [C, F, G, C, Am, F, G, G] * 2
    mel = []
    phrase = [(0, 1, 76), (1, 0.5, 74), (1.5, 0.5, 72), (2, 2, 74), (4, 1, 72), (5, 1, 69), (6, 2, 72), (8, 1, 74), (9, 1, 76),
              (10, 1, 79), (11, 1, 76), (12, 3, 74)]
    for rep in range(4):
        mel += [(rep * 16 + b, l, m + (0 if rep % 2 == 0 else -5)) for b, l, m in phrase]  # 2 回目と 4 回目は 4 度下で答える
    return song(120, 16, chords, [0, None, 7, None, 12, None, 7, None], mel, (1.0, 0.08, 0.02), (
        "k.......k.......", "....s.......s...", "..h...h...h...h."), seed=1, keys_pat="..x...x.")


def town():
    """住宅街: 100 BPM・ヘ長調・12 小節(28.8 秒)。はねる 8 分、のんびりした鍵盤と歩く低音。"""
    F, Dm, Bb, C = [41, 65, 69, 72], [38, 62, 65, 69], [46, 62, 65, 70], [36, 64, 67, 70]
    chords = [F, Dm, Bb, C, F, Dm, Bb, C, Dm, Bb, C, F]
    mel = [(0, 1.5, 72), (1.5, 0.5, 74), (2, 2, 77), (4, 1, 74), (5, 1, 72), (6, 2, 69), (8, 1.5, 70), (9.5, 0.5, 72), (10, 2, 74),
           (12, 3, 72), (16, 1.5, 72), (17.5, 0.5, 74), (18, 2, 77), (20, 1, 79), (21, 1, 77), (22, 2, 74), (24, 2, 74), (26, 2, 72),
           (28, 4, 72), (32, 1, 74), (33, 1, 77), (34, 2, 81), (36, 1, 79), (37, 1, 77), (38, 2, 76), (40, 2, 77), (42, 1, 76)]
    return song(100, 12, chords, [0, None, 4, None, 7, None, 9, None], mel, (1.0, 0.5, 0.2, 0.1), (
        "k.....k...k.....", "....s.......s...", "h.h.h.h.h.h.h.h."), seed=2, swing=0.33, keys_pat=".x.x.x.x")


def harbor():
    """港: 88 BPM・ニ短調(ドリア)・12 小節(32.7 秒)。手風琴のような旋律と低い持続、波のうねり。"""
    Dm, G, C, Am = [38, 62, 65, 69], [43, 62, 67, 71], [36, 60, 64, 67], [45, 60, 64, 69]
    chords = [Dm, Dm, G, G, Dm, C, Am, Dm, Dm, G, C, Dm]
    mel = [(0, 2, 74), (2, 1, 76), (3, 1, 77), (4, 3, 76), (7, 1, 74), (8, 2, 71), (10, 2, 74), (12, 4, 74),
           (16, 2, 77), (18, 1, 76), (19, 1, 74), (20, 2, 72), (22, 2, 76), (24, 3, 72), (27, 1, 71), (28, 4, 74),
           (32, 2, 74), (34, 2, 79), (36, 2, 77), (38, 2, 76), (40, 3, 72), (43, 1, 74)]
    return song(88, 12, chords, [0, None, None, None, 7, None, None, None], mel, (1.0, 0.7, 0.5, 0.35, 0.2, 0.1), (
        "k.......k.......", "........s.......", "h...h...h...h..."), seed=3, swell=0.35)


def city():
    """都心: 132 BPM・イ短調・16 小節(29.1 秒)。四つ打ちと裏の小太鼓、8 分の低音、尖った和音の刻み。"""
    Am, F, C, G = [33, 60, 64, 69], [29, 60, 65, 69], [36, 60, 64, 67], [31, 59, 62, 67]
    chords = [Am, Am, F, G, Am, Am, F, G, F, G, Am, Am, F, G, C, G]
    riff = [(0, 0.5, 76), (0.5, 0.5, 72), (1, 0.5, 69), (1.5, 0.5, 72), (2, 1, 76), (3, 1, 79), (4, 1.5, 77), (5.5, 0.5, 76),
            (6, 2, 72)]
    mel = []
    for rep in range(8):
        if rep not in (3, 7):
            mel += [(rep * 8 + b, l, m) for b, l, m in riff]
    return song(132, 16, chords, [0, 0, 12, 0, 0, 0, 12, 0], mel, (1.0, 0.0, 0.33, 0.0, 0.2, 0.0, 0.14), (
        "k...k...k...k...", "....s.......s...", "..h...h...h...hh"), seed=4, keys_pat="x..x..x.")


def title():
    """タイトルとメニュー: 108 BPM・ト長調・12 小節(26.7 秒)。風のうねりの上に、ゆったりした鍵盤の和音と、高く舞い上がる旋律。
    太鼓は大太鼓と刻みだけで軽く(メニューを選ぶ間に聞き流せる)。"""
    G, Em, C, D = [43, 59, 62, 67], [40, 59, 64, 67], [36, 60, 64, 67], [38, 62, 66, 69]
    chords = [G, Em, C, D, G, Em, C, D, C, D, Em, G]
    mel = [(0, 1.5, 74), (1.5, 0.5, 76), (2, 2, 79), (4, 1, 78), (5, 1, 76), (6, 2, 74), (8, 1.5, 72), (9.5, 0.5, 74), (10, 2, 76),
           (12, 3, 74), (16, 1.5, 74), (17.5, 0.5, 76), (18, 2, 79), (20, 1, 81), (21, 1, 79), (22, 2, 76), (24, 2, 76), (26, 2, 78),
           (28, 4, 79), (32, 1, 76), (33, 1, 79), (34, 2, 84), (36, 1, 83), (37, 1, 81), (38, 2, 78), (40, 2, 79), (42, 1, 74)]
    return song(108, 12, chords, [0, None, None, 7, None, None, 12, None], mel, (1.0, 0.3, 0.12, 0.05), (
        "k.......k.......", "................", "..h...h...h...h."), seed=5, keys_pat="x...x...", swell=0.3)


# (名前, 区域, 作り方)。名前は audio/bgm.gd の TRACKS と同じ。区域 0 はタイトルとメニュー
TRACKS = [("title", 0, title), ("park", 1, park), ("town", 2, town), ("harbor", 3, harbor), ("city", 4, city)]


def finish(buf):
    """頭と尻を EDGE 秒で 0 へ寄せ、最大振幅を PEAK_DB に合わせて 16bit にする。"""
    n, e = len(buf), int(EDGE * RATE)
    for i in range(e):
        buf[i] *= i / e
        buf[n - 1 - i] *= i / e
    scale = 10 ** (PEAK_DB / 20) * 32767 / max(abs(s) for s in buf)
    return struct.pack("<%dh" % n, *(round(s * scale) for s in buf))


def main():
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    force = "--force" in sys.argv
    OUT.mkdir(parents=True, exist_ok=True)
    for name, area, make in TRACKS:
        path = OUT / (name + ".wav")
        if path.exists() and not force:
            continue
        data = finish(make())
        with wave.open(str(path), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(data)
        print("%-7s 区域 %d  %.2f 秒  %d バイト" % (name, area, len(data) / 2 / RATE, path.stat().st_size))
    print("BGM_OK")


if __name__ == "__main__":
    main()
