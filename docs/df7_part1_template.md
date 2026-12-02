# DF#7 Part 1 — template with SAMPLE data

> **Every ⟦SAMPLE: …⟧ value below is made up, only to show the format.** Replace each one with what your tester
> actually did and said. Before posting, search this text for `SAMPLE` and `⟦`: there must be **zero** left. A
> sample value left in the post would be an invented result, which the assignment doesn't accept.
>
> The method section is your real plan (from `df7_test_plan.md`), so it can stay as is once you've checked it
> matches what you did. Write the post in your own words.

---

## Part 1: Focused playtest

**Game and build:** Exhibit A, a two-player online co-op museum heist. Build: `main` at commit `934f6c7`
(2026-12-01): our HW#4 Round 2 build plus the first HW#5 changes (PR #72): pop-up hints over the gadgets, the
restart inventory fix and the guards' pathing fix. Room seed 42.

**Intended experience:** a new player should treat the Signal Jammer's two charges as a limited resource they
plan around, not a hidden tool they find only by accident or by a hint.

**Test question:** without a hint, does a new player find the jammer and use it to get past the laser grid, and
do they know the charges are limited *before* spending one?

**Hypothesis:** yes to both. Since HW#4 Round 1, the build has added two cues. When a player first walks into
the Lobby, a pop-up over the jammer reads "Signal Jammer: E: pick up. Q or left click: shuts off nearby laser
grids for 6 s. 2 charges." Once it's in hand, the hotbar shows "LMB / Q: jam" and the charges ("2/2"). The
Round 1 build had neither, and there 0 of 2 sessions found the jammer without a hint. This test is also the
first check of the pop-up (an HW#5 change) with a new player. *Supported* if the tester fires the jammer at the grid before any hint **and** shows (think-aloud or debrief)
they knew the charges were limited before the first one was spent.

### Method

- **Tester:** ⟦SAMPLE: P4, new⟧, from outside the team. **Partner:** ⟦SAMPLE: a teammate, told to follow, not
  lead: no pointing, explaining or solving⟧.
- **Starting instruction (read word for word):** "You and your partner are thieves breaking into a museum at
  night. Your goal is to steal the Last Book of Alexandria from the vault and get it into your van before time
  runs out. If the librarian catches either of you, it's over. Please think out loud as you play. I won't help
  unless you're completely stuck." It doesn't mention the jammer or the lasers.
- **Task and stopping rule:** the full heist (book to the van). Each attempt ends at the first of: win, a catch,
  or the 4:30 timer. Restarts were allowed; only the **first attempt that reached the Hall of Arms** is scored,
  because after that the tester has already seen the grid.
- **Hint rule:** nothing unless stuck at one spot for 60 s; then "Look around the room." Every hint logged with
  its exact words.
- **Quantitative measures:** unaided jammer use (Y only if fired at the grid before any hint); grid time in
  seconds (in-game timer, from the first player entering the Hall of Arms to both past the grid); alarms at the
  grid; charges left after the grid (0–2); hints. Also noted: whether the tester noticed the jammer's pop-up
  (Y if they read it aloud, stopped to look at it, or mentioned it).
- **Qualitative:** think-aloud notes about the jammer, and the debrief questions "How did you get past the laser
  grid? How did you decide?" and "What did you know about the jammer before you used it?"
- **How they answer the question:** unaided use and hints show whether the jammer was *found*; charges left and
  the debrief show whether the limit was *understood* before spending; grid time and alarms show what each route
  cost.

### Evidence

| Tester / build / task | Outcome and measures | Observed behavior and debrief | Assistance |
|---|---|---|---|
| ⟦SAMPLE: P4 (new)⟧ / `934f6c7`, seed 42 / book to the van | ⟦SAMPLE: Caught once in the Sculpture Hall, restarted, won with 1:40 left.⟧ Scored attempt (⟦SAMPLE: 1⟧): noticed the pop-up **⟦SAMPLE: Y⟧**; unaided jammer use **⟦SAMPLE: Y⟧**; grid time **⟦SAMPLE: 14 s⟧**; alarms **⟦SAMPLE: 0⟧**; charges left **⟦SAMPLE: 1/2⟧**; hints **⟦SAMPLE: 0⟧** | ⟦SAMPLE: Stopped at the ticket desk while the jammer's pop-up was up, picked the jammer up, walked to the grid and fired it. Didn't mention the charges until after firing, then said (paraphrase) "oh, it only has one left."⟧ Debrief, grid: ⟦SAMPLE: "I saw lasers and figured the gadget was for them."⟧ Debrief, jammer: ⟦SAMPLE: (paraphrase) knew it was for "jamming stuff," didn't look at the number.⟧ | ⟦SAMPLE: None. 1 neutral prompt ("What are you thinking right now?"), not a hint.⟧ |

### What happened vs. why

- **What happened (observation):** ⟦SAMPLE: P4 found and used the jammer at the grid with no hint and no alarms.
  P4 first mentioned the charge limit after firing the first charge.⟧
- **Result against the hypothesis:** ⟦SAMPLE: partly supported. Unaided use = Y, but the limit was noticed only
  after spending a charge.⟧
- **Interpretation (why, our reading, not observed):** ⟦SAMPLE: the pop-up seems enough to make the jammer
  findable and usable, but reading "2 charges" once didn't make the limit stick before the first use. In the
  current build a saved charge also has no later use, so there may be little reason to notice it (see Part 3).⟧
- **Limitations:** one tester; ⟦SAMPLE: the partner was a teammate⟧; ⟦anything that went off-script, e.g. an
  extra hint, or a measure you couldn't time⟧.

---

## Checklist before you post

- [ ] Every ⟦SAMPLE⟧ replaced with what really happened (search for `SAMPLE` and `⟦`: zero results).
- [ ] If the real result doesn't support the hypothesis, say so. The rubric rewards honest results, not good
      ones.
- [ ] Debrief quotes are their real words, or marked **(paraphrase)**.
- [ ] Every hint is listed with its exact words, or "None".
- [ ] No names or personal details: tester IDs only.
- [ ] Tester marked new or returning; partner marked outsider or teammate.
- [ ] GenAI statement says Claude drafted this template and its placeholder structure, and that all the
      evidence is from your own session.
