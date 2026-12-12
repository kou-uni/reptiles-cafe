#!/usr/bin/env python3
"""効果音を、ゼロから合成して Resources/Sound/ に書き出す。

外の音源は使わない（標準ライブラリだけ：wave / struct / math / random）。
雑音の種は音ごとに固定なので、何度回しても同じバイト列になる。

使い方（app/ で）:
  python3 -I tools/make-sfx.py

音の方針: 温かい・かわいい・カフェ。マリンバ／カリンバのはじき、木の音、柔らかい鈴、泡の「ぽちゃ」。
8bit の矩形波とエラーのブザーは使わない。
- 加算合成（倍音ごとに指数で減衰）＋ピッチの滑り＋一次ローパス／状態変数フィルタを通した雑音
- どのファイルも 3ms で立ち上げ、終わりは余弦で 0 に落とす（クリックを出さない）
- ピークは −3 dBFS にそろえる。音どうしの音量差はアプリ側（Sources/Design/Sfx.swift の level）で付ける
- 書いたあと、ディスクから読み戻して長さ・ピーク・端の値を確かめる（だめなら終了コード 1）
"""
import math
import os
import random
import struct
import sys
import wave

SR = 44100
PEAK_DBFS = -3.0
TWO_PI = 2.0 * math.pi
MAX_PARTIAL_HZ = 12000.0  # これより上の倍音は捨てる（耳に痛い・小さなスピーカーで濁る）

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.normpath(os.path.join(HERE, "..", "Resources", "Sound"))

rng = random.Random(0)  # 音ごとに main() で種を入れ直す

NOTE_INDEX = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5,
              "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def hz(name):
    """"C5" → 523.25 Hz（A4 = 440）"""
    midi = 12 * (int(name[-1]) + 1) + NOTE_INDEX[name[:-1]]
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


# ---------------------------------------------------------------- 部品

def blank(seconds):
    return [0.0] * int(round(seconds * SR))


def mix(dst, src, at=0.0, gain=1.0):
    """src を dst の at 秒目から足す（はみ出た分は捨てる）"""
    i0 = int(round(at * SR))
    for k in range(max(0, min(len(src), len(dst) - i0))):
        dst[i0 + k] += src[k] * gain
    return dst


def shape(x, env):
    """t（秒）→ 振幅 の包絡を掛ける"""
    return [v * env(k / SR) for k, v in enumerate(x)]


def partials(f, seconds, spec, glide=None, attack=0.002):
    """倍音の束。spec = [(倍率, 振幅, 減衰の時定数[秒])]。glide(t) は周波数に掛ける倍率（滑り・ビブラート）"""
    n = int(round(seconds * SR))
    out = [0.0] * n
    mult = [glide(k / SR) for k in range(n)] if glide else None
    top = max(mult) if mult else 1.0
    att = max(1, int(attack * SR))
    for ratio, amp, tau in spec:
        if f * ratio * top > MAX_PARTIAL_HZ:
            continue
        step = TWO_PI * f * ratio / SR
        decay = math.exp(-1.0 / (tau * SR))
        env, ph = amp, 0.0
        for k in range(n):
            out[k] += (env if k >= att else env * k / att) * math.sin(ph)
            ph += step * mult[k] if mult else step
            env *= decay
    return out


def noise(seconds):
    return [rng.uniform(-1.0, 1.0) for _ in range(int(round(seconds * SR)))]


def lowpass(x, fc):
    """一次ローパス"""
    a = 1.0 - math.exp(-TWO_PI * fc / SR)
    y, out = 0.0, []
    for v in x:
        y += a * (v - y)
        out.append(y)
    return out


def highpass(x, fc):
    return [v - l for v, l in zip(x, lowpass(x, fc))]


def bandpass(x, fc, q=1.0):
    """状態変数フィルタ（Chamberlin）の帯域出力。fc は Hz か、t → Hz の関数（掃引できる）"""
    low = band = 0.0
    damp = 1.0 / q
    out = []
    for k, v in enumerate(x):
        c = fc(k / SR) if callable(fc) else fc
        g = 2.0 * math.sin(math.pi * min(c, SR / 6.0) / SR)
        low += g * band
        high = v - low - damp * band
        band += g * high
        out.append(band)
    return out


def decay_env(tau, attack=0.001):
    return lambda t: min(1.0, t / attack) * math.exp(-t / tau)


# ---------------------------------------------------------------- 楽器

def mallet(seconds=0.015, fc=3000.0, tau=0.003):
    """ばちが当たる瞬間の、柔らかい「こつ」"""
    return shape(lowpass(noise(seconds), fc), decay_env(tau, 0.0005))


def marimba(f, tau=0.3, seconds=None):
    """マリンバ: 基音＋板の鳴り（約4倍・約9倍）がすぐ消える＋ばちの音"""
    seconds = seconds or min(1.6, tau * 5)
    body = partials(f, seconds, [(1.0, 1.0, tau), (3.93, 0.20, tau * 0.18), (9.2, 0.05, tau * 0.07)],
                    attack=0.0015)
    return mix(body, mallet(fc=min(4000.0, f * 4)), gain=0.10)


def kalimba(f, tau=0.3, seconds=None, glide=None, attack=0.001):
    """カリンバ: 基音＋かすかな2倍＋約5.9倍の金属の「ちん」が先に消える"""
    seconds = seconds or min(1.6, tau * 5)
    return partials(f, seconds, [(1.0, 1.0, tau), (2.0, 0.10, tau * 0.5),
                                 (5.92, 0.16, tau * 0.09), (8.8, 0.04, tau * 0.05)],
                    glide=glide, attack=attack)


def bell(f, tau=0.4, seconds=None, bright=1.0):
    """柔らかい鈴（グロッケン寄り）: 1・2.76・5.40・8.93 倍。少しずらした基音でゆらぎを出す"""
    seconds = seconds or min(2.0, tau * 5)
    return partials(f, seconds, [(1.0, 1.0, tau), (1.0035, 0.35, tau * 0.9),
                                 (2.76, 0.30 * bright, tau * 0.45), (5.40, 0.12 * bright, tau * 0.25),
                                 (8.93, 0.05 * bright, tau * 0.15)], attack=0.0008)


def woodblock(f, tau=0.05):
    """ウッドブロック: 打った瞬間だけ少し高く、すぐ落ち着く。倍音は約2.4倍"""
    body = partials(f, tau * 6, [(1.0, 1.0, tau), (2.43, 0.30, tau * 0.35), (4.1, 0.08, tau * 0.2)],
                    glide=lambda t: 1.0 + 0.10 * math.exp(-t / 0.006), attack=0.0008)
    return mix(body, mallet(0.01, fc=5000.0, tau=0.0015), gain=0.25)


# ---------------------------------------------------------------- 音

def sfx_tap():
    # 木の「ぽこ」。打った瞬間 945Hz → 700Hz に落ちる。約 45ms
    out = blank(0.045)
    mix(out, partials(700.0, 0.045, [(1.0, 1.0, 0.009), (2.3, 0.35, 0.004)],
                      glide=lambda t: 1.0 + 0.35 * math.exp(-t / 0.004), attack=0.0005))
    mix(out, mallet(0.01, fc=3500.0, tau=0.0015), gain=0.3)
    return out


def sfx_feed():
    # もぐもぐ: マリンバ2音が上がる（G5 → C6）＋小さなきらきらの鈴
    out = blank(0.52)
    mix(out, marimba(hz("G5"), tau=0.10), 0.0, 0.9)
    mix(out, marimba(hz("C6"), tau=0.14), 0.085, 1.0)
    mix(out, bell(hz("E7"), tau=0.12, bright=0.6), 0.17, 0.28)
    mix(out, bell(hz("G7"), tau=0.10, bright=0.4), 0.215, 0.18)
    return out


def sfx_poop():
    # ぽちゃん: 600 → 150Hz に落ちるサイン（泡）＋あとから小さな泡＋ちいさなチャイム
    out = blank(0.5)
    mix(out, partials(150.0, 0.25, [(1.0, 1.0, 0.06), (2.0, 0.25, 0.03)],
                      glide=lambda t: 1.0 + 3.0 * math.exp(-t / 0.03), attack=0.003))
    mix(out, partials(300.0, 0.12, [(1.0, 1.0, 0.025)],
                      glide=lambda t: 1.0 + 2.0 * math.exp(-t / 0.015), attack=0.002), 0.075, 0.35)
    mix(out, bell(hz("C7"), tau=0.14, bright=0.5), 0.15, 0.30)
    mix(out, bell(hz("E7"), tau=0.12, bright=0.4), 0.19, 0.18)
    return out


def sfx_loose():
    # ゆらゆら下がる「ぼよ〜ん」: 一瞬持ち上がってから、ビブラートしながら下降。やさしく、少し心配そう
    dur = 0.58

    def glide(t):
        scoop = 1.0 - 0.15 * math.exp(-t / 0.02)          # 出だしの「ぼ」
        fall = 0.55 ** (t / 0.45)                          # 約 1オクターブ弱 下がる
        vib = 1.0 + 0.03 * min(1.0, t / 0.12) * math.sin(TWO_PI * 6.0 * t)
        return scoop * fall * vib

    out = blank(dur)
    mix(out, partials(520.0, dur, [(1.0, 1.0, 0.22), (2.0, 0.16, 0.12), (3.0, 0.05, 0.08)],
                      glide=glide, attack=0.012))
    return out


def sfx_refuse():
    # 「ううん」: 木の音が2つ下がる（A5 → E5）。エラーではなく、やんわり断る
    out = blank(0.36)
    mix(out, woodblock(hz("A5"), tau=0.045), 0.0, 0.85)
    mix(out, woodblock(hz("E5"), tau=0.06), 0.13, 1.0)
    return out


def sfx_swipe():
    # ふわっ: 帯域を上へ掃く空気の音（700 → 2800Hz）。180ms
    dur = 0.18
    peak_at = 0.35 * dur

    def env(t):
        if t < peak_at:
            return (t / peak_at) ** 1.5
        return max(0.0, (dur - t) / (dur - peak_at)) ** 2

    air = bandpass(noise(dur), lambda t: 700.0 * 4.0 ** (t / dur), q=1.4)
    hiss = highpass(noise(dur), 4000.0)
    out = [a + 0.15 * h for a, h in zip(air, hiss)]
    return lowpass(shape(out, env), 7000.0)


def sfx_open():
    # 札をめくる「ぱらっ」（雑音が2回）＋上がるはじき（G5 あたり → C6）
    out = blank(0.42)

    def flip(t):
        second = 0.0
        if t >= 0.022:
            second = 0.7 * min(1.0, (t - 0.022) / 0.001) * math.exp(-(t - 0.022) / 0.009)
        return math.exp(-t / 0.007) + second

    mix(out, shape(bandpass(noise(0.07), 2600.0, q=1.2), flip), 0.0, 0.5)
    mix(out, kalimba(hz("C6"), tau=0.16, glide=lambda t: 1.0 - 0.25 * math.exp(-t / 0.03)), 0.03, 1.0)
    return out


def sfx_close():
    # 下がるはじき（G5 → 4度下）＋ごく小さな紙の音
    out = blank(0.36)
    mix(out, kalimba(hz("G5"), tau=0.13, glide=lambda t: 0.75 + 0.25 * math.exp(-t / 0.045)))
    mix(out, shape(bandpass(noise(0.03), 1800.0, q=1.0), decay_env(0.006)), 0.0, 0.25)
    return out


def sfx_tab():
    # 小さな「こつ」＋カリンバ1音（E6）
    out = blank(0.32)
    mix(out, partials(2400.0, 0.02, [(1.0, 1.0, 0.003), (1.6, 0.4, 0.002)], attack=0.0003), 0.0, 0.45)
    mix(out, mallet(0.01, fc=6000.0, tau=0.001), 0.0, 0.2)
    mix(out, kalimba(hz("E6"), tau=0.12), 0.012, 1.0)
    return out


def sfx_undo():
    # 巻き戻し「きゅるるっ」: 340 → 1030Hz に上がる掃引に、だんだん速くなる小刻みな揺れ（18 → 40Hz）
    dur = 0.26
    sweep = 0.22
    body = partials(340.0, dur, [(1.0, 1.0, 10.0), (2.0, 0.22, 10.0)],
                    glide=lambda t: 2.0 ** (1.6 * min(t, sweep) / sweep), attack=0.006)

    def env(t):
        flutter = 0.6 + 0.4 * math.cos(TWO_PI * (18.0 * t + 11.0 * t * t / dur))
        return flutter * min(1.0, (dur - t) / 0.07)

    return shape(body, env)


def sfx_star():
    # 明るい「ちーん」: 鈴（A6）に5度上（E7）を薄く重ねる
    out = blank(0.6)
    mix(out, bell(hz("A6"), tau=0.28), 0.0, 1.0)
    mix(out, bell(hz("E7"), tau=0.16, bright=0.5), 0.0, 0.3)
    mix(out, mallet(0.008, fc=8000.0, tau=0.001), 0.0, 0.08)
    return out


def sfx_celebrate():
    # せり上がるアルペジオ（C5 → C7）＋下でふくらむ和音＋高いシマー。0.9秒（お披露目が始まる合図）
    dur = 0.9
    out = blank(dur)
    notes = ["C5", "E5", "G5", "C6", "E6", "G6", "C7"]
    for i, name in enumerate(notes):
        g = 0.45 + 0.55 * i / (len(notes) - 1)
        mix(out, kalimba(hz(name), tau=0.18 + 0.015 * i), 0.065 * i, g * 0.8)
        mix(out, marimba(hz(name), tau=0.12), 0.065 * i, g * 0.35)
    mix(out, bell(hz("G7"), tau=0.2, bright=0.5), 0.065 * 6, 0.3)

    pad = blank(dur)
    for name, a in (("C4", 1.0), ("G4", 0.7), ("E5", 0.4)):
        mix(pad, partials(hz(name), dur, [(1.0, a, 100.0), (2.0, a * 0.15, 100.0)]))
    swell = 0.5
    mix(out, shape(pad, lambda t: math.sin(0.5 * math.pi * min(1.0, t / swell)) ** 2
                   * (1.0 if t < swell else math.exp(-(t - swell) / 0.15))), 0.0, 0.25)

    shimmer = bandpass(noise(dur), lambda t: 5000.0 + 2000.0 * t / dur, q=2.0)
    mix(out, shape(shimmer, lambda t: (t / swell) ** 2 if t < swell else math.exp(-(t - swell) / 0.12)),
        0.0, 0.08)
    return out


def sfx_fanfare():
    # ファンファーレ: 長3和音を駆け上がる（マリンバ＋1オクターブ上のカリンバ）
    # → 「じゃーん」の和音をマリンバのロールで鳴らし続ける＋鈴が4つ上がる＋きらきら。2秒
    dur = 2.0
    out = blank(dur)
    for i, name in enumerate(["C5", "E5", "G5", "C6"]):
        t = 0.11 * i
        mix(out, marimba(hz(name), tau=0.2), t, 0.8)
        mix(out, kalimba(hz(name) * 2, tau=0.15), t, 0.25)

    land = 0.46
    hand_a, hand_b = ["C5", "G5", "E6"], ["E5", "C6"]   # ロールは左右の手で交互に打つ
    for j in range(12):
        t = land + 0.065 * j + (rng.uniform(-0.006, 0.006) if j else 0.0)
        g = 0.55 * math.exp(-j / 6.0)
        chord = hand_a + hand_b if j == 0 else (hand_a if j % 2 == 0 else hand_b)
        for i, name in enumerate(chord):
            mix(out, marimba(hz(name), tau=0.16), t + 0.006 * i, g)

    for i, (name, g) in enumerate((("C7", 0.5), ("E7", 0.4), ("G7", 0.35), ("C8", 0.28))):
        mix(out, bell(hz(name), tau=0.35, bright=0.6), land + 0.12 * i, g)

    sparkle = ["C7", "D7", "E7", "G7", "A7", "C8"]
    for k in range(16):
        t = 0.65 + 1.1 * k / 16 + rng.uniform(0.0, 0.05)
        g = 0.22 - 0.16 * k / 15
        mix(out, bell(hz(rng.choice(sparkle)), tau=rng.uniform(0.08, 0.12), bright=0.3), t, g)

    pad = blank(dur - land)
    for name, a in (("C4", 1.0), ("G4", 0.7), ("C5", 0.5), ("E5", 0.35)):
        mix(pad, partials(hz(name), dur - land, [(1.0, a, 100.0), (2.0, a * 0.12, 100.0)]))
    mix(out, shape(pad, lambda t: min(1.0, t / 0.15) * math.exp(-t / 0.6)), land, 0.18)

    shimmer = bandpass(noise(dur - land), 6500.0, q=2.0)
    mix(out, shape(shimmer, lambda t: min(1.0, t / 0.25) * math.exp(-t / 0.45)), land, 0.06)
    return out


def sfx_alert():
    # やわらかい2音のチャイム（E6 → C6）。「寒い／暑いよ」とそっと知らせる。ブザーにしない
    out = blank(0.6)
    mix(out, bell(hz("E6"), tau=0.2, bright=0.45), 0.0, 0.9)
    mix(out, kalimba(hz("E6"), tau=0.12), 0.0, 0.2)
    mix(out, bell(hz("C6"), tau=0.2, bright=0.45), 0.18, 1.0)
    mix(out, kalimba(hz("C6"), tau=0.14), 0.18, 0.2)
    return out


def sfx_away():
    # 子守歌のように3音下がる（G5 → E5 → C5）。オルゴール寄りの柔らかい立ち上がり、最後は少し揺れる
    out = blank(0.6)
    for i, name in enumerate(["G5", "E5", "C5"]):
        last = i == 2
        glide = (lambda t: 1.0 + 0.008 * min(1.0, t / 0.1) * math.sin(TWO_PI * 5.0 * t)) if last else None
        mix(out, kalimba(hz(name), tau=0.18 if last else 0.16, glide=glide, attack=0.004),
            0.13 * i, 1.0 if last else 0.85)
        mix(out, bell(hz(name) * 2, tau=0.1, bright=0.3), 0.13 * i, 0.12)
    return out


def sfx_home():
    # 3音上がって迎える（C5 → E5 → G5）。マリンバ＋最後に小さな鈴
    out = blank(0.6)
    for i, name in enumerate(["C5", "E5", "G5"]):
        mix(out, marimba(hz(name), tau=0.14 + 0.02 * i), 0.11 * i, 0.85 + 0.075 * i)
        mix(out, kalimba(hz(name) * 2, tau=0.1), 0.11 * i, 0.18)
    mix(out, bell(hz("G6"), tau=0.16, bright=0.5), 0.22, 0.3)
    return out


# 並びは Sources/Design/Sfx.swift の case と同じ。名前 = ファイル名 = rawValue
SOUNDS = [
    ("tap", sfx_tap), ("feed", sfx_feed), ("poop", sfx_poop), ("loose", sfx_loose),
    ("refuse", sfx_refuse), ("swipe", sfx_swipe), ("open", sfx_open), ("close", sfx_close),
    ("tab", sfx_tab), ("undo", sfx_undo), ("star", sfx_star), ("celebrate", sfx_celebrate),
    ("fanfare", sfx_fanfare), ("alert", sfx_alert), ("away", sfx_away), ("home", sfx_home),
]
MAX_SECONDS = {"celebrate": 1.0, "fanfare": 2.1}  # それ以外は 0.6 秒まで


# ---------------------------------------------------------------- 仕上げ・書き出し・確かめ

def finish(x):
    """3ms の立ち上げ、終わりは余弦で 0 へ（長さの 20%、8〜150ms）、ピークを −3 dBFS に"""
    n = len(x)
    fade_in = int(0.003 * SR)
    fade_out = int(min(0.15, max(0.008, 0.2 * n / SR)) * SR)
    for k in range(fade_in):
        x[k] *= 0.5 - 0.5 * math.cos(math.pi * k / fade_in)
    for k in range(fade_out):
        x[n - 1 - k] *= 0.5 - 0.5 * math.cos(math.pi * k / fade_out)
    peak = max(abs(v) for v in x) or 1.0
    gain = 10.0 ** (PEAK_DBFS / 20.0) / peak
    return [v * gain for v in x]


def write_wav(path, x):
    ints = [max(-32768, min(32767, int(round(v * 32767.0)))) for v in x]
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(struct.pack("<%dh" % len(ints), *ints))


def inspect(path):
    """ディスクから読み戻す: (形式が合っているか, 秒, ピーク dBFS, 振り切れた数, 最初と最後の値)"""
    with wave.open(path, "rb") as w:
        fmt_ok = (w.getnchannels(), w.getsampwidth(), w.getframerate()) == (1, 2, SR)
        n = w.getnframes()
        data = struct.unpack("<%dh" % n, w.readframes(n))
    peak = max(abs(v) for v in data)
    clipped = sum(1 for v in data if v >= 32767 or v <= -32768)
    return fmt_ok, n / SR, 20.0 * math.log10(peak / 32768.0), clipped, (data[0], data[-1])


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, make in SOUNDS:
        rng.seed("sfx:" + name)
        write_wav(os.path.join(OUT_DIR, name + ".wav"), finish(make()))

    ok = True
    print("%-10s %8s %10s  %s" % ("name", "seconds", "peak dBFS", "check"))
    for name, _ in SOUNDS:
        fmt_ok, seconds, peak_db, clipped, edges = inspect(os.path.join(OUT_DIR, name + ".wav"))
        problems = []
        if not fmt_ok:
            problems.append("format")
        if clipped:
            problems.append("clipped x%d" % clipped)
        if not -3.5 <= peak_db <= -2.5:
            problems.append("peak")
        if max(abs(edges[0]), abs(edges[1])) > 16:
            problems.append("edge %s" % (edges,))
        if seconds > MAX_SECONDS.get(name, 0.6) + 1e-9:
            problems.append("too long")
        ok = ok and not problems
        print("%-10s %8.3f %10.2f  %s" % (name, seconds, peak_db, ", ".join(problems) or "ok"))
    print("->", OUT_DIR)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
