# HW #5 polish and accessibility audit

A code audit against the brief's **Usability and feedback** and **Coherent polish** rows: goals, controls,
relevant state, hazards, accepted and rejected actions, and end states must be readable, and "where important
information depends on color or sound, provide another useful cue". Rubric: 7 + 3 of the 15 usability points.

**Method:** read every script that tells the player something (HUD, hotbar, prompts, the end card, plates,
gates, the laser grid, the jammer, guards, the menu) on `main` (`934f6c7`, the same code as `hw5-baseline`),
2026-12-08. **This is a code reading, not a playtest:** each finding says what the code does. Check it in-game
before fixing (a ☐ in the last column), and don't count it as tester evidence.

**Where fixes go:** never `hw5-baseline` (Round 1 isn't finished). A fix goes in the revised build. Anything
that could change the Round 1 measures (hints, finding the vault, using the jammer) is flagged ⚠, because it
muddies the Round 1 vs Round 2 comparison (see "Timing" at the end).

---

## 1. Cues that rely on colour or sound only

| # | Cue | What carries it now | Second cue? | Finding | Proposed fix | Size |
|---|---|---|---|---|---|---|
| A1 | **Pressure plate pressed** (the vault plates, the Laser Corridor switches, the Twin Archives plates: all `PressurePlate`) | The gem turns red → green (`pressure_plate.gd:9`, `_update_visual` :60). The cap sinks 3 cm (`SINK`, :11). | **Weak.** A 3 cm sink is hard to see. Elsewhere there's a second cue: the vault door's lamp for that plate lights (`vault_door.gd:65`), the grid's beams vanish, the Twin Archives lamps light. But **none of them is at the plate itself**, and red/green is the pair most colour-blind players can't tell apart. | The plate's own state is colour-only. | Make the gem's **brightness** change too (dim idle, bright pressed), and sink the cap further (e.g. 8 cm). Optionally a short click sound. Readable without colour, and one file. | S |
| A2 | Guard chasing | Her lamp turns warm white → red (`guard.gd:44-45`) | **Yes:** the HUD's "ALERT!" text (`hud.gd:62`), and she runs. | OK | — | — |
| A3 | Twin Archives exit open | The lamps turn amber → green (`twin_plate_lamps.gd:10-11`) | **Yes:** waiting lamps fade out over 2 s, open lamps burn steady, and the gate slides open. | OK | — | — |
| A4 | Staff bell / a case breaking (sound) | Bell or glass crash | **Yes:** "She's coming…" on both screens (`staff.gd:19`, `display_case.gd:86`, `boss.gd:69`). | OK | — | — |
| A5 | Tripping the laser grid | Zap sound | **Partly:** the beams flash bright (`laser_grid.gd:183`). Nothing says it was heard: the noise brings nearby guards (`_check_players` :110), unlike a case, which brings the librarian and the text. | Minor | Optional: a short "Alarm tripped" line, the same style as "She's coming…". ⚠ (it touches the grid) | S |
| A6 | Jammer refusals | Dud sound | **Yes:** "Jammer empty", "Nothing to jam in range", "You don't have the jammer" (`gadget_jammer.gd:20-22`). | OK | — | — |
| A7 | Alert state on the HUD | "ALERT!" in red / "Quiet" in white | The words themselves. | OK | — | — |
| A8 | Selected hotbar slot | Gold border | **Yes:** the border is thicker and the slot darker (`hotbar.gd`, `_style_picked`). | OK | — | — |
| A9 | **Time running out** | The timer text only (`hud.gd:55`); same size and colour from 4:30 to 0:01 | **None.** There's no warning that time is nearly up, and time pressure peaks on the way out with the book. | Missing state cue | Under 1:00 (and again under 0:30): the timer grows and pulses, a line "1 minute left!" shows once, and optionally a tick sound. Use size and motion, not only red. | S |

## 2. Refused actions

| # | Action | Feedback now | Finding | Proposed fix | Size |
|---|---|---|---|---|---|
| B1 | **Aiming at a case without the crowbar in hand** | **None.** The pry prompt only shows with the crowbar in hand (`hotbar.gd:96`, `player.gd:177`). A case isn't "interactable", so E does nothing and nothing is shown. | Silent refusal. HW4 S1 had the crowbar and didn't know what it was for. | Aiming at a whole case: if the crowbar is in your hotbar, "Pick the crowbar [n] to pry it open"; if not, "Locked. A crowbar would open it". ⚠ (it tells players the crowbar exists) | S |
| B2 | Jammer with no charges / nothing in range / not yours | A message (A6) | OK | — | — |
| B3 | Picking up with a full hotbar | "Hotbar full: drop something [G]" (`player.gd:194`) | OK | — | — |
| B4 | Throwing or using a gadget while carrying the book | The bar dims and says "Both hands on the book" (`hotbar.gd:267-270`) | OK | — | — |
| B5 | E on anything while carrying the book | The prompt reads "Press E to drop" | OK | — | — |
| B6 | Walking into a shut exit gate or the shut vault door | The door itself. The Twin Archives plates have a pop-up hint; **the vault plates have none.** | P4 needed a hint about the vault; HW4 S1 "weren't sure where the book was". | **This is the usability revision candidate:** decide it from Round 1 (kit Q-Usability), not now. Ready-made option: an `ItemHint` over each vault plate, like the Twin Archives plates. ⚠ | S |

## 3. Goals, controls, state and end states

| # | Area | Now | Finding | Proposed fix | Size |
|---|---|---|---|---|---|
| C1 | **Pickup prompts** | Loot names itself ("Press E to pocket: Ring of Gyges ($300)"). The jammer, crowbar, Heel, coin and **the book** all say "Press E to interact" (`player.gd:10`). | Generic prompt for the items that matter most | "Press E to take: Signal Jammer", "… Crowbar", "… Heel of Achilles"; for the book, "Press E to take the book (both hands)". A `prompt()` on `Carryable` and the artifact; `player.gd` already uses `prompt()` when there is one. ⚠ (mild) | S |
| C2 | **End-card reason** | "Caught by the guard!" (`guard.gd:232`) | Elsewhere the game calls her the **librarian** (the objective, "She's coming…"). The card doesn't say **who** was caught or **where**, but the intended experience is that players "understand why they were caught". | "The librarian caught you in the Sculpture Hall." / "… caught your partner in …". The host knows the target and the room. It also helps record playtests. | S |
| C3 | **Exit** | No Quit or Leave button anywhere. You leave by closing the window (`NetworkManager.leave_game()` exists but nothing calls it). | The brief's smoke test includes "exit". Closing the window works, but a button reads better. | A **Quit** button beside Restart on the end card, and one on the main menu. | S |
| C4 | **Joining from another PC** | The host's menu hides as soon as they press Host (`main.gd:62`). "Waiting for your partner…" doesn't show the host's address, and the joiner has to type it. | Two-PC play (the README's step 4, the clean-package check) needs the IP from somewhere else. | Add the host's LAN address(es) to the waiting line: "Waiting for your partner… Join at 192.168.1.23". | S |
| C5 | Own stealth state | Sneaking only slows you. Posing as a statue (outside plinths) has no cue on your own screen. | Minor: players can't tell they're hidden | Optional small HUD tag ("Sneaking", "Posing as a statue"). README already lists sneaking as a known limitation. | S–M |
| C6 | Drop keys | G puts an item down, E puts the book down (HW4 P3 found this confusing) | Known; HW4 report §9.5 | A revision candidate only if Round 1 shows it. ⚠ | M |
| C7 | Sound settings | No volume control | Known limitation (README) | Optional: a master volume slider in the menu | M |
| C8 | Text size | Hotbar hints and slot keys are 13 px (`hotbar.gd`). The UI scales with the window (`canvas_items` stretch). | Fine at 1080p; check on a laptop screen | Check in the smoke test | — |

## 4. Coherent polish (presentation)

| # | Item | Status |
|---|---|---|
| D1 | Night staff reuse the player's body | Intentional omission (report §8, README). Keep as is. |
| D2 | Staff animation breaks when they see a player; the player model glitches during the escape | Known bugs from HW4. Investigate separately (a technical "third revision" candidate). |
| D3 | Abrupt transitions | The getaway scene → end card and restart → new run both work as designed. Check in the smoke test (release log 1.5, 1.7). |

---

## Summary and recommendation

**Already good:** the "She's coming…" text backs up every bell and case, the jammer explains every refusal,
the full hotbar and the carried book both say so, the chase has the "ALERT!" text, and the Twin Archives lamps
work without colour. The brief's accessibility point is mostly covered. Two gaps stand out:

1. **A1, the plate gems:** state shown by red/green only, at the plate. The clearest accessibility fix.
2. **B1, a case without the crowbar:** the one silent refusal. The brief names "accepted/rejected actions".

**Small fixes with no effect on the test questions:** A1, C2, C3, C4 and A9. Each is one or two files and
none affects how players find the jammer, the grid or the vault.

**Wait for Round 1:** B6 (the vault hint) is the likely usability revision. Decide it from the evidence.
B1, C1 and A5 help new players notice items, so they could change the Q-Balance and Q-Usability measures.

## Timing

Round 1 runs on `hw5-baseline`, so nothing here changes it. Two options for the rest:
- **Fix the five now, on a branch, and merge them into the revised build.** Report them as "other changes, not
  playtest-driven" (as the HW4 report did). They don't touch the two test questions, so Round 2 stays
  comparable.
- Fix B1 and C1 with the revisions after Round 1, and name them as possible confounds in the Round 2
  limitations.

**Outcome:** the status table below lists what was fixed, and when.

---

## Status on 2026-12-10 (`hw5/round2-fixes`)

Code changes, checked headless only; confirm each in the smoke test.

| # | Status |
|---|---|
| A1 | Done before this date: the gem dims and swells as well as changing colour. |
| A5 | Done: "Laser alarm tripped!" on both screens (`laser_grid.gd`). |
| A9 | Done before this date: the timer grows and pulses under 1:00. |
| B1 | Done: "Pick the crowbar [n] to pry it open" / "Locked. A crowbar would open it" (`hotbar.gd`, `player.gd`). |
| B6 | Done in Round 2 revisions: shoe prints on the plinths, no heels in the vault (PR #86). |
| C1 | Done: "Press E to take: <name>"; the book says "(both hands)" (`carryable.gd`, `artifact.gd`). |
| C2, C3, C4, C7 | Done before this date. |
| C5 | Partly: a closet shows "Hidden in the closet" under the top bar; sneaking now crouches the view and body. |
| D1 | Out of date: staff have their own model (PR #81). |
| D2 | Staff: every state plays an existing clip (headless check). Escape: both thieves are hidden during the getaway. Both to confirm in play. |

