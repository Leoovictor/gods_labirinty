"""Sons do Labyrinth of the Gods, feitos só com síntese (numpy), no clima retrô da arte.
Gera ../../assets/audio/sfx_*.wav (efeitos) e music_*.wav (músicas em loop perfeito).
Uso: ~/lemo-opuscar/.venv/bin/python make_audio.py [sfx] [music]"""
import os, sys, wave
import numpy as np
from scipy.signal import lfilter

SR = 22050
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'audio')
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


# ----------------------------------------------------------------- blocos básicos

def t_(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, d=0.1, s=0.0, r=0.05, sus=None):
    """ADSR simples em amostras: ataque, queda até s, sustenta, solta."""
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    sus_n = max(0, n - a_n - d_n - r_n) if sus is None else int(sus * SR)
    e = np.concatenate([np.linspace(0, 1, max(1, a_n)), np.linspace(1, s, max(1, d_n)),
                        np.full(sus_n, s), np.linspace(s, 0, max(1, r_n))])
    return np.pad(e, (0, max(0, n - len(e))))[:n]


def osc(freq, d, kind='sine', duty=0.5):
    """freq pode ser número ou vetor (varredura)."""
    n = int(SR * d)
    f = np.full(n, freq, dtype=float) if np.isscalar(freq) else np.asarray(freq, float)[:n]
    ph = np.cumsum(f) / SR
    if kind == 'sine':
        return np.sin(2 * np.pi * ph)
    if kind == 'square':
        return np.where((ph % 1.0) < duty, 1.0, -1.0)
    if kind == 'saw':
        return 2.0 * (ph % 1.0) - 1.0
    if kind == 'tri':
        return 2.0 * np.abs(2.0 * (ph % 1.0) - 1.0) - 1.0
    raise ValueError(kind)


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def lowpass(x, cutoff):
    """Passa-baixa de 1 polo; cutoff pode variar no tempo."""
    if np.isscalar(cutoff):
        a0 = 1.0 - np.exp(-2 * np.pi * cutoff / SR)
        return lfilter([a0], [1.0, a0 - 1.0], x)
    c = np.asarray(cutoff, float)
    if len(c) < len(x):
        c = np.pad(c, (0, len(x) - len(c)), mode='edge')
    a = 1.0 - np.exp(-2 * np.pi * c / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def sweep(f0, f1, d, curve=1.0):
    k = np.linspace(0, 1, int(SR * d)) ** curve
    return f0 + (f1 - f0) * k


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def at(x, delay):
    return np.concatenate([np.zeros(int(delay * SR)), x])


def bitcrush(x, steps=24):
    return np.round(x * steps) / steps


def echo(x, delay=0.12, fb=0.35, taps=3):
    out = np.copy(x)
    for k in range(1, taps + 1):
        out = mix(out, at(x * fb ** k, delay * k))
    return out


def save(name, x, peak=0.85):
    x = np.asarray(x, float)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * peak
    # micro fade nas pontas (sem estalo)
    f = min(64, len(x) // 4)
    x[:f] *= np.linspace(0, 1, f)
    x[-f:] *= np.linspace(1, 0, f)
    data = (x * 32767).astype('<i2').tobytes()
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data)


# ----------------------------------------------------------------- efeitos

def sfx():
    S = {}
    # golpes: "fuuh" de lâmina (ruído filtrado em varredura)
    for i, (f0, f1, d) in enumerate([(900, 3200, 0.16), (1400, 2600, 0.15), (600, 2400, 0.24)]):
        n = noise(d)
        S[f'swing{i + 1}'] = highpass(lowpass(n, sweep(f0, f1, d, 0.6)), 300) * env(len(n), 0.02, d * 0.7, 0, d * 0.3)
    # acerto: baque grave + estalo
    d = 0.16
    S['hit'] = mix(osc(sweep(180, 60, d), d) * env(int(SR * d), 0.001, 0.14), lowpass(noise(0.05), 3000) * env(int(SR * .05), 0.001, 0.04) * 0.8)
    d = 0.3
    S['hit_heavy'] = mix(osc(sweep(140, 40, d), d) * env(int(SR * d), 0.001, 0.28) * 1.2,
                         lowpass(noise(0.12), 1800) * env(int(SR * .12), 0.001, 0.11), bitcrush(osc(sweep(400, 90, 0.1), 0.1, 'square') * env(int(SR * .1), 0.001, 0.09) * 0.4))
    S['crit'] = mix(S['hit'], at(osc(1760, 0.12, 'square', 0.25) * env(int(SR * .12), 0.001, 0.11) * 0.35, 0.02))
    # raio: estalos de ruído + chiado agudo descendo
    d = 0.42
    crack = noise(d) * (rng.uniform(0, 1, int(SR * d)) > 0.6) * env(int(SR * d), 0.001, 0.4)
    S['bolt'] = mix(highpass(crack, 1200) * 0.8, osc(sweep(2400, 300, d, 0.4), d, 'saw') * env(int(SR * d), 0.001, 0.35) * 0.35)
    d = 1.4
    S['thunder'] = mix(lowpass(noise(d), sweep(900, 120, d)) * env(int(SR * d), 0.005, 1.3) * 1.4, highpass(noise(0.15), 2000) * env(int(SR * .15), 0.001, 0.14) * 0.6)
    # movimento
    S['jump'] = osc(sweep(260, 720, 0.12, 0.7), 0.12, 'square', 0.25) * env(int(SR * .12), 0.002, 0.11) * 0.5
    S['land'] = mix(osc(sweep(120, 50, 0.1), 0.1) * env(int(SR * .1), 0.001, 0.09), lowpass(noise(0.08), 900) * env(int(SR * .08), 0.001, 0.07) * 0.7)
    d = 0.25
    S['dash'] = highpass(lowpass(noise(d), sweep(4000, 900, d)), 500) * env(int(SR * d), 0.01, 0.23)
    S['double_jump'] = mix(S['jump'], at(osc(sweep(400, 1100, 0.1), 0.1, 'square', 0.25) * env(int(SR * .1), 0.001, 0.09) * 0.4, 0.04), lowpass(noise(0.3), 700) * env(int(SR * .3), 0.001, 0.28) * 0.6)
    # parry / rebater: sino metálico (parciais inarmônicos)
    d = 0.7
    bell = sum(osc(f, d) * env(int(SR * d), 0.001, d / (k + 1)) / (k + 1) for k, f in enumerate([1320, 1980 * 1.03, 2640 * 1.07, 3960 * 1.11]))
    S['parry'] = mix(bell, highpass(noise(0.03), 3000) * 0.6)
    S['reflect'] = mix(bell * 0.7, osc(sweep(800, 2200, 0.18), 0.18, 'square', 0.3) * env(int(SR * .18), 0.001, 0.17) * 0.3)
    # dano / morte
    S['hurt'] = mix(osc(sweep(420, 120, 0.25), 0.25, 'square', 0.4) * env(int(SR * .25), 0.001, 0.24) * 0.6, lowpass(noise(0.1), 2500) * env(int(SR * .1), 0.001, 0.09) * 0.5)
    S['enemy_hurt'] = osc(sweep(300, 160, 0.09), 0.09, 'square', 0.3) * env(int(SR * .09), 0.001, 0.08) * 0.45
    d = 0.6
    S['enemy_die'] = mix(osc(sweep(380, 60, d, 0.6), d, 'saw') * env(int(SR * d), 0.001, 0.55) * 0.45, lowpass(noise(d), sweep(2000, 200, d)) * env(int(SR * d), 0.001, 0.5) * 0.6)
    S['body_fall'] = mix(osc(sweep(90, 40, 0.18), 0.18) * env(int(SR * .18), 0.001, 0.17), lowpass(noise(0.15), 600) * env(int(SR * .15), 0.001, 0.14) * 0.8)
    d = 1.2
    S['player_die'] = mix(osc(sweep(600, 50, d, 0.5), d, 'square', 0.5) * env(int(SR * d), 0.001, 1.1) * 0.5, lowpass(noise(d), sweep(5000, 100, d)) * env(int(SR * d), 0.001, 1.1) * 0.6)
    S['fall_pit'] = osc(sweep(900, 80, 0.8, 0.5), 0.8, 'tri') * env(int(SR * .8), 0.001, 0.78) * 0.7
    # objetos
    d = 0.45
    shards = mix(*[at(osc(rng.uniform(1800, 4200), 0.08) * env(int(SR * .08), 0.001, 0.07) * 0.3, rng.uniform(0.01, 0.3)) for _ in range(9)])
    S['break'] = mix(lowpass(noise(0.2), 1500) * env(int(SR * .2), 0.001, 0.19), shards)
    S['coin'] = mix(osc(1318, 0.07, 'square', 0.25) * env(int(SR * .07), 0.001, 0.06, 0.3) * 0.5, at(osc(1976, 0.22, 'square', 0.25) * env(int(SR * .22), 0.001, 0.2) * 0.5, 0.06))
    S['heal'] = mix(*[at(osc(f, 0.16, 'tri') * env(int(SR * .16), 0.003, 0.15) * 0.6, k * 0.07) for k, f in enumerate([523, 659, 784, 1046])])
    S['relic'] = echo(mix(*[at(osc(f, 0.3, 'square', 0.25) * env(int(SR * .3), 0.003, 0.28) * 0.4, k * 0.11) for k, f in enumerate([392, 523, 659, 784, 1046])]), 0.15, 0.3)
    S['special_ready'] = mix(*[at(osc(f, 0.12, 'tri') * env(int(SR * .12), 0.002, 0.11) * 0.6, k * 0.05) for k, f in enumerate([880, 1175, 1568])])
    d = 1.3
    S['special'] = mix(S['thunder'] * 0.8, osc(sweep(110, 440, 0.6), 0.6, 'saw') * env(int(SR * .6), 0.05, 0.55) * 0.4, at(S['bolt'], 0.3))
    # portal e cenário
    d = 1.2
    S['portal_open'] = lowpass(osc(sweep(80, 400, d) * (1 + 0.15 * np.sin(2 * np.pi * 9 * t_(d))), d, 'saw'), 1200) * env(int(SR * d), 0.3, 0.6, 0.4, 0.3) * 0.8
    S['portal_close'] = mix(lowpass(osc(sweep(500, 40, 0.8, 0.5), 0.8, 'saw'), 1500) * env(int(SR * .8), 0.001, 0.78), at(S['hit_heavy'], 0.6))
    d = 0.9
    S['gate'] = mix(osc(sweep(70, 35, d), d) * env(int(SR * d), 0.001, 0.85) * 1.3, lowpass(noise(0.4), 1200) * env(int(SR * .4), 0.001, 0.38),
                    sum(osc(f, 0.6) * env(int(SR * .6), 0.001, 0.55) * 0.12 for f in [311, 467, 701]))
    d = 1.6
    growl = osc(sweep(70, 55, d) * (1 + 0.08 * np.sin(2 * np.pi * 23 * t_(d))), d, 'saw')
    S['boss_roar'] = lowpass(mix(growl, noise(d) * 0.5), 700) * env(int(SR * d), 0.08, 0.9, 0.5, 0.6) * 1.3
    S['enemy_shot'] = osc(sweep(900, 500, 0.18), 0.18, 'square', 0.4) * env(int(SR * .18), 0.001, 0.17) * 0.35
    S['cage_open'] = echo(mix(*[at(osc(f, 0.5, 'tri') * env(int(SR * .5), 0.002, 0.48) * 0.6, k * 0.09) for k, f in enumerate([523, 659, 784, 1046, 1318])]), 0.18, 0.35)
    S['life_lost'] = mix(*[at(osc(f, 0.2, 'square', 0.5) * env(int(SR * .2), 0.002, 0.18) * 0.45, k * 0.14) for k, f in enumerate([494, 440, 349])])
    S['game_over'] = echo(mix(*[at(osc(f, 0.6, 'tri') * env(int(SR * .6), 0.01, 0.58) * 0.6, k * 0.32) for k, f in enumerate([392, 349, 311, 262])]), 0.25, 0.3)
    S['victory'] = echo(mix(*[at(osc(f, 0.35, 'square', 0.25) * env(int(SR * .35), 0.003, 0.33) * 0.4, k * 0.12) for k, f in enumerate([523, 659, 784, 1046, 784, 1046])]), 0.18, 0.3)
    # interface
    S['ui_move'] = osc(880, 0.04, 'square', 0.25) * env(int(SR * .04), 0.001, 0.035) * 0.35
    S['ui_confirm'] = mix(osc(660, 0.06, 'square', 0.25) * env(int(SR * .06), 0.001, 0.05) * 0.4, at(osc(990, 0.12, 'square', 0.25) * env(int(SR * .12), 0.001, 0.11) * 0.4, 0.05))
    S['ui_back'] = mix(osc(660, 0.06, 'square', 0.25) * env(int(SR * .06), 0.001, 0.05) * 0.4, at(osc(440, 0.1, 'square', 0.25) * env(int(SR * .1), 0.001, 0.09) * 0.4, 0.05))
    S['text'] = osc(1200, 0.025, 'square', 0.3) * env(int(SR * .025), 0.001, 0.02) * 0.25
    S['step'] = lowpass(noise(0.05), 800) * env(int(SR * .05), 0.001, 0.045) * 0.6
    S['burn'] = highpass(lowpass(noise(0.3), 2500), 400) * env(int(SR * .3), 0.02, 0.27) * 0.6
    peaks = {'text': 0.4, 'ui_move': 0.45, 'step': 0.35, 'enemy_hurt': 0.55, 'swing1': 0.6, 'swing2': 0.6, 'coin': 0.6}
    for k, v in S.items():
        save('sfx_' + k, v, peaks.get(k, 0.85))
    print(len(S), 'efeitos')


# ----------------------------------------------------------------- música

NOTE = {n: i for i, n in enumerate(['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'])}


def hz(name):
    """'A4', 'D#3'..."""
    n, o = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTE[n] + 12 * (o - 4) - 9) / 12)


def place(buf, x, start):
    i = int(start * SR)
    end = min(len(buf), i + len(x))
    if i < len(buf):
        buf[i:end] += x[:end - i]
        if i + len(x) > len(buf):        # passa do fim: volta para o começo (loop perfeito)
            rest = x[end - i:]
            buf[:len(rest)] += rest


def lead(f, d, kind='square', duty=0.25, vib=True):
    t = t_(d)
    fv = f * (1 + (0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - 0.12) * 6, 0, 1) if vib else 0))
    return osc(fv, d, kind, duty) * env(int(SR * d), 0.01, 0.12, 0.6, min(0.08, d * 0.3))


def bass(f, d):
    return lowpass(osc(f, d, 'tri') * 0.9 + osc(f, d, 'square', 0.5) * 0.15, 900) * env(int(SR * d), 0.005, 0.1, 0.7, 0.04)


def pad(freqs, d):
    x = sum(osc(f * (1 + dt), d, 'saw') for f in freqs for dt in (-0.004, 0.004))
    return lowpass(x, 1100) * env(int(SR * d), d * 0.25, 0.2, 0.8, d * 0.3) / (2 * len(freqs))


def kick():
    return osc(sweep(150, 45, 0.18, 0.5), 0.18) * env(int(SR * .18), 0.001, 0.17)


def snare():
    return mix(highpass(noise(0.16), 1500) * env(int(SR * .16), 0.001, 0.15) * 0.7, osc(200, 0.08, 'tri') * env(int(SR * .08), 0.001, 0.07) * 0.4)


def hat(open_=False):
    d = 0.18 if open_ else 0.04
    return highpass(noise(d), 6000) * env(int(SR * d), 0.001, d * 0.9) * 0.35


def atabaque(f=140, slap=False):
    """Tambor de mão: tom com queda de afinação + pele (ruído)."""
    d = 0.22 if not slap else 0.12
    body = osc(sweep(f * 1.5, f, 0.05, 0.4).tolist() + [f] * int(SR * d), d) * env(int(SR * d), 0.001, d * 0.95)
    skin = lowpass(noise(0.03), 4000 if slap else 1800) * env(int(SR * .03), 0.001, 0.028) * (0.9 if slap else 0.4)
    return mix(body * (0.6 if slap else 1.0), skin)


def agogo(high=True):
    f = 1250 if high else 940
    d = 0.14
    return (osc(f, d) + 0.5 * osc(f * 2.76, d)) * env(int(SR * d), 0.001, 0.13) * 0.25


def song(bpm, bars, layers, name, peak=0.8):
    beat = 60.0 / bpm
    length = bars * 4 * beat
    buf = np.zeros(int(length * SR))
    for fn in layers:
        fn(buf, beat, bars)
    save(name, buf, peak)
    print(name, '%.1fs' % length)


def seq_notes(buf, beat, notes, voice, gain=1.0, octave_shift=0):
    """notes: lista de (nota ou None, duração em tempos)."""
    t = 0.0
    for n, d in notes:
        if n:
            f = hz(n) * 2 ** octave_shift
            place(buf, voice(f, d * beat * 0.95) * gain, t * beat)
        t += d


def music():
    # --- Tela inicial: épico e lento (Ré dórico), pad + melodia com eco + tambores graves
    def t_pad(buf, beat, bars):
        chords = [['D3', 'A3', 'F4'], ['C3', 'G3', 'E4'], ['A#2', 'F3', 'D4'], ['C3', 'G3', 'E4']]
        for b in range(bars):
            ch = chords[b % 4]
            place(buf, pad([hz(n) for n in ch], 4 * beat) * 0.9, b * 4 * beat)
            place(buf, bass(hz(ch[0]) / 2 * 2, 4 * beat * 0.98) * 0.6, b * 4 * beat)

    def t_mel(buf, beat, bars):
        phrase = [('D5', 2), ('E5', 1), ('F5', 1), ('A5', 3), ('G5', 1), ('F5', 2), ('E5', 2), ('C5', 2), ('D5', 2),
                  ('A4', 2), ('C5', 1), ('D5', 1), ('F5', 3), ('E5', 1), ('D5', 4), (None, 4)]
        m = np.zeros_like(buf)
        seq_notes(m, beat, phrase * (bars // 8), lambda f, d: lead(f, d, 'tri') * 0.9)
        seq_notes(m, beat, [(None, 32)] + phrase[:8] * 1, lambda f, d: lead(f, d, 'square', 0.25) * 0.25, octave_shift=0)
        buf += echo(m, beat * 0.75, 0.3, 2)[:len(buf)] * 0.55

    def t_drum(buf, beat, bars):
        for b in range(bars):
            for k in (0, 2.5, 3):
                place(buf, atabaque(70) * 0.7, (b * 4 + k) * beat)
            if b % 2 == 1:
                place(buf, mix(*[at(snare() * 0.3, i * beat / 4) for i in range(4)]), (b * 4 + 3) * beat)
    song(76, 16, [t_pad, t_mel, t_drum], 'music_title', 0.75)

    # --- Mapa: tranquilo, pentatônico, agogô e atabaque leve (terra dos Orixás)
    def m_pad(buf, beat, bars):
        chords = [['A2', 'E3', 'C4'], ['F2', 'C3', 'A3'], ['G2', 'D3', 'B3'], ['E2', 'B2', 'G3']]
        for b in range(bars):
            ch = chords[(b // 2) % 4]
            place(buf, pad([hz(n) for n in ch], 4 * beat) * 0.6, b * 4 * beat)
            for k in (0, 1.5, 2, 3):
                place(buf, bass(hz(ch[0]), beat * 0.45) * 0.5, (b * 4 + k) * beat)

    def m_mel(buf, beat, bars):
        ph = [('E5', 1), ('G5', 1), ('A5', 2), ('G5', 1), ('E5', 1), ('D5', 2), ('C5', 1), ('D5', 1), ('E5', 2), ('A4', 4),
              ('C5', 1), ('D5', 1), ('E5', 2), ('G5', 1), ('A5', 1), ('C6', 2), ('B5', 1), ('A5', 1), ('G5', 1), ('E5', 1), ('A5', 4)]
        m = np.zeros_like(buf)
        seq_notes(m, beat, ph * (bars // 8), lambda f, d: lead(f, d, 'square', 0.125) * 0.5)
        buf += echo(m, beat * 0.5, 0.25, 2)[:len(buf)] * 0.5

    def m_perc(buf, beat, bars):
        bell = [0, 1, 1.5, 2.5, 3, 3.5]
        for b in range(bars):
            for i, k in enumerate(bell):
                place(buf, agogo(i % 2 == 0) * 0.7, (b * 4 + k) * beat)
            for k, s in ((0, False), (1.5, True), (2, False), (3, True), (3.5, True)):
                place(buf, atabaque(120 if not s else 180, s) * 0.45, (b * 4 + k) * beat)
    song(96, 16, [m_pad, m_mel, m_perc], 'music_map', 0.7)

    # --- Fase: ação (Lá menor), baixo pulsante, arpejo, bateria + atabaque
    def l_bass(buf, beat, bars):
        roots = ['A2', 'A2', 'F2', 'G2', 'A2', 'A2', 'C3', 'E2']
        for b in range(bars):
            r = hz(roots[b % 8])
            for i in range(8):
                f = r * (2 if i in (3, 7) else 1)
                place(buf, bass(f, beat * 0.45) * 0.75, (b * 4 + i * 0.5) * beat)

    def l_arp(buf, beat, bars):
        chords = {'A2': [0, 3, 7, 12], 'F2': [0, 4, 7, 12], 'G2': [0, 4, 7, 12], 'C3': [0, 4, 7, 12], 'E2': [0, 4, 7, 11]}
        roots = ['A2', 'A2', 'F2', 'G2', 'A2', 'A2', 'C3', 'E2']
        for b in range(bars):
            r = roots[b % 8]
            base = hz(r) * 4
            for i in range(16):
                semi = chords[r][i % 4]
                place(buf, lead(base * 2 ** (semi / 12), beat * 0.22, 'square', 0.25, False) * 0.16, (b * 4 + i * 0.25) * beat)

    def l_mel(buf, beat, bars):
        ph = [('A4', 1.5), ('C5', 0.5), ('E5', 1), ('D5', 1), ('C5', 1.5), ('B4', 0.5), ('A4', 2),
              ('F4', 1), ('A4', 1), ('C5', 1), ('D5', 1), ('E5', 3), (None, 1),
              ('A5', 1.5), ('G5', 0.5), ('E5', 1), ('D5', 1), ('C5', 1.5), ('D5', 0.5), ('E5', 2),
              ('C5', 1), ('B4', 1), ('G#4', 1), ('B4', 1), ('A4', 4)]
        m = np.zeros_like(buf)
        seq_notes(m, beat, [(None, 32)] + ph, lambda f, d: lead(f, d, 'square', 0.25) * 0.45)
        buf += echo(m, beat * 0.75, 0.25, 1)[:len(buf)]

    def l_drums(buf, beat, bars):
        for b in range(bars):
            for k in (0, 1.5, 2.5):
                place(buf, kick() * 0.9, (b * 4 + k) * beat)
            for k in (1, 3):
                place(buf, snare() * 0.6, (b * 4 + k) * beat)
            for i in range(8):
                place(buf, hat(i == 7) * 0.6, (b * 4 + i * 0.5) * beat)
            for k, s in ((0.75, True), (2.25, False), (3.5, True)):
                place(buf, atabaque(160, s) * 0.35, (b * 4 + k) * beat)
    song(132, 16, [l_bass, l_arp, l_mel, l_drums], 'music_level', 0.75)

    # --- Chefe: rápido e pesado (Ré frígio), baixo em colcheias, metal e tambores dobrados
    def b_bass(buf, beat, bars):
        roots = ['D2', 'D2', 'D#2', 'D2', 'D2', 'D2', 'C2', 'D#2']
        for b in range(bars):
            r = hz(roots[b % 8])
            for i in range(8):
                place(buf, lowpass(osc(r, beat * 0.45, 'saw'), 600) * env(int(SR * beat * .45), 0.002, 0.08, 0.6, 0.03) * 0.8, (b * 4 + i * 0.5) * beat)

    def b_lead(buf, beat, bars):
        riff = [('D4', 0.5), ('D4', 0.5), ('D#4', 0.5), ('D4', 0.5), ('A4', 1), ('G4', 0.5), ('F4', 0.5),
                ('D#4', 1), ('D4', 0.5), ('C4', 0.5), ('D4', 2)]
        seq_notes(buf, beat, riff * (bars // 2), lambda f, d: lead(f, d, 'saw', vib=False) * 0.22)
        hi = [('D5', 2), ('F5', 2), ('A5', 2), ('G#5', 2), ('A5', 4), ('D#5', 4)]
        seq_notes(buf, beat, [(None, 32)] + hi * 2, lambda f, d: lead(f, d, 'square', 0.25) * 0.3)

    def b_drums(buf, beat, bars):
        for b in range(bars):
            for i in range(4):
                place(buf, kick(), (b * 4 + i) * beat)
                place(buf, kick() * 0.6, (b * 4 + i + 0.75) * beat)
            for k in (1, 3):
                place(buf, snare() * 0.7, (b * 4 + k) * beat)
            for i in range(16):
                place(buf, hat() * 0.5, (b * 4 + i * 0.25) * beat)
            for k in (0.5, 1.5, 2.5, 3.25, 3.5):
                place(buf, atabaque(110, k % 1 != 0.5) * 0.4, (b * 4 + k) * beat)
    song(150, 16, [b_bass, b_lead, b_drums], 'music_boss', 0.75)


def music_deep():
    """Raízes do Mundo (fase 3D): floresta subterrânea; pad lento, marimba com eco, gotas e tambor distante (Mi menor)."""
    def d_pad(buf, beat, bars):
        chords = [['E2', 'B2', 'G3'], ['C3', 'G3', 'E4'], ['A2', 'E3', 'C4'], ['B2', 'F#3', 'D4']]
        for b in range(0, bars, 2):
            ch = chords[(b // 2) % 4]
            place(buf, pad([hz(n) for n in ch], 8 * beat) * 1.0, b * 4 * beat)
            place(buf, bass(hz(ch[0]), 3.5 * beat) * 0.45, b * 4 * beat)

    def mar(f, d):
        n = 0.5
        return (osc(f, n) + 0.35 * osc(f * 3.9, n) * env(int(SR * n), 0.001, 0.06)) * env(int(SR * n), 0.002, 0.42)

    def d_mel(buf, beat, bars):
        ph = [('E4', .5), ('G4', .5), ('B4', 1), (None, .5), ('A4', .5), ('G4', 1), ('E4', .5), ('G4', .5), ('C5', 1), ('B4', 1), (None, 1),
              ('A4', .5), ('C5', .5), ('E5', 1), (None, .5), ('D5', .5), ('C5', 1), ('B4', .5), ('A4', .5), ('F#4', 1), ('B4', 1), (None, 1)]
        m = np.zeros_like(buf)
        seq_notes(m, beat, ph * (bars // 4), mar, 0.5)
        buf += echo(m, beat * 0.75, 0.4, 3)[:len(buf)] * 0.6

    def d_perc(buf, beat, bars):
        r = np.random.default_rng(3)
        for b in range(bars):
            for k in (0, 2.75):
                place(buf, atabaque(64) * 0.55, (b * 4 + k) * beat)
            place(buf, atabaque(150, True) * 0.2, (b * 4 + 1.5) * beat)
            f = 1400 + 900 * r.random()          # gota d'água
            place(buf, echo(osc(sweep(f, f * 1.6, 0.06), 0.06) * env(int(SR * .06), 0.001, 0.055), 0.21, 0.45, 3) * 0.14, (b * 4 + 4 * r.random() * 0.9) * beat)
    song(88, 16, [d_pad, d_mel, d_perc], 'music_deep', 0.7)


if __name__ == '__main__':
    what = set(sys.argv[1:]) or {'sfx', 'music', 'deep'}
    if 'deep' in what:
        music_deep()
    if 'sfx' in what:
        sfx()
    if 'music' in what:
        music()
