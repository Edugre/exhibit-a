# DF#7 playtest plan (draft — fill in the ☐ decisions yourself)

Items marked **☐ YOUR CALL** are design decisions the assignment says must be yours. Everything else is a
suggestion you can keep, change or drop. Record only what the tester actually does and says.

---

## 1. Game, build, intended experience

- **Game:** Exhibit A (two-player online co-op museum heist).
- **Build:** `main` at commit `934f6c7` (2026-12-01): the HW#4 Round 2 build plus PR #72 (pop-up hints over
  the jammer, crowbar, Heel and Twin Archives plates; the restart inventory fix; the guards' pathing fix). So
  this is the **first new player on the revised build** (HW#4 limitation: "No new tester played the revised
  build") and the first test of the pop-up hints.
- **Room seed:** 42 (same rooms, loot and staff as HW#4).
- **Intended experience for this test:** a new player should treat the jammer's two charges as a limited
  resource they plan around, not a hidden tool they find by accident or by hint.

## 2. Test question and hypothesis

- **Question:** Without a hint, does a new player find the jammer and get past the laser grid, and do they know
  the jammer has limited charges *before* they spend one?
- **Why this question:** in HW#4 Round 1, 0 of 2 sessions found the jammer without a hint (S1, S2). Round 2's pair
  used it, but they had already been told about it. The held-item text (HW#4) and the jammer's pop-up (HW#5,
  PR #72) were added since, and neither has been checked with a new player.
- **Hypothesis (your prediction, made before the session; reword it in your own voice for the post):**
  P4 will pick up the jammer in the Lobby and fire it at the laser grid **without a hint**, and will know
  **before firing** that it has limited charges. Reason: when a player first walks into the Lobby, a pop-up over
  the jammer says what it does and that it has 2 charges, and once it's in hand the hotbar shows "LMB / Q: jam"
  and "2/2". The Round 1 build, where 0 of 2 sessions found the jammer unaided, had neither.
  - **Supported if:** unaided jammer use = Y **and** P4's think-aloud or debrief shows they knew the charges were
    limited before the first charge was spent.
  - **Not supported if:** unaided use = N (walked past it, used the switches, or needed a hint), **or** P4 only
    mentions the limit after spending a charge or after seeing "Jammer empty".
  - **Partly supported:** one half holds and the other doesn't. Report which.
  - **Cues to keep in mind (from the code, not from a test):** the pop-up reads "Signal Jammer: E: pick up.
    Q or left click: shuts off nearby laser grids for 6 s. 2 charges." It appears the first time a player
    walks into the Lobby, shows through furniture, fades after about 6 s, and goes away once the jammer is
    picked up (it shows again after a restart). After that, the only limit cue is the "2/2" on the hotbar slot.
    A jam lasts 6 s within 6 m, and a shot with nothing in range costs no charge.

## 3. Who plays

- **Tester:** one new person outside the team → **P4** (new). If a HW#4 tester comes back, label them as
  returning (P1, P2 or P3).
- **Partner — ☐ YOUR CALL:** a second outsider (P5) is best. If it's a teammate, they **follow, don't lead**: no
  pointing, explaining or solving. Note it under Assistance and as a limitation.
- No names, no personal details (in notes or in any AI tool). Ask before recording.

## 4. Method

- **Starting instruction (read word for word, same as HW#4):**
  > "You and your partner are thieves breaking into a museum at night. Your goal is to steal the Last Book of
  > Alexandria from the vault and get it into your van before time runs out. If the librarian catches either of
  > you, it's over. Please think out loud as you play. I won't help unless you're completely stuck."

  It doesn't mention the jammer, the lasers or the hotbar, so it doesn't lead toward the answer.
- **Task:** the full heist on seed 42 (book to the van). The measures focus on the Lobby → Hall of Arms part.
- **Stopping rule:** each attempt ends at the first of: book delivered, a catch, or the timer (4:30). After a
  catch, the pair may restart from the end card; the session ends when they win or decide to stop.
- **Scoring rule:** the jammer and grid measures (section 5) come **only from the first attempt that reaches the
  Hall of Arms**. Later attempts are logged but not scored, because by then P4 has seen the grid and is no
  longer a new player to it. Log every attempt: number, how it ended, and where.
- **Hint rule:** say nothing unless they're stuck at one spot for **60 s**. Then give the smallest hint
  ("Look around the room."). Write the exact words and the time. Count it.

## 5. Measures

**Quantitative (with counting rules):**

| Measure | Unit / counting rule |
|---|---|
| Unaided jammer use | **Y** only if P4 picks up the jammer *and* fires it at the grid **before any hint**; otherwise **N** |
| Grid time | seconds, stopwatch: from the first time either player enters the Hall of Arms to both players past the grid |
| Alarms at the grid | count of times a player walks into the beams |
| Charges left after the grid | 0, 1 or 2 (read from the hotbar) |
| Hints | count, with exact words and time |

**Qualitative observation:** what P4 says or does about the jammer before using it (think-aloud lines, whether
they look at the held-item text or the charge number, whether they mention saving it). Write what happened, not
why: "P4 read the hotbar text aloud", not "P4 understood the jammer".

**Debrief (open-ended; ask in this order, write their words or label a paraphrase):**
1. "How did you get past the laser grid? How did you decide?"
2. "What did you know about the jammer before you used it?" (or "Did you notice anything that could help with
   the lasers?" if they never picked it up)
3. "What did you expect to happen after you used it?"
4. "Where were you unsure what to do?"

Don't ask "did you think about saving a charge?": it tells them the answer.

**How the measures answer the question:** unaided use and hints show whether they *found* it; charges left and
debrief 2–3 show whether they knew it was *limited* before spending; grid time and alarms show the cost of
whichever route they took (useful for the Part 3 jammer vs. switch table).

## 6. Before the session

- [ ] Build at `934f6c7`, seed 42 on the host, client one click from Join.
- [ ] Stopwatch and this sheet ready.
- [x] Hypothesis written down (section 2).
- [x] Restart decision written down (section 4): restarts allowed, score the first attempt that reaches the grid.

## 7. Record sheet

| Field | Value |
|---|---|
| Tester ID / new or returning | |
| Partner (outsider or teammate) | |
| Date / build | / `934f6c7` |
| Attempts (each: how it ended, where) | |
| Scored attempt (first to reach the grid) | |
| Final outcome (won / caught / timed out / stopped) | |
| Time left on the timer | |
| Unaided jammer use (Y/N) | |
| Grid time (s) / alarms / method | |
| Charges left after the grid | |
| Hints (count, exact words, time) | |
| Observations (what happened) | |
| Debrief answers (quote or labeled paraphrase) | |
| Your interpretation (kept separate) | |
