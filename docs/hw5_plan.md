# HW #5 plan: Final Project Phase III (Completed Game)

Brief: `CAP4052_HW5_Final_Project_Phase_III.pdf` (100 pts). Same game, team and engine as HW #4.
**Deadline: see Canvas.** The brief's suggested window (Nov 23 – Dec 6) has passed, so the schedule in
section 8 counts back from the real deadline. Items marked **☐ TEAM CALL** are design decisions the
course says must be ours. Everything else is a suggestion.

> **Status, 2026-12-11:** this plan was written on 2026-12-01 and sections 0–4 are now history. Both
> playtest rounds and the three revisions are done. For what's left and the order to do it in, see
> [hw5_handoff.md](hw5_handoff.md). Sections 6 and 7 (verification and deliverables) still apply.

---

## 0. Where we are (main @ `934f6c7`, 2026-12-01)

Already done toward HW5:
- **Restart inventory fix** (`77ed151`): `Carryable.release_all()` empties every hotbar on restart
  (`main.gd`), hotbar slots track items by instance id (`hotbar.gd`), and `teleport()` resets the selected
  slot to 1 (`player.gd`). The haul resets through `GameState._set_loot(0)`.
- **Guard pathing fix** (`77ed151`): room navmeshes baked for `agent_radius 0.5` (was 0.25 against a 0.4 m
  body). A shut exit gate disables the next room's EntryLink. Guards skip unreachable patrol points and give
  up on a point after 1.5 s stuck.
- **Pop-up hints** (`431c0e1`) over the jammer, crowbar, Heel and Twin Archives plates. This is the
  answer to "0 of 2 found the jammer without a hint". The fix came before the HW5 tests, though, so it
  counts as part of the baseline and isn't one of the three HW5 revisions.

**First Phase III session already run (DF#7):** P4, a new external tester, played `934f6c7` on seed 42 with
a teammate as a partner who didn't lead (protocol and results in the DF#7 write-up, `docs/df7_*`).
- Read the jammer pop-up aloud and picked the jammer up. Said it seemed to have two uses and to help with
  the lasers. **Never used it:** crossed the grid on the switches in 10 s with 0 alarms, and finished with 2/2
  charges (also 2/2 on the unscored winning attempt).
- Caught in the vault room with 1:11 left, after **one hint about the vault**. Won the second attempt with
  1:38 left.
- Reading: the jammer is easy to find now, but the choice doesn't matter. `laser_corridor.gd` keeps the grid
  off once the book is taken, so a saved charge is never useful, and the free switches do the job on the
  way in.

Still open from HW4 (report §9 and README "Known limitations"):
- Night staff animations break when they see a player. The player model glitches during the escape.
- The README still lists the restart and pathing bugs as open.
- No volume setting and no chase music. Two drop keys (G for items, E for the book).
- Debug F1–F4 shortcuts in `game_state.gd` ("Remove before submitting"). They only work in debug builds,
  but either remove them or document them.

---

## 1. HW #4 feedback response (rubric: 7 of the 10 pts)

The feedback is fixed in code, but **nothing has been verified yet**. The table needs evidence for each row.

| Feedback item | Response / implementation | Verification still to do |
|---|---|---|
| Reset every carried item on restart | `Carryable.release_all`, hotbar instance ids, slot reset (`77ed151`) | Restart **twice in a row**, host and client, with items at the moment of the loss: stowed, in hand, the book carried, the jammer down to 1 charge, loot pocketed, a case broken. Check the hotbar, charges, haul, book, crowbar and cases on **both screens**. |
| Retest guard movement through doorframes and puzzle areas | Nav agent radius 0.5, EntryLink off behind shut gates, unreachable-point skip (`77ed151`) | Walk-through on seeds that cover all 4 pool rooms. Watch the librarian chase through every doorway, the Twin Archives furniture, the Laser Corridor and the vault door frame. Log stuck events (location, seconds). A scripted path check (section 6) backs this up. |
| Host and client stay synchronized after a new run | Host builds the run; spawners replicate rooms, staff and loot | After each restart, compare host and client: room order and seed (the host prints it), staff positions, loot spots, door and gate states, timer, HUD state. Also test a restart pressed by the **client**, and both players pressing Restart at the same moment (edge case). |
| (praise) Cooperative heist, thorough playtesting | Keep the structure; HW5 testing follows the same protocol | n/a |

---

## 2. Definition of done (write this into the report before adding anything)

**☐ TEAM CALL:** confirm or trim this list.

- **Core experience:** two players sneak through the lobby + three seeded rooms, open the vault together, and
  carry the book to the van before time runs out. Then Restart, with no relaunch.
- **Essential fixes:** the three feedback items above, plus the staff animation and escape-glitch bugs (or
  document them as minor if they never block play).
- **Deliberately left out:** grappling, more rooms, matchmaking/lobby, a daytime mode, hold-to-throw
  strength, first-person hands. Say so in the report.
- **Feature freeze:** after the three revisions land, only fixes until submission.

---

## 3. Playtesting (rubric: 15 pts, plus 7 in "Iteration")

**Hard requirements:** 3 **external** baseline testers on **one tagged build**; ≥ 1 of them returns for Round 2
on the revised build; ≥ 4 Phase III sessions in total; anonymous IDs (P4…, or new IDs per round); team members
don't count. HW4 sessions don't count.

**Baseline build = `934f6c7`**, the build P4 played. Tag it now (`git tag hw5-baseline 934f6c7`) and run the
other two Round 1 sessions on that exact commit, so P4 counts as baseline tester 1 of 3. That means **no
gameplay changes reach the baseline until Round 1 is done.** Tooling and fixes go on branches (section 6), and
any bug the verification turns up is fixed in the revised build. Tag `hw5-revised` after the revisions. Put
the tag and commit in every log row. In the report, say that P4's session also served DF#7.

**Co-op pairing:** best is two external testers per session. If only one is available, a team member partners
and follows, not leads (as in HW4 S2). Write that down.

**Intended experience (from HW4, keep it):** two players should feel tense but in control as they cover for
each other to get the book out, and should understand why they were caught or why a risk paid off.

**Test questions (☐ TEAM CALL).** These follow P4's session, so the remaining Round 1 sessions measure the
same things:
- **Q-Balance: is the Signal Jammer a limited resource players spend on purpose?** *Measures* (per pair):
  jammer picked up; charges spent at the grid on the way in; charges left at the end; grid method and
  crossing seconds; alarms; whether they mention saving a charge. *P4:* switches, 10 s, 0 alarms, 2/2 left.
- **Q-Usability: can a new pair find the objective and the route to it without help?** *Measures:* hints
  (and about what); time from the lobby to the vault plates; seconds stuck (≥ 60 s triggers a hint); debrief
  "where were you uncertain?". *Evidence so far:* P4 needed a hint about the vault; HW4 S1 "weren't sure
  where the book was".

**Common protocol (reuse P4's exactly):**
- The same starting instruction, read word for word: copy it from the DF#7 write-up into
  `docs/hw5_playtest_kit.md`.
- Seed 42, a full heist, ending in a win, a catch or the 4:30 timer. Restarts are allowed.
- Only the first attempt that reaches the Hall of Arms is scored for Q-Balance, because the grid is no
  longer new after that. Q-Usability is scored on the first attempt.
- A hint only after 60 s stuck. Log every hint and what it was about. A team-member partner follows and
  doesn't lead.
- Debrief: "How did you get past the lasers?", "What did you understand about the jammer?", "Where were you
  uncertain?", "What did you expect to happen?".
- Keep observation and interpretation in separate columns. Mark paraphrases as paraphrases.

Files: [`hw5_playtest_kit.md`](hw5_playtest_kit.md) (the facilitator script, measures, debrief and tally box) and [`hw5_playtest_log.csv`](hw5_playtest_log.csv) (one row per outside tester per session; P4 is row 1, session S4, taken from the DF#7 post).

---

## 4. Revisions (≥ 3, chosen from the Round 1 evidence, not ahead of it)

Requirements: ≥ 1 balance, ≥ 1 usability/polish, a third distinct one. Round 2 retests ≥ 2, **including the
balance change**. Each needs: observation → change (file, build) → expected effect → retest result → limitation.

**Leading balance candidate (from DF#7): re-arm the laser grid for the way out.** Today
`laser_corridor.gd` keeps the grid off once the book is taken. With that rule gone, the return trip is a second
crossing, with the book carrier's hands full, so a saved charge has a use.
- *Expected effect:* players keep at least one charge for the exit.
- *Success (DF#7's criterion):* ≥ 2 of 3 pairs deliberately keep a charge, or say they considered it, and
  the first crossing still takes ≤ 15 s.
- *Watch:* more catches on the way out, and the timer.
- *Don't build it yet.* Wait until the other two Round 1 pairs have played `hw5-baseline`. If they also
  finish with 2/2 charges, the evidence is 3 of 3. If they spend charges, rethink.
- *☐ TEAM CALL:* the exact rule. Options: the grid comes back on when the book is taken; or with the switch
  hand-off still working; or while the book carrier is in the room. Whether the "She Will Know" alarm also
  wakes the grid is part of the same call.
- *Round 2 retest:* the returning tester checks this change (it must be retested), plus one other.

**Leading usability candidate:** P4 needed a hint about the vault and HW4 S1 didn't know where the book was.
If Round 1 shows the same, add a clearer route or objective cue to the vault (☐ TEAM CALL what form).

Other candidates, if Round 1 supports them (☐ TEAM CALL which ones):

| Area | Candidate | Tunable / where |
|---|---|---|
| Balance | Case risk/reward: case noise radius (10 m), the librarian hearing a break from anywhere, case values ($1.5k–5k) | `display_case.gd`, `loot.gd` |
| Balance | Time pressure: `TIME_PER_ROOM` (30 s), `BASE_DURATION` (180 s) | `game_state.gd` |
| Balance | Threat density: `GuardBudget.ROOMS_PER_STAFF` (2), bell interval (3 s), librarian chase speed (4.5 m/s) | `guard_budget.gd`, `staff.gd`, `boss.gd` |
| Balance | Sneak that matters: slower detection or quieter steps while sneaking (README known limitation) | `guard.gd`, `player.gd` |
| Usability | One drop key for the book and items (P3, HW4 S2) | `player.gd`, `artifact.gd` |
| Usability | Volume slider; chase music or cue (P3; team note) | menu, `boss.gd` |
| Usability | A non-colour cue where colour matters (the brief asks): plate lamps, laser on/off, alert state | HUD text or icons |
| Technical | Staff animation break; player model glitch on the escape | `staff.gd`, `player.gd` |

---

## 5. Polish and usability checklist (rubric: 15 pts)

- Goals, controls, state, hazards, accepted/rejected actions, end states: walk the game once and note any
  that are unreadable. Check a rejected action (full hotbar, a case without the crowbar) gives feedback.
- **Accessibility:** for each cue that is only colour or only sound, add or name a second cue.
- Placeholders that distract: staff reuse the player body (keep it, and name it as an intentional omission
  if there's no time).

---

## 6. Verification and tooling (rubric: 5 pts in "Iteration", 5 in "Complete game")

Tools 1–3 are built on branch `hw5/verification-tools`: see [hw5_verification_tools.md](hw5_verification_tools.md).
**First result (2026-12-08):** the HW #4 pathing fix (navmesh agent radius 0.5) cut the Sculpture Hall in
pieces. The bench blocks its doorway and its middle row of props splits it in two, so whenever the Sculpture
Hall is in a run, the librarian can't get past it (seed 42: she never reaches the lobby or the Laser Corridor).
Every other room passes. This is in `hw5-baseline` too. **Fixed on branch `hw5/sculpture-hall-pathing`**
(the bench and the sign moved; 0 problems on 8 seeds, and the librarian reaches every room again). It belongs
in the revised build and is a candidate third revision: a technical problem that affects play, with
before/after evidence.

Engineering tasks Claude Code can do (each in its own PR, after a headless check):
1. **Frame-time logger:** a debug toggle that records average and worst frame time (and the 1 % low) over a
   play segment to a CSV, using `Performance` monitors. The brief asks for a measurement with a stated method.
2. **Guard path check:** a debug/editor script that, for each pool room, asks the navigation server for paths
   between every patrol point and doorway, and flags unreachable or too-tight ones. It backs up feedback item 2.
3. **Restart sync check:** a debug print, on host and client, of a run "fingerprint" (seed, room order, staff,
   loot spots, carried items, haul, charges) after each restart, so the two outputs can be compared.
4. **Submission script:** `tools/make_submission.py` writes `CAP4052_HW5_Goncalvez_Waisman_Serrano.zip`, and
   adds the HW5 report, log and README.
5. Remove or document the F1–F4 debug keys.

Human checks (record each in a **release verification log**):
- Smoke test: launch → full heist → end → Restart → Restart → Exit, from both host and client.
- Edge cases: the timer hits 0 as the book is delivered; a catch during delivery; both players press Restart at
  once; input during the getaway cutscene.
- **Clean package:** unzip into a fresh folder, import with Godot 4.7.2, run two instances, play. Ideally a
  second teammate on another PC. Write down what was checked.
- **Performance:** OS, CPU, GPU, RAM, graphics level; a stated segment (e.g. plaza → vault, seed 42).

---

## 7. Deliverables

| # | Item | File |
|---|---|---|
| 1 | Source + assets + build steps | repo → zip via `tools/make_submission.py` |
| 2 | README: title, names/PIDs, objective, controls, tested OS/**hardware**/engine, entry point, build/run, **Phase III changes**, known issues (updated), **new video link**, credits, contributions, GenAI disclosure (tools, sample prompts, verification) | `README.md` |
| 3 | Report, 4–6 pp + appendices: intended experience, definition of done, HW4 feedback table, questions and protocol, R1/R2 results, 3 revisions, balance rationale, verification and performance, reflection | `docs/hw5_report.md` |
| 4 | Raw test records | `docs/hw5_playtest_log.csv` |
| 5 | Video, 3–5 min, of the **final** build: launch, objective/controls, play with a meaningful choice, feedback, end, restart; name the Phase III changes | YouTube (unlisted) |

Before submitting: the video, README, report and source all describe the same build (tag `hw5-final`).

---

## 8. Schedule (fit to the Canvas deadline)

| Step | Work | Who |
|---|---|---|
| A. Baseline | Tag `hw5-baseline` = `934f6c7`; ~~write the kit; log P4~~ (done); confirm the two questions and write the definition of done. In parallel, on branches: tooling 1–3 and the verification pass on the 3 feedback items (bugs found are fixed for the revised build) | Claude Code (tools, log transfer) + team (decisions, play-tests) |
| B. Round 1 | 2 more external testers on `hw5-baseline`, same protocol (P4 is the first) | Team |
| C. Revise | Pick 3 revisions from the evidence; implement; tag `hw5-revised` | Team decides, Claude Code implements |
| D. Round 2 | ≥ 1 returning tester; retest the balance change + 1 other | Team |
| E. Release | Freeze; regression and edge cases; performance; clean-package test; README, report; video; zip | Team + Claude Code |

Steps B and D need real people's time and are the long pole. Book the testers first.
