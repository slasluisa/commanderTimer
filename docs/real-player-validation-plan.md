# Real Player Validation Plan

## Goal

Run 3 short Commander playtests with real players, capture friction quickly, and convert the top issues into code changes.

## Session Setup

- Use 3 separate groups when possible: one 4-player pod, one 2-player quick run, and one 5-6 player table.
- Test at least one iPhone-sized device and one larger device or landscape run.
- Start from a fresh install once, and from an existing saved game once.

## Script

1. Launch the app and begin a game without explanation.
2. Ask players to identify how to start the game, pass turns, pause clocks, and edit a player.
3. Ask them to use at least one tool: dice, coin flip, or high roll.
4. Ask them to use one mode deck.
5. Ask them to search for a card and open details.
6. Ask them to recover from one failure case:
   Search with airplane mode on, then retry.
7. Ask them what felt confusing, slow, too hidden, or too loud.

## Friction Log

For each issue, record:

- Scenario
- Device and orientation
- Number of players
- What the player tried
- What they expected
- What happened instead
- Severity: `High`, `Medium`, or `Low`
- Frequency: `One player`, `Some players`, or `Most players`

## Prioritization Rule

Fix first:

- Anything that blocks starting or advancing a game
- Anything that causes players to lose state or distrust the timer
- Anything multiple players fail to discover without coaching
- Anything that feels worse on larger player counts or landscape

## Exit Criteria

The checklist item is complete when:

- At least 3 real playtests were run
- The top 3 friction points were written down
- Those top 3 issues were fixed in code
- One follow-up session confirmed the fixes helped
