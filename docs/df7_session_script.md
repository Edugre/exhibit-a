# DF#7 session script (print this, one copy per session)

Goes with `df7_test_plan.md`, which has the question, the hypothesis and the reasons for each rule. This sheet is
just what to **do and say**, in order. Lines in quotes are read **word for word**. Everything else is for you.

**Tester IDs:** continue from HW#4. New people are P4, P5, P6... Returning HW#4 testers keep their ID
(P1–P3) and are marked *returning*. Write IDs only, never names, on this sheet and in anything you paste into
an AI tool.

**Pairing:** the game needs two players. Best is two of your people together (P4 + P5). If you have an odd
number, a teammate partners the last one and **follows, doesn't lead**. Tell the teammate before the session:
no pointing, no explaining, no picking up the jammer for them, no crossing the grid first on purpose.

---

## A. Setup (before they arrive, ~5 min)

- [ ] Build: `main` at `934f6c7`. Host started, **room seed 42** typed in, client one click from Join.
- [ ] Sit where you can see **both** screens (or at least the new tester's).
- [ ] This sheet, a pen, and the tally box in section F ready.
- [ ] Optional: screen recording ready, but only start it if they say yes in step B.

## B. Welcome (read)

> "Thanks for helping. We're testing the game, not you, so there are no wrong moves. I'll mostly stay quiet and
> take notes. Afterwards I'll ask a few questions. It takes about 15 minutes."

If you want to record: *"Is it OK if I record the screen? Only the team will see it."* Record only on a clear
yes. Write the answer down.

Don't explain the game, the controls, the jammer or the lasers. Don't let them see this sheet.

## C. Starting instruction (read exactly this, then start)

> "You and your partner are thieves breaking into a museum at night. Your goal is to steal the Last Book of
> Alexandria from the vault and get it into your van before time runs out. If the librarian catches either of
> you, it's over. Please think out loud as you play. I won't help unless you're completely stuck."

Client joins → the timer starts. From now on, use the **in-game timer** as your clock: write down what it reads
(e.g. "3:52") at each moment below. Seconds between two moments = earlier reading − later reading.

## D. While they play: what to watch and write

### Rules for you
- **Allowed to say:** if they go quiet for a while, *"What are you thinking right now?"* That's a neutral prompt,
  not a hint. Log it.
- **Hints:** only if they're stuck at one spot for **60 s** (one minute on the timer). Then say *"Look around the
  room."* Write the timer reading and the exact words. If they're still stuck 60 s later, you may give a
  stronger hint. Write it word for word too. Every hint counts.
- **Answering questions:** if they ask you something ("what does this do?"), say *"What do you think it does?"*
  or *"Try it and see."* Don't count that as a hint unless you tell them something.
- Write **what happened**, not why. ✔ "P4 walked past the ticket desk twice." ✘ "P4 didn't notice the jammer."

### Lobby (start → entering the Hall of Arms)
Watch for, and tick or write the timer reading:
- Did they read the controls card at the start, or hold **Tab** later? (Y/N, who)
- The jammer's **pop-up** ("Signal Jammer … 2 charges") appears over the ticket desk the first time each
  player walks into the Lobby, for about 6 s. Did they look at it, stop, read it aloud or mention it? (Y/N,
  who.) Don't point it out.
- Did anyone go to the **ticket desk**? Did anyone pick up the **jammer**? Who, at what timer reading?
- Anything said aloud about the jammer, the pop-up, the hotbar text ("LMB / Q: jam") or the **2/2** on its slot? Write
  their words.
- Did anyone fire the jammer here (at nothing)? A miss costs no charge, but note it.

### Hall of Arms (the laser grid). This is the scored part.
- **T1:** timer reading when the first player enters the Hall of Arms.
- What do they try first? (look at the switches / walk at the beams / use the jammer / talk it over)
- **Alarms:** tally every time someone walks into the beams.
- **Method:** switch hand-off / jammer / both / didn't get past.
- If they jam: timer reading, who fired it, and did **both** get across in the 6 s? (Y/N)
- Anything said about charges or saving the jammer, **before** or **after** they fire it. Write their words and
  mark *before* or *after*.
- **T2:** timer reading when **both** players are past the grid.
- **Charges left** after the grid: look at the slot (2/2, 1/2, 0/2).

### Rest of the run (light notes only)
- Each catch: timer reading, room, by whom (night staff's bell → librarian).
- Did they use the jammer again later, e.g. on the way out with the book? Charges at the end.
- Outcome: won (time left), caught (where), timed out.

### If they're caught
They may restart from the end card. Write *"Attempt 2 starts"* and carry on. Only the **first attempt that
reaches the Hall of Arms** is scored. Later attempts are logged in the attempt list but not scored. End the
session when they win or say they want to stop.

### If the game crashes or blocks play
Write down what happened and when. Fix it, then run a fresh session. Don't report gameplay results from a
blocked run.

## E. Debrief (right after, read each question, write their words)

Ask each tester separately if you can, or at least write who said what. Don't correct them or explain anything
until all questions are done.

1. > "How did you get past the laser grid? How did you decide?"
2. > "What did you know about the jammer before you used it?"

   If they never picked it up: > "Did you notice anything that could help with the lasers?"
3. > "What did you expect to happen after you used it?"
4. > "Where were you unsure what to do?"
5. > "What caused your last failure or success?"

Write quotes in quotation marks. If you can't keep up, write a summary and mark it **(paraphrase)**.

Then: *"Thanks, that's really helpful."* Now you may answer their questions about the game.
If they might test again later (for HW#5), don't explain the jammer or the grid: they'd come back knowing it.

## F. Tally box (fill in for each pair)

| | |
|---|---|
| Session / date | |
| Testers (ID, new or returning) | |
| Partner (outsider or teammate) | |
| Recording permission | Y / N |
| Read the start card / held Tab | |
| Noticed the jammer pop-up (who, how) | Y / N |
| Attempts (each: how it ended, where, timer reading) | |
| **Scored attempt** (first to reach the grid) | # |
| Jammer picked up before the grid? Who, timer reading | |
| **Unaided jammer use** (fired at the grid before any hint) | Y / N |
| **T1 − T2 = grid time** | ___ − ___ = ___ s |
| **Alarms** at the grid | |
| **Method** | switches / jammer / both / didn't |
| Both crossed in one jam? | Y / N / n/a |
| **Charges left** after the grid | _ / 2 |
| Said they knew charges were limited **before** firing? (quote) | Y / N |
| **Hints** (count; each: timer reading + exact words) | |
| Neutral prompts given | |
| Final outcome and time left | |
| Other observations (what happened) | |
| Debrief answers (quote, or marked paraphrase) | |

## G. After they leave (same day)

1. Copy the tally box into `df7_test_plan.md` section 7, one per pair.
2. Check the result against the hypothesis's **supported / not supported / partly** rules in
   `df7_test_plan.md` section 2. Decide which one it is from the numbers, not from how the session felt.
3. Write your interpretation (why you think it happened) **separately** from the observations.
4. Note anything that went off-script (an extra hint, a teammate who helped) as a limitation.
