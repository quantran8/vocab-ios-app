# Sound effects

Every sound effect in `Syll/Resources/Sounds`:

| Files | Built by | Played by |
|---|---|---|
| `click2`, `vocab_correct`, `vocab_wrong` | `python3 design/sounds/cues.py` (standard library only) | `SoundEffects`, while answering |
| `part_done` | `cues.py`, as above | `PracticeSessionStore`, once a finished part's words are counted |
| `celebrate_<variant>` | `python3 design/sounds/celebration.py` (needs numpy) | `SessionCelebrationView`, one per animation |

Both give the same output on every run. To check a celebration against its animation, play it from "End of session" in the
app's Settings, with Sound effects switched on there.

## Direction

The style of popular learning games, Duolingo above all: bright, short and tuneful. We follow the style, never the tune.
Their notes and recordings are their brand, so no sound here copies their melody or contains their audio.

## Celebration: the picture leads

The sound is scored to the frames, so watch the animation before changing a note. When the timing changes in `syllie.riv`,
change the frame numbers in `celebration.py`.

- **One climax, on the colour burst.** Each variant has one frame where the colours burst out: every short variant (rise,
  closeup, swoop, dropSoft, swoopWind) f20, count f127, complete f110, unlock f103. The home chord strikes there and nowhere
  else. Earlier sets ended on a two-chord "ta-da" timed to the music, and the sound had nothing to do with the picture.
- **Two ranks, told apart by the instruments.** A milestone used to end on the very burst of the short ones, only after a
  longer lead-in, and the two sounded alike: the ear knows a sound by its instruments before its size. So the brass and the
  timpani belong to milestones alone.
  - Short (`burst`): four high notes on harp and marimba over a soft drum, no cymbal, sparse confetti.
  - Milestone: a timpani roll on E grows into the burst (`roll`; in unlock it stops where the light shrinks, so the hush
    stays); at the burst (`fanfare`) the timpani strikes A with the cymbal, the trumpets stab the home chord and hold it over
    a horn, and the harp rolls under them, so it still sounds like Syll; then the top of the chord shimmers on in
    glockenspiel (`sparkle`).
- **Every visible move has its sound.** Count: each small firework is a note and one step of the number, then it waits on the
  open E until the big one. Complete: a wooden note as each word tile joins the circle, a run as they spin into the trophy, a
  thump as it lands on Syllie. Unlock: a bell per light, closing in, then silence just before the burst.
- **The confetti is heard too.** Sparse bells, dense at the burst, dying away as the colours fade.
- **One file per variant,** so the timing can't drift. It fades out when the learner leaves the screen.

## Rules

- **One key, A major.**
  - `click2` is a short, dry E: neutral, waiting for an answer.
  - `vocab_correct` is two quick notes up, E–A, home.
  - `vocab_wrong` is the same rhythm, lower and down, A–F: "not yet", never a buzzer.
  - `part_done` is three quick notes up, A–C♯–E, an octave under home and left open on E: one part done, more to come. The
    words counted may have been missed, so it must not sound like `vocab_correct`.
  - The celebration moves on A, B, C♯, E and F♯ and bursts into an A major chord.
- **Instruments.** The cues are a small, bright synthesized mallet. The celebration is recorded harp and marimba, with
  glockenspiel, a muted drum and a soft cymbal; milestones add trumpet, horn and timpani. The brass stays short and high:
  a held low brass chord would turn solemn. Synthesized chords were dropped: with few overtones they sounded dull, with
  many they buzzed on headphones. The wind is noise kept to a narrow band, always under the notes.
- **No jolts.** Every recorded note has the same softened strike (`prepare_samples.py`). Plucked violin sections were dropped:
  the players enter up to 120 ms apart, which stutters.
- **Not a nursery tune, not solemn.** No short "ta-da" hits with a high bell on top, no slow low chords with a long tail.
- **Answers are short.** Two notes about 120 ms apart, gone within half a second, so they never cover the word's audio.
- **Loudness follows importance.** Click, then part done, then wrong, then correct, then the burst. A milestone is leveled
  3 dB above a short celebration.
- **Bright, not sharp.** Brightness comes from higher notes, not from more overtones. Little is above 4 kHz.

## Samples

`samples/` holds notes (`<instrument>_<recorded Hz>.wav`) and hits from
[VSCO 2 Community Edition](https://github.com/sgossner/VSCO-2-CE), released under CC0 1.0: free for commercial use, no credit
required. `prepare_samples.py` cuts them from the originals; give it sample names to cut only those. Trumpet and horn files
are named an octave under the sound; the timpani are retuned by resampling, the hit to A3, the roll to E3.
