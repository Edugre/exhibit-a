# HW #5 playtest kit

Everything a facilitator needs to run every HW #5 session the same way. It follows the protocol of P4's
session (DF#7), so P4 counts as Round 1 tester 1 of 3. Record what testers **actually do and say**: the brief
doesn't accept invented testers or observations. Fill in `hw5_playtest_log.csv` (one row per outside tester
per session) on the same day, then copy the counts into the report.

Items marked **☐ TEAM CALL** must be decided by the team before the next session.

---

## 1. What we're testing

**Intended experience:** two players should feel tense but in control as they cover for each other to get the
book out, and should understand why they were caught or why a risk paid off.

**☐ TEAM CALL: confirm both questions.** They're drafted from P4's session and the HW4 report.

- **Q-Balance: is the Signal Jammer a limited resource players spend on purpose?**
  Round 1: P4 and P5 both picked the jammer up and knew it had two uses, but crossed on the floor switches and
  finished with 2/2 charges. In the baseline the grid stays off once the book is taken, so a saved charge is
  never useful.
- **Q-Usability: can a new pair find the objective and the route to it without help?**
  Round 1: P4 and P5 both needed a hint about the vault plates. P5 read the plinths as places for the Heel of
  Achilles. In HW4, S1 "weren't sure where the book was".

## 2. Builds

| Round | Tag | Commit | Notes |
|---|---|---|---|
| Round 1 (baseline) | `hw5-baseline` | `934f6c7` | The build P4 played. **No code changes until all Round 1 sessions are done.** |
| Round 2 (revised) | `hw5-revised` | `4eeef9d` | The baseline plus the revisions in section 2.1 (PRs #86, #87, #89, #91 and #93). Tagged 2026-12-10. |

### 2.1 What changed for Round 2

What a facilitator needs to know to watch for it. **Don't tell testers any of this.**

| Change | What it looks like in play | Why (Round 1 evidence) |
|---|---|---|
| **Grid switches are hidden fuse boxes** (balance) | No floor pads in the Hall of Arms. A small grey box sits low on the right-hand wall, behind a crate, on each side of the grid. Hold E on it and the grid is off only while you hold. | P4 and P5 crossed on the free floor switches and never fired the jammer. |
| **Grid re-arms for the way out** (balance) | When the book is taken, both players see "The laser grid is back online". The grid is on again on the way back. | A saved charge had no use, because the grid stayed off after the book was taken. |
| **A memo in the Lobby** | Pinned to the wall behind the ticket desk: where the fuse boxes are. It needs the zoom to read from the floor. | The fuse boxes are hidden on purpose; the memo is the one fair clue. |
| **Vault plinths read as standing spots** (usability) | Dusty shoe prints on top of both plinths. No Heel of Achilles ever spawns in the vault gallery. | P4 and P5 needed a vault hint; P5 tried to put the heel on a plinth. |
| **Controls card stays until you move** (usability) | The card is up until the player first moves, then 4 s more. "Hold Tab: controls" in the top bar. | P5: it went too fast to read. |
| **Zoom on right click** | Holding right click zooms in. | P5 asked for a way to read labels and look at artifacts. |
| **Loot outline** | Loot gets a gold rim while aimed at. Props don't. | P5 took a display shield for something to take. |
| **Sneak crouches** | Ctrl lowers the view and crouches the body. | P5: sneaking didn't look like crouching. |
| **Hint bubbles wait to be read** | The jammer's and crowbar's bubbles (they're in the van now, not on the ticket desk) stay until read or picked up, and come back if you walk off and return. | P5: the pop-up went too fast to read. |
| **Clearer prompts** | Pickups name themselves ("Press E to take: Signal Jammer"). A shut case says you need the crowbar. Tripping the grid shows "Laser alarm tripped!". | Audit findings B1, C1, A5. |
| **The librarian's wicket** | Each puzzle gate has a small locked door in it. While the gate is shut, the librarian lets herself through it (it swings open); players and night staff still can't pass. | Team change after Round 1 (PR #89), not from tester evidence. |
| **Round 1 polish** (PR #91) | A small dot in the middle of the screen. Small items count as aimed at when you're close to them. Looking straight up no longer flips the view. Firing the jammer at nothing shows, under the crosshair: "Nothing to jam here: the jammer shuts down laser grids". Hint bubbles are darker with bigger text. | P6 asked for a crosshair; P6 and P7 found items hard to pick up; P7's view flipped; P7 missed the jammer's message; P7 and P8 found the hints hard to read. If a tester fires the jammer at something else first, note it beside unaided jammer use. |
| **Gadget pick-up card** (PR #93) | Whoever picks up the jammer or the crowbar gets a card on the left of their screen for 8 s: "Picked up: …" and how to use it. Once per gadget per heist. | P7 and P8 asked for a pop-up when you pick up a gadget. It tells the player what the jammer does, so note whether they read it, and whether they still fired before any hint. |
| **Hiding closets** | One tall louvred closet per room. E to get in, E to get out. The librarian can't see you inside, but if she's right behind you she pulls you out. | P5 asked for somewhere to hide during a chase. |

Several of these ship together, so Round 2 can't separate their effects. Say so in the report.

Write the tag **and** the commit in every log row. Check before each session: `git log -1 --oneline` on the
machine that hosts.

## 3. Who plays

- **Round 1:** P4 is done. Two more **outside** testers: **P5, P6** (continue the numbering; returning HW #4
  testers keep P1–P3 and are marked *returning*). Team members don't count.
- **Round 2:** at least one Round 1 tester comes back on the revised build (P4, P5 or P6). Extra new testers
  are welcome: give them new IDs.
- **Pairing:** two outside testers together is best (P5 + P6 in one session gives two baseline testers at
  once). Otherwise a teammate partners and **follows, doesn't lead**. Tell the teammate before the session:
  no pointing, no explaining, no picking up the jammer for them, no crossing the grid or finding the vault
  first on purpose. Log the partner in every row.
- IDs only, never names: on paper, in the log, and in anything pasted into an AI tool.
- If a tester might come back for Round 2, **don't explain the jammer, the grid or the vault after the
  debrief.** They'd come back knowing it.

## 4. Setup (before they arrive, about 5 min)

- [ ] The right build (section 2) on both machines. Host started, **room seed `42`** typed into the menu's
      Room seed field, client one click from Join. Seed 42 gives Lobby → Hall of Arms (Laser Corridor) →
      Sculpture Hall → Security Office → Gallery + Vault, with the same loot and the same two night staff.
- [ ] Sit where you can see **both** screens, or at least the outside tester's.
- [ ] This kit, a pen, and a printed tally box (section 9) for each pair.
- [ ] Optional screen recording, started only after a clear yes in step 5.

## 5. Welcome (read)

> "Thanks for helping. We're testing the game, not you, so there are no wrong moves. I'll mostly stay quiet and
> take notes. Afterwards I'll ask a few questions. It takes about 15 minutes."

To record: *"Is it OK if I record the screen? Only the team will see it."* Record only on a clear yes, and write
the answer down. Don't explain the game, the controls, the jammer, the lasers or the vault. Don't let them see
this kit.

## 6. Starting instruction (read exactly this, then start)

> "You and your partner are thieves breaking into a museum at night. Your goal is to steal the Last Book of
> Alexandria from the vault and get it into your van before time runs out. If the librarian catches either of
> you, it's over. Please think out loud as you play. I won't help unless you're completely stuck."

The client joins and the timer starts. Use the **in-game timer** as the clock: write down what it reads at each
moment below. Seconds between two moments = the earlier reading − the later reading.

## 7. Task, limit and scoring

- **Task:** the full heist, the book delivered to the van.
- **Each attempt ends** at the first of: a win, a catch, or the timer (4:30 on seed 42).
- **Restarts are allowed** from the end card. The session ends when they win or decide to stop. Log every
  attempt: number, how it ended, the room, and the timer reading.
- **Scored attempt:** the **first attempt that reaches the Hall of Arms**. Q-Balance and Q-Usability are
  measured on it, because after it the grid and the route are no longer new. Later attempts are logged but
  not scored. (Note anything striking from them under observations, as the DF#7 post did for P4's attempt 2.)

## 8. During the session

**Rules for you:**
- **Neutral prompt** (not a hint): if they go quiet, *"What are you thinking right now?"* Log it.
- **Hints:** only after they're stuck at one spot for **60 s** on the timer. First hint: *"Look around the
  room."* If they're still stuck 60 s later, a stronger one is allowed. Write the timer reading and the
  **exact words** of every hint, and what it was about. A hint given earlier than 60 s is **off-script**: still
  log it, and mark it.
- **Questions from the tester** ("what does this do?"): answer *"What do you think it does?"* or *"Try it and
  see."* It's not a hint unless you tell them something.
- Write **what happened**, not why. ✔ "P5 walked past the ticket desk twice." ✘ "P5 didn't notice the jammer."

**Lobby (start → entering the Hall of Arms):**
- Did they read the controls card at the start, or hold **Tab** later? (who)
- Round 2: did anyone read the **memo** behind the ticket desk (walked up to it, or zoomed in on it)? Who,
  and what did they say? Did they use the **zoom** anywhere? Don't point either out.
- The jammer's pop-up appears over the ticket desk the first time each player walks into the Lobby, for about
  6 s. Did they look at it, stop, read it aloud or mention it? (who) Don't point it out.
- Who picked up the jammer, and at what timer reading? Anything said about the jammer, the pop-up, the hotbar
  text ("LMB / Q: jam") or the "2/2" on its slot: write their words.

**Hall of Arms, way in (Q-Balance):**
- **T1:** timer when the first player enters the Hall of Arms. **T2:** timer when **both** are past the grid.
  Grid time = T1 − T2.
- What they tried first (switches / walked at the beams / jammer / talked it over / Round 2: searched the
  room).
- Round 2: did anyone **find a fuse box**? Which one, timer reading, and how (after the memo, by searching,
  by chance). Did the one across find the far box to bring the partner over?
- **Alarms:** tally each walk into live beams.
- **Method:** switches (Round 2: fuse boxes) / jammer / both / didn't get past. If they jam: who fired, and did
  **both** cross in the 6 s?
- Anything said about charges or saving the jammer: their words, marked **before** or **after** firing.
- **Charges left** after the grid (2/2, 1/2, 0/2).

**Gallery and vault (Q-Usability):**
- **G:** timer when the first player enters the Gallery. **V:** timer when the vault door opens (both plates
  at once). Vault time = G − V.
- Where they looked and what they tried before finding the plates. Hints given here, and what about.

**Way out (Round 2: the revised build re-arms the grid):**
- Charges left when they reach the grid with the book. **Return method:** switches / jammer / both / didn't.
  Return grid time and alarms (same T1/T2 rule). Who carried the book. Catches on the way out.

**Rest of the run (light notes):** each catch (timer, room, who caught them, whether a bell came first);
charges at the end; outcome and time left. Round 2: did anyone **hide in a closet**? When, from whom, and did
it work (she searched and left, or pulled them out)? Did anyone crouch on purpose?

**If the game crashes or blocks play:** write down what happened and when, fix it, and run a fresh session.
Don't report gameplay results from a blocked run, but do log the attempt.

## 9. Debrief (right after, read each question, write their words)

Ask each tester separately if you can, or at least write who said what. Don't correct or explain anything until
all the questions are done. Write quotes in quotation marks. If you can't keep up, summarize and mark it
**(paraphrase)**.

1. > "How did you get past the laser grid? How did you decide?"
2. > "What did you know about the jammer before you used it?"
   (If they never fired it: > "Did you notice anything that could help with the lasers?")
3. > "What did you expect to happen after you used it?"
4. > "Where were you unsure what to do?"
5. > "What caused your last failure or success?"
6. Round 2 only: > "How did you get past the lasers on the way out? How did you decide?"

Don't ask "Did you think about saving a charge?": it gives away the answer.

Then: *"Thanks, that's really helpful."* Only now may you answer their questions, and not the jammer, grid or
vault ones if they might come back (section 3).

### Tally box (one per pair)

| | |
|---|---|
| Session / date / round | |
| Build tag / commit | |
| Testers (ID, new or returning) | |
| Partner (outside tester ID, or teammate) | |
| Recording permission | Y / N |
| Read the start card / held Tab (who) | |
| Noticed the jammer pop-up (who, how) | |
| Attempts (each: how it ended, room, timer) | |
| **Scored attempt #** (first to reach the Hall of Arms) | |
| Jammer picked up (who, timer) | |
| **Unaided jammer use** (fired at the grid before any hint) | Y / N |
| **Grid time** T1 − T2 | ___ − ___ = ___ s |
| **Alarms** at the grid / **method** | |
| Said about charges or saving (quote, before/after) | |
| **Charges left** after the grid / at the end | _ / 2 , _ / 2 |
| **Vault time** G − V | ___ − ___ = ___ s |
| Way out (Round 2): charges at the grid, method, time, alarms | |
| Round 2: memo read (who) / zoom used / fuse box found (which, timer, how) | |
| Round 2: hid in a closet (when, from whom, outcome) | |
| **Hints** (count; each: timer, exact words, what about, on/off-script) | |
| Neutral prompts | |
| Final outcome and time left | |
| Other observations (what happened) | |
| Debrief answers (quote or marked paraphrase) | |

## 10. After they leave (same day)

1. Add one row per outside tester to `hw5_playtest_log.csv`. A field that wasn't recorded says `not recorded`.
   Never fill a gap from memory or guesswork.
2. Keep observation and interpretation in separate columns. "P5 spent 45 s in the Gallery before finding the
   plates" is an observation; "the plates are hard to spot" is a hypothesis.
3. Note anything off-script (an early hint, a teammate who helped, a measure you couldn't time) in
   `limitations`.

## 11. Between rounds: revise

1. List the problems **observed** in Round 1, citing log rows. Prioritize them.
2. Implement **at least three distinct changes**: ≥ 1 balance, ≥ 1 usability or polish, and a third. Two
   cosmetic tweaks to the same cue count as one. For each, write down the expected effect before Round 2.
3. Tag the build `hw5-revised` and write the commit in section 2.

## 12. Round 2 checklist

- [ ] Same seed (42), same starting instruction, same limit, same scoring rule and measures, plus the way-out
      measures and debrief question 6.
- [ ] At least one returning Round 1 tester. Their familiarity is a limitation: say so in the report.
- [ ] The **balance change is retested**, plus at least one other change, with comparable measures.
- [ ] Mixed or worse results are reported honestly. Full credit doesn't need every number to improve.
