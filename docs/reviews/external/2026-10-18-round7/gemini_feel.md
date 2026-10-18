### Review & Scores

- **Game Feel: 5/10** — Movement feels detached from floor friction with rigid 1:1 camera lock. Crucial detective interactions lack physical feedback: UI selection jumps instantly without easing or juice, committing actions lacks weight, and sluggish text typewriter timing bogs down pacing.
- **Visual Polish: 6/10** — Excellent gritty sci-fi mood and detailed environmental pixel art, but severely hindered by crushed black levels (noisy, muddy dither clusters), abrupt lighting pops, overlapping UI toast notifications, and resolution dissonance between world sprites and high-res dialogue portraits.

---

### Concrete Fixes

1. **00:01 (Speed & Framing):** *Walk cycle & camera tracking.* The detective glides floatily across tiles. Speed up the walk-cycle animation by 15% to sync footfalls with ground translation, and add an 8–12px camera deadzone with 200ms `ease-out` dampening to prevent rigid 1:1 camera tracking.
2. **00:04 (UI Motion & Easing):** *Action commit feedback.* Recording an action feels anti-climactic. Give the "Shift marker" toast and the log box a 150ms slide-up transition using `ease-out-cubic` with a subtle 1.05x scale punch on landing.
3. **00:07 (Speed & Duration):** *Shift log text typewriter.* Text rendering crawls across four full seconds. Increase typewriter print speed from ~25 to 55–60 chars/sec (completing the block in ~0.8s) and cut the dead pause before the `[ENTER]` prompt appears from 1.0s to 300ms.
4. **00:11 (UI Motion & Easing):** *Case board selection snap.* Selecting evidence items instantly teleports the selection box. Add a 100ms cursor lerp (`ease-out-quad`) and an 80ms crossfade on the lower text pane so updates do not look like hard texture swaps.
5. **00:15 (Brightness & Duration):** *Alarm cut lighting.* The transition drops into an unreadable, heavily dithered black void before snapping to full brightness at 00:16. Boost the ambient light floor by +30% and fade in the red klaxon pulse over 350ms (`ease-in-out`) instead of a 1-frame pop.
6. **00:16 (Framing):** *UI toast collision.* The environmental subtitle ("Amber klaxon...") floats directly atop Mara's dialogue header and clashes with room crates. Anchor ambient captions to the top center or enforce a strict 16px gap above dialogue frames.
7. **00:25 (Brightness & Framing):** *Holding cell darkness & overlap.* The doorway is nearly pitch black and the "NOT YET" warning directly overlaps the sound subtitle. Raise background luminance by +35% and offset modal warnings 24px vertically above the subtitle line.
8. **00:31 (UI Motion, Speed & Easing):** *Choice card navigation.* Moving between cards 1–4 is totally static. Implement a 120ms sliding highlight border (`ease-out-cubic`), a quick 1.03x scale pulse on the focused card, and a 60ms fade on the bottom description update.
