#!/usr/bin/env python3
"""Makes two new sets of the 11 sounds for Vince to choose from (task 43): new-a and new-b.

A, today refined: a felt mallet on a wooden bar. B, a real instrument: a soft felt piano, worked out as strings.
Notes, times and chords are today's: sound-recipes.js for the small sounds, rise() in make-right-sounds.py for Right.

Run:  python3 ui-kit/sounds/make-new-sounds.py            makes all in memory, compares with the files, measures the files
      python3 ui-kit/sounds/make-new-sounds.py --write    writes the files first
Needs Python 3 and numpy. No samples, and nothing is ever played.
"""
import pathlib, sys, wave
import numpy as np

# ---------------------------------------------------------------- every number to tune
SETTINGS = dict(
    rate=44100,
    seed=43,
    # For each sound: frames (length in samples, exactly as today), lufs (wanted loudness), room (seconds, level) and,
    # where the voice follows, until (seconds to -40 dB, as today). Then for set A and B:
    #   hand     a hand resting on the bar or string, seconds: on its own it would stop the note this fast
    #   hold     when the damper comes down, as a share of the written note length
    #   release  how fast the damper works on a long note, seconds
    # and only where a sound needs its own:
    #   start    the attack is at least this long, seconds
    #   mute     in place of the set's own
    #   tail     share of the room's tail. On single notes a strong tail can pull to one ear
    sounds={
        "answer-now":   dict(frames=35280, lufs=-21., room=(.13, .10), until=.24, hand=(.07, .08), hold=(.45, .50), release=(.05, .05)),
        "got-it":       dict(frames=35280, lufs=-25., room=(.11, .09), until=.16, hand=(.065, .075), hold=(1., 1.05), release=(.05, .05)),
        "pause":        dict(frames=37221, lufs=-21., room=(.13, .10), until=.35, hand=(.08, .09), hold=(.50, .60), release=(.06, .06),
                             tail=(1, .3)),
        "play-again":   dict(frames=47628, lufs=-21., room=(.14, .10), until=.57, hand=(.1, .11), hold=(.55, .55), release=(.07, .07)),
        "wrong":        dict(frames=35280, lufs=-23., room=(.16, .10), hand=(.2, .25), hold=(.45, .55), release=(.1, .1),
                             start=(.020, .020), mute=(0, .3)),
        "right-1":      dict(frames=22932, lufs=-22.5, room=(.22, .12), hand=(.15, .3), hold=(.75, .47), release=(.07, .07)),
        "right-2":      dict(frames=28224, lufs=-21.3, room=(.26, .13), hand=(.17, .18), hold=(.85, .65), release=(.08, .08)),
        "right-3":      dict(frames=34398, lufs=-20., room=(.30, .14), hand=(.21, .21), hold=(.95, .95), release=(.095, .095)),
        "right-4":      dict(frames=39690, lufs=-18.8, room=(.36, .15), hand=(.17, .25), hold=(1., 1.), release=(.105, .105)),
        "right-5":      dict(frames=110250, lufs=-17.5, room=(1.2, .20), hand=(3, 3), hold=(.95, .95), release=(.15, .15)),
        "set-finished": dict(frames=87760, lufs=-18.5, room=(.9, .16), hand=(1.2, 4), hold=(1., 1.), release=(.1, .1)),
    },
    quick=(1.2, .4),                                 # notes shorter than this are damped faster, down to this share
    hard=(.85, 1., 1.12, 1.24, 1.36),                # Right 1 to 5: a slightly harder mallet each time, so brighter
    # Tiny fixed differences between notes: seconds, cents, share of strength, place. The Right tune keeps its exact times.
    human=dict(time=.0015, cents=1.2, strength=.05, place=.05),
    sets=dict(
        a=dict(
            # each partial: times the pitch, strength, share of the ring time, attack seconds
            bar=((1, 1., 1., .0065), (2, .30, .40, .0050), (3.93, .50, .10, .0035), (9.2, .12, .03, .0030)),
            tube=(440, 2.2, .72),                    # low bars get more 2nd partial: from this pitch, how quickly, at most
            third=(.45, .4),                         # and a 3rd: a share of what the 2nd got more, share of the ring time
            soft=(3600, .6),                         # felt takes the top off: Hz at full strength, how much strength matters
            ring=(.50, .50),                         # seconds for a fall of 8.7 dB at A4, less for higher notes
            slow=(.12, 2.),                          # a small part rings on longer: share, times as long
            touch=(.030, 250, 1500, .0025, .011),    # felt noise: level, lowest Hz, highest Hz, attack, ring
            knock=((190, .020, .016), (330, .014, .011)),            # wood under the bar: Hz, level, ring
            place=.10,                               # how far overtones sit apart, left to right
            mute=0,                                  # a hand or damper stops overtones faster: 0 as fast as the note itself
            pedal={},
            thin=dict(D2=.4),                        # struck notes played softer than written: this one made the finale ripple
            # How loud each layer of a Right sound is on its own, in LU against the tune (steps 1 to 5, None: not there)
            mix=dict(tune=(0, 0, 0, 0, 0), chord=(-7, -6, -6, -6, -4), ticks=(-23, -20, -18, -17, -17),
                     low=(None, -11, -10, -9, -7), pad=(None, None, -14, -13, -12), glow=(None, None, None, -12, -9),
                     thump=(None, None, None, -13, -14))),
        b=dict(
            strings=(0, -.25, .30), share=(.62, .22, .16),      # three strings: cents, strength. One leads, so they never cancel
            strike=.12,                              # where the hammer hits, share of the string
            fall=1.0,                                # overtones get weaker as 1 / number to this power
            soft=(1150, .35, .8),                    # hammer felt: Hz at full strength, plus share of the pitch, strength matters
            stretch=(.00038, 1.35),                  # stiff strings: at C4, how quickly it grows with pitch
            attack=(.0060, .25, .25, .0035, .012),   # seconds at A4, longer for low notes, longer when soft, at least, at most
            ring=(.24, .45, 5.0, .20),               # first fall in seconds at A4, less when higher, second stage times as long, its share
            damp=2600,                               # overtones die faster: at this Hz twice as fast
            touch=(.032, 220, 1300, .0030, .014),
            knock=((172, .024, .022), (265, .020, .017), (410, .012, .011)),
            place=.12,
            mute=.7,
            pedal=dict(chord=(1., 1.1), glow=(.45, 2.), low=(1., 1.2)),   # layers of Right that ring on without the hand: softness, times as long
            # held strings under the chord, in place of the soft held voices of A: softness, attack, places
            held=dict(power=.35, attack=.028, place=(-.8, .5, -.3, .8, -.5, .3)),
            thin={},
            # the body of the piano, in place of the tuned thud of A: Hz, level, ring; then low noise: level, Hz, Hz, ring
            thump=dict(modes=((88, .8, .050), (141, 1., .040), (216, .7, .030)), noise=(.25, 90, 380, .030), attack=.007),
            # as in A
            mix=dict(tune=(0, 0, 0, 0, 0), chord=(-7, -5, -5, -4, -3), ticks=(-24, -22, -21, -20, -20),
                     low=(None, -10, -9, -8, -7), pad=(None, None, -10, -7, -6), glow=(None, None, None, -11, -9),
                     thump=(None, None, None, -13, -12))),
    ),
    pad=dict(cents=(-1.5, 0, 1.5), place=(-.8, 0, .8), partials=4, fall=1.9, soft=1800,
             attack=.05, ring=1.1, stop=.012),       # stop: how fast a swell ends
    small=2.,                                        # small sounds are written softer (.26 to .55) than the Right notes (up to 1.15)
    restrike=(.012, .010),                           # a note struck again: the old one stops this long before, this fast
    knock_attack=.004,
    top=14000, overtones=24, faintest=1e-3,          # no partial above this Hz, at most this many for a string, none softer
    tail=9,                                          # a damped note is worked out for this many times its release
    board=75,                                        # a wooden body carries little below this Hz
    drum=dict(second=.35, attack=.006),
    # Room: early reflections (seconds, left, right), dulled above `dark` Hz; then a tail of soft noise.
    early=((.0053, .26, .15), (.0081, .13, .24), (.0127, .19, .11), (.0179, .10, .17), (.0246, .10, .06), (.0330, .05, .08)),
    room=dict(early=.45, late=1.5, dark=2600, start=.009, build=.010, tail=((200, 800, 1.), (800, 2400, .7), (2400, 5000, .35))),
    fade=dict(start=.0010, end=.12, end_long=.35, long=1.5),
    rumble=28,                                       # nothing below hearing, Hz
    # What the written files must pass
    limits=dict(lu=.3, spread=7.7, build=.5, small_apart=5., ears=1.5, until=.10, peak=-1., dc=.0005, edge=.001, quiet=-45., small=6., small_low=8., small_low_for=("wrong",),
                high=(5000, 3.), low=(150, 10.), mono=3., cents=10., present=-30.),
)
HERE = pathlib.Path(__file__).resolve().parent
SR = SETTINGS["rate"]
NOTES = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)


def midi(name):
    return NOTES[name[0]] + ("#" in name) + 12 * (int(name[-1]) + 1)


def hz(name):
    return 440 * 2 ** ((midi(name) - 69) / 12)


# ---------------------------------------------------------------- the music
# A layer is a list of (kind, start s, note, length s, strength, place -1 to 1).
SMALL = {
    "answer-now": ((0, "D5", .13, .42, -.12), (.075, "A5", .22, .50, .12)),
    "got-it": ((0, "A5", .09, .44, 0),),
    "pause": ((0, "A5", .16, .42, .12), (.11, "D5", .32, .46, -.12)),
    "play-again": ((0, "A4", .10, .42, -.10), (.12, "A4", .10, .42, .10),
                   (.25, "D5", .40, .32, -.30), (.25, "F#5", .40, .27, 0), (.25, "A5", .40, .26, .30)),
    "wrong": ((0, "E4", .30, .42, .15), (.012, "C4", .34, .46, -.15)),
    "set-finished": ((0, "D5", .30, .40, -.25), (.10, "F#5", .30, .42, .20), (.20, "A5", .35, .45, -.10),
                     (.32, "D6", 1.10, .55, .05)),
}


def rise(step):
    """Today's Right music. The bass walks up the scale, D E F# G, then A, then home to D. The tune climbs in rolled notes."""
    s = .085
    if step < 5:
        tune = {1: ("F#5", "D6"), 2: ("G5", "B5", "E6"), 3: ("A5", "D6", "F#6"), 4: ("B5", "D6", "E6", "G6")}[step]
        chord = {1: ("D4", "D5"), 2: ("E4", "G4", "B4"), 3: ("F#4", "A4", "D5"), 4: ("G4", "B4", "D5", "A5")}[step]
        low = {1: (), 2: ("E3",), 3: ("F#3",), 4: ("G2", "G3")}[step]
        pops = (("D7", "A6", "F#7", "A7", "D7", "D8") if step in (1, 3) else ("E7", "B6", "G7", "B7", "E7", "D8"))[:3 + step]
        return dict(
            tune=[("note", i * s, n, .42 if i == len(tune) - 1 else .2, 1. if i == 0 else .85, (-.3, .3, -.15, .2)[i])
                  for i, n in enumerate(tune)],
            chord=[("note", .006 * i, n, .45, .55, -.5 + i * .35) for i, n in enumerate(chord)],
            ticks=[("note", .03 + i * .021, n, .02, .35 * (1 - .06 * i), (-1) ** i * .6) for i, n in enumerate(pops)],
            low=[("note", 0, n, .5, .6, 0) for n in low],
            pad=[("pad", .006 * i, n, .42, .5, 0) for i, n in enumerate(chord)],
            glow=[("note", .02 + i * s, n, .3, .45 - .05 * i, (-1) ** i * .7) for i, n in enumerate(("D6", "G6", "B6", "D7"))],
            thump=[("drum", 0, "G2", .10, 1, 0)])
    home = .68      # the vibration follows this, the roll and the last tune note at home + 6 * s
    return dict(
        tune=[("note", i * s, n, .2, (.85, .5, .5, .8, .55, .6, .7)[i], (-1) ** i * .3)
              for i, n in enumerate(("A5", "C#6", "E6", "A5", "C#6", "E6", "G6"))]
        + [("note", home, "F#6", .34, 1.15, 0), ("note", home + 3 * s, "E6", .22, .8, .1),
           ("note", home + 5 * s, "A5", .3, .7, -.1), ("note", home + 6 * s, "D6", 1.25, 1.1, 0)],
        chord=[("note", .006 * i, n, .5, .4, -.5 + i * .3) for i, n in enumerate(("E4", "A4", "C#5", "E5"))]
        + [("note", home + .008 * i, n, 1.6, .75, -.6 + i * .3) for i, n in enumerate(("D4", "A4", "D5", "F#5", "A5"))],
        ticks=[("note", .03 + i * .021, n, .02, .3, (-1) ** i * .6) for i, n in enumerate(("E7", "A6", "C#7", "A7", "E7"))]
        + [("note", home + .03 + i * .034, n, .03, .4 - .025 * i, (-1) ** i * .7)
           for i, n in enumerate(("D7", "A7", "F#7", "D8", "A7", "D7", "F#7", "D8"))],
        low=[("note", 0, "A2", .55, .5, 0), ("note", 0, "A3", .55, .45, 0),
             ("note", home, "D3", 1.6, .8, 0), ("note", home, "D2", 1.6, .5, 0)],
        # the first chord grows into the second: this stands in for the noise swell of today
        pad=[("swell", .006 * i, n, home - .03, .4, 0) for i, n in enumerate(("E4", "A4", "C#5", "G5"))]
        + [("pad", home + .008 * i, n, 1.15, .7, 0) for i, n in enumerate(("D4", "A4", "D5", "F#5", "A5", "F#4"))],
        glow=[("note", home + i * s, n, .4, .5 - .035 * i, (-1) ** i * .8)
              for i, n in enumerate(("D6", "A6", "D7", "F#7", "A6", "D7", "A7", "D7"))],
        thump=[("drum", 0, "A2", .10, .8, 0), ("drum", home, "D2", .17, 1.2, 0)])
    # today's deep D1 is left out: with D2 and D3 it made the low notes ripple 73 times a second


def score(name, set_):
    if name in SMALL:
        return dict(notes=[("note", *n) for n in SMALL[name]])
    step = int(name[-1])
    return {k: v for k, v in rise(step).items() if SETTINGS["sets"][set_]["mix"][k][step - 1] is not None}


# ---------------------------------------------------------------- filters and noise
def filtered(x, response):
    """Causal filter given as a function of frequency, room at the end so nothing wraps round."""
    n = len(x) * 2
    return np.fft.irfft(np.fft.rfft(x, n, axis=0) * response(np.fft.rfftfreq(n, 1 / SR))[:, None], n, axis=0)[:len(x)]


def noise(rng, n, low, high):
    """Noise between two pitches, the two ears apart."""
    f = np.fft.rfftfreq(n, 1 / SR)
    band = 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    x = np.fft.irfft(np.fft.rfft(rng.standard_normal((n, 2)), axis=0) * band[:, None], n, axis=0)
    return x / np.sqrt((x ** 2).mean())


def ears(place):
    a = (np.clip(place, -1, 1) + 1) * np.pi / 4
    return np.array([np.cos(a), np.sin(a)])


def rise_in(t, seconds):
    """A soft start: half a cosine, so no corner at either end."""
    return .5 - .5 * np.cos(np.pi * np.clip(t / seconds, 0, 1))


def damper(t, at, release):
    """The felt comes down on the note: starts gently, then a steady fall."""
    u = np.maximum(t - at, 0)
    return np.exp(-u * u / (release * (u + release)))


# ---------------------------------------------------------------- the two instruments
def bar_partials(S, f, power):
    """A: (Hz, strength, attack, first ring, second ring, share of the second) for each partial of a struck bar."""
    ring = S["ring"][0] * (440 / f) ** S["ring"][1]
    top = S["soft"][0] * power ** S["soft"][1]
    from_, how, most = S["tube"]
    out = []
    for mult, a, share, attack in S["bar"]:
        if mult == 2:
            plain, a = a, min(most, a * max(1, (from_ / f) ** how))
            if a > plain:
                out.append((3 * f, S["third"][0] * (a - plain), attack, ring * S["third"][1], ring * S["third"][1], 0))
        out.append((mult * f, a / (1 + (mult * f / top) ** 2) * (1 + (f / top) ** 2), attack, ring * share,
                    ring * share * S["slow"][1], S["slow"][0]))
    return out


def string_partials(S, f, power):
    """B: the same for a piano string hit by felt. Stiff strings stretch the overtones a little."""
    stiff = min(.02, S["stretch"][0] * (f / 261.6) ** S["stretch"][1])
    top = S["soft"][0] * power ** S["soft"][2] + S["soft"][1] * f
    ring = S["ring"][0] * (440 / f) ** S["ring"][1]
    attack = S["attack"][0] * (440 / f) ** S["attack"][1] * power ** -S["attack"][2]
    attack = min(S["attack"][4], max(S["attack"][3], attack))
    out = []
    for k in range(1, SETTINGS["overtones"] + 1):
        fk = k * f * np.sqrt((1 + stiff * k * k) / (1 + stiff))
        a = abs(np.sin(np.pi * k * S["strike"])) / np.sin(np.pi * S["strike"]) / k ** S["fall"] * np.exp(-(fk - f) / top)
        r = ring * (1 + f / S["damp"]) / (1 + fk / S["damp"])
        if a > SETTINGS["faintest"]:
            out.append((fk, a, max(.003, attack * k ** -.25), r, r * S["ring"][2], S["ring"][3]))
    return out


def ringing(S, rng, f, seconds, power, place, hand, release, hard, least=0):
    """The partials of one note, struck or held. least: the shortest attack."""
    n = round((seconds + SETTINGS["tail"] * release) * SR)
    t = np.arange(n) / SR
    off = damper(t, seconds, release)
    y = np.zeros((n, 2))
    partials = (string_partials if "strings" in S else bar_partials)(S, f, power * hard)
    for i, (fk, a, attack, r1, r2, late) in enumerate(partials):
        a /= 1 + (SETTINGS["board"] / fk) ** 2
        # drawn for all, so a cut one shifts nothing. The note itself stays where it was put, or it would pull to one ear.
        side = ears(place + rng.uniform(-1, 1) * S["place"] * (i > 0))
        if fk > SETTINGS["top"]:
            continue
        still = np.exp(-t / hand * (fk / f) ** S["mute"])
        env = rise_in(t, max(attack, least)) * ((1 - late) * np.exp(-t / r1) + late * np.exp(-t / r2)) * still * off
        if "strings" in S:
            wave_ = sum(w * np.sin(2 * np.pi * fk * 2 ** (c / 1200) * t) for c, w in zip(S["strings"], S["share"]))
        else:
            wave_ = np.sin(2 * np.pi * fk * t)
        y += (a * env * wave_)[:, None] * side
    return y * power, t, off


def struck(S, rng, f, seconds, power, place, hand, release, hard, least=0):
    """One note: the partials, the felt touch and the knock of the body."""
    y, t, off = ringing(S, rng, f, seconds, power, place, hand, release, hard, least)
    level, low, high, attack, r = S["touch"]
    y += power * level * noise(rng, len(t), low, high) * (rise_in(t, attack) * np.exp(-t / r) * off)[:, None]
    for fk, a, r in S["knock"]:
        y += (power * a * np.sin(2 * np.pi * fk * t) * rise_in(t, SETTINGS["knock_attack"]) * np.exp(-t / r) * off)[:, None]
    return y


def sustained(f, seconds, power, release, grow):
    """A: a soft held note, three voices side by side. grow: it swells until the end instead of dying away.
    All voices start in step, so they carry the struck notes instead of cancelling them."""
    P = SETTINGS["pad"]
    n = round((seconds + SETTINGS["tail"] * release) * SR)
    t = np.arange(n) / SR
    env = np.clip(t / seconds, 0, 1) ** 2 if grow else rise_in(t, P["attack"]) * np.exp(-t / P["ring"])
    env = env * damper(t, seconds, P["stop"] if grow else release)
    y = np.zeros((n, 2))
    for c, place in zip(P["cents"], P["place"]):
        for k in range(1, P["partials"] + 1):
            a = k ** -P["fall"] / (1 + (k * f / P["soft"]) ** 2)
            y += (a * np.sin(2 * np.pi * k * f * 2 ** (c / 1200) * t) * env)[:, None] * ears(place)
    return y * power


def thud(f, ring, power):
    """A: a soft low thud on a note of the chord. No fall in pitch: that would pull the bass note out of tune."""
    D = SETTINGS["drum"]
    t = np.arange(round(ring * 8 * SR)) / SR
    p = 2 * np.pi * f * t
    y = (np.sin(p) + D["second"] * np.sin(2 * p)) * rise_in(t, D["attack"]) * np.exp(-t / ring) * power
    return np.repeat(y[:, None], 2, 1)


def body(S, rng, power):
    """B: the wood of the piano moves when the keys go down. It has no note of its own."""
    T = S["thump"]
    level, low, high, r = T["noise"]
    t = np.arange(round(max(m[2] for m in T["modes"]) * 8 * SR)) / SR
    y = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / ring) for f, a, ring in T["modes"])[:, None]
    y = y + level * noise(rng, len(t), low, high) * np.exp(-t / r)[:, None]
    return y * rise_in(t, T["attack"])[:, None] * power


# ---------------------------------------------------------------- putting it together
def room(rng, x, seconds, level, share):
    R = SETTINGS["room"]
    n = round((seconds + .05) * SR)
    t = np.arange(n) / SR
    tail = sum(noise(rng, n, lo, hi) * np.exp(-6.9 * t / (seconds * d))[:, None] for lo, hi, d in R["tail"])
    tail *= rise_in(t, R["build"])[:, None]
    tail *= 1 / np.sqrt((tail ** 2).sum(0))
    h = np.zeros((n + round(R["start"] * SR), 2))
    h[-n:] = share * level * R["late"] * tail
    for at, left, right in SETTINGS["early"]:
        h[round(at * SR)] += R["early"] * np.array([left, right])
    size = len(x) + len(h)
    dull = 1 / (1 + 1j * np.fft.rfftfreq(size, 1 / SR) / R["dark"])
    wet = np.fft.irfft(np.fft.rfft(x, size, axis=0) * np.fft.rfft(h, size, axis=0) * dull[:, None], size, axis=0)
    return x + wet[:len(x)]


def make(set_, name):
    """One sound as 16 bit steps. Its own dice, so changing one sound leaves the others alone."""
    P, S, H = SETTINGS["sounds"][name], SETTINGS["sets"][set_], SETTINGS["human"]
    which = "ab".index(set_)
    rng = np.random.default_rng([SETTINGS["seed"], which, list(SETTINGS["sounds"]).index(name)])
    if "mute" in P:
        S = {**S, "mute": P["mute"][which]}
    least = P.get("start", (0, 0))[which]
    hand, hold, release = P["hand"][which], P["hold"][which], P["release"][which]
    step = int(name[-1]) if name.startswith("right") else 0
    hard = SETTINGS["hard"][step - 1] if step else 1
    x = np.zeros((P["frames"], 2))
    for layer, events in score(name, set_).items():
        y = np.zeros_like(x)
        for number, (kind, at, note, seconds, power, place) in enumerate(events):
            # Tuning and time belong to the bar or string, so they are the same wherever that note is used. A held note
            # then carries the struck one of the same pitch. With its own tuning it could cancel it.
            late, cents = np.random.default_rng([SETTINGS["seed"], which, midi(note)]).uniform(-1, 1, 2) * (H["time"], H["cents"])
            more, side = rng.uniform(-1, 1, 2) * (H["strength"], H["place"])
            again = min((e[1] - at for e in events[number + 1:] if e[2] == note and e[1] > at), default=9)
            at = at if layer == "tune" else max(0, at + late)
            f, power, place = hz(note) * 2 ** (cents / 1200), power * (1 + more), place + side
            quick = release * max(SETTINGS["quick"][1], min(1, seconds / SETTINGS["quick"][0]))
            seconds *= 1 if kind == "swell" else hold
            if kind == "note":
                soft, longer = S["pedal"].get(layer, (1, 1)) if step else (SETTINGS["small"], 1)
                seconds *= longer
                stop, fast = SETTINGS["restrike"]
                if again - stop < seconds:            # the same bar or string: the hammer stops the old note first
                    seconds, quick = again - stop - fast, fast
                sound = struck(S, rng, f, seconds, power * soft * S["thin"].get(note, 1), place, 9 if layer in S["pedal"] else hand, quick, hard, least)
            elif kind == "drum":
                sound = body(S, rng, power) if "thump" in S else thud(f, seconds, power)
            elif "held" in S:
                h = S["held"]
                sound = ringing(S, rng, f, seconds, power * h["power"], h["place"][number % len(h["place"])], 9,
                                quick, 1, h["attack"])[0]
            else:
                sound = sustained(f, seconds, power, release, kind == "swell")
            i = round(at * SR)
            n = min(len(sound), len(y) - i)
            y[i:i + n] += sound[:n]
        if step:
            y *= 10 ** ((S["mix"][layer][step - 1] - loudness(y)) / 20)
        x += y
    x = room(rng, x, *P["room"], P.get("tail", (1, 1))[which])
    x = filtered(x, lambda f: ((1j * f / SETTINGS["rumble"]) / (1 + 1j * f / SETTINGS["rumble"])) ** 2)
    F, n = SETTINGS["fade"], np.arange(len(x))
    end = F["end_long"] if len(x) > F["long"] * SR else F["end"]
    x *= (rise_in(n / SR, F["start"]) * rise_in(n[::-1] / SR, end))[:, None]
    left, right = (x ** 2).sum(0)                     # turn the whole picture a little, so neither ear gets more
    x *= np.array([(right / left) ** .25, (left / right) ** .25])
    x *= 10 ** ((P["lufs"] - loudness(x)) / 20)       # one gain, no limiter
    if abs(x).max() >= 1:
        raise SystemExit(f"new-{set_}/{name} is too loud for the file: change the mix")
    return np.round(x * 32767).astype("<i2")


# ---------------------------------------------------------------- measuring
def k_weight(x):
    """Filter from the broadcast loudness rule BS.1770, the same as in make-right-sounds.py."""
    def response(f):
        out = 1
        for f0, q, gain in ((1681.97, .7072, 4.0), (38.135, .5003, None)):
            w = np.tan(np.pi * f0 / SR)
            z = np.exp(-2j * np.pi * f / SR)
            a0 = 1 + w / q + w * w
            if gain is None:
                b = (1, -2, 1)
            else:
                vh = 10 ** (gain / 20)
                vb = vh ** .4996667741545416
                b = ((vh + vb * w / q + w * w) / a0, 2 * (w * w - vh) / a0, (vh - vb * w / q + w * w) / a0)
            out = out * (b[0] + b[1] * z + b[2] * z * z) / (1 + 2 * (w * w - 1) / a0 * z + (1 - w / q + w * w) / a0 * z * z)
        return out
    return filtered(x, response)


def loudness(x, seconds=.4):
    """Loudest 0.4 seconds, in LUFS."""
    w = round(seconds * SR)
    e = np.concatenate([[0.], np.cumsum(np.concatenate([(k_weight(x) ** 2).sum(1), np.zeros(w)]))])
    return -.691 + 10 * np.log10(((e[w:] - e[:-w]) / w).max() + 1e-12)


def small_speaker(x):
    """4th order Butterworth, both sides: 24 dB an octave below 500 Hz and above 4 kHz."""
    def low_pass(s):
        return 1 / ((s * s + .765367 * s + 1) * (s * s + 1.847759 * s + 1))
    return filtered(x, lambda f: low_pass(500 / (1j * np.maximum(f, 1e-3))) * low_pass(1j * f / 4000))


def true_peak(x):
    """Largest value after 8 times oversampling, in dB."""
    x = np.pad(x, ((512, 512), (0, 0)))
    return 20 * np.log10(abs(np.fft.irfft(np.fft.rfft(x, axis=0) * 8, len(x) * 8, axis=0)).max() + 1e-12)


def off_pitch(x, at, f, seconds):
    """Cents between a written note and the nearest peak in the sound right after its start, and how strong that peak is
    against the strongest one there (dB)."""
    n = round(min(.50, max(.08, .6 * seconds)) * SR)            # longer notes can be measured finer
    i = round((at + .004) * SR)
    part = x[i:i + n].sum(1)
    size = 2 ** 19
    s = abs(np.fft.rfft(part * np.hanning(len(part)), size))
    c = f * size / SR
    lo, hi = int(c * 2 ** (-60 / 1200)), int(c * 2 ** (60 / 1200)) + 2
    k = lo + int(s[lo:hi].argmax())
    return 1200 * np.log2(k / c), 20 * np.log10(s[k] / s.max())


def read(path):
    with wave.open(str(path), "rb") as w:
        kind = (w.getframerate(), w.getsampwidth(), w.getnchannels(), w.getcomptype())
        return kind, np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, w.getnchannels()).astype(int)


def measure(name, set_, kind, steps):
    """Everything the task asks, from the samples of the written file. Returns (column, text, passed)."""
    P, M = SETTINGS["sounds"][name], SETTINGS["limits"]
    x = steps / 32768
    loud, top = loudness(x), abs(steps).max()
    until = np.nonzero(abs(steps).max(1) > top * .01)[0][-1] / SR
    energy = (abs(np.fft.rfft(x, len(x) * 2, axis=0)) ** 2).sum(1)
    f = np.fft.rfftfreq(len(x) * 2, 1 / SR)
    high, low = (100 * energy[m].sum() / energy.sum() for m in (f > M["high"][0], f < M["low"][0]))
    small = loud - loudness(small_speaker(x))
    mono = loud - loudness(np.repeat(x.mean(1, keepdims=True), 2, 1))
    balance = 10 * np.log10((x[:, 0] ** 2).sum() / (x[:, 1] ** 2).sum())
    peak, dc = true_peak(x), abs(x.mean(0)).max()
    edge = max(abs(x[:4]).max(), abs(x[-4:]).max())
    quiet = 20 * np.log10(np.sqrt((x[-SR // 50:] ** 2).mean()) / abs(x).max() + 1e-9)
    main = [off_pitch(x, at, hz(note), seconds) for layer, events in score(name, set_).items() if layer in ("notes", "tune", "chord", "low")
            for _, at, note, seconds, *_ in events]
    cents, weakest = max(abs(c) for c, _ in main), min(p for _, p in main)
    return [
        ("wav", "ok" if kind == (SR, 2, 2, "NONE") else "BAD", kind == (SR, 2, 2, "NONE")),
        ("length", f"{len(x) / SR:.3f}", len(x) == P["frames"]),
        ("-40dB s", f"{until:.3f}", "until" not in P or abs(until / P["until"] - 1) <= M["until"]),
        ("LUFS", f"{loud:.2f}", abs(loud - P["lufs"]) <= M["lu"]),
        ("L-R dB", f"{balance:.2f}", abs(balance) <= M["ears"]),
        ("peak", f"{peak:.1f}", peak < M["peak"] and top < 32767),
        ("DC", f"{dc:.5f}", dc < M["dc"]),
        ("ends", f"{edge:.5f}", not steps[0].any() and not steps[-1].any() and edge < M["edge"]),
        ("last20ms", f"{quiet:.0f}", quiet < M["quiet"]),
        ("small", f"{small:.1f}", small <= M["small_low" if name in M["small_low_for"] else "small"]),
        (">5k %", f"{high:.2f}", high <= M["high"][1]),
        ("<150 %", f"{low:.1f}", low <= M["low"][1]),
        ("mono", f"{mono:.1f}", mono <= M["mono"]),
        ("cents", f"{cents:.1f}", cents <= M["cents"]),
        ("weakest", f"{weakest:.0f}", weakest >= M["present"]),
    ], loud, loudness(x, .1)


def main():
    good = True
    for set_ in "ab":
        folder = HERE / f"new-{set_}"
        louds, shorts = [], {}
        print(f"\nnew-{set_}")
        for i, name in enumerate(SETTINGS["sounds"]):
            path = folder / f"{name}.wav"
            samples = make(set_, name)
            if "--write" in sys.argv:
                folder.mkdir(exist_ok=True)
                with wave.open(str(path), "wb") as w:
                    w.setparams((2, 2, SR, 0, "NONE", ""))
                    w.writeframes(samples.tobytes())
            if not path.exists():
                print(f"{name:13} no file, run with --write")
                good = False
                continue
            kind, steps = read(path)
            row, loud, short = measure(name, set_, kind, steps)
            same = steps.shape == samples.shape and abs(steps - samples).max() <= 1
            shorts[name] = short
            row.insert(4, ("LUFS .1s", f"{short:.2f}", True))        # judged for the whole set, below
            row.append(("same", "yes" if same else "NO", same))      # 1 step: other machines round a little differently
            if i == 0:
                print(f"{'':13}" + "".join(f"{c:>10}" for c, *_ in row) + "  result")
            failed = [c for c, _, ok in row if not ok]
            print(f"{name:13}" + "".join(f"{t + ('' if ok else ' !'):>10}" for _, t, ok in row)
                  + ("  pass" if not failed else "  FAIL " + ", ".join(failed)))
            good &= not failed
            louds.append(loud)
        if len(louds) < len(SETTINGS["sounds"]):
            continue
        M = SETTINGS["limits"]
        rights = [v for k, v in shorts.items() if k.startswith("right")]
        others = [v for k, v in shorts.items() if not k.startswith("right")]
        build = np.diff(rights)
        for text, value, ok in (
                ("loudest to softest, 0.4 s", np.ptp(louds), np.ptp(louds) <= M["spread"]),
                ("smallest step up from right-1 to right-5, 0.1 s", build.min(), build.min() >= M["build"]),
                ("loudest to softest of the other six, 0.1 s", np.ptp(others), np.ptp(others) <= M["small_apart"])):
            print(f"{text}: {value:.2f} LU, {'pass' if ok else 'FAIL'}")
            good &= bool(ok)
    print("\nALL PASS" if good else "\nNOT ALL PASS")
    return not good


if __name__ == "__main__":
    sys.exit(main())
