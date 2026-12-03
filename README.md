# ShipLog

**Ship in public.** ShipLog is a public, on-chain work log for builders,
living on [gno.land](https://gno.land). Register a project, check in every
day with a short progress note, keep your streak alive, earn points, and
climb the shipping leaderboard. Other builders can give your project kudos.

No backend, no database, no admin keys — all state lives in the realm.

Built for the **Gnome Tavern Hackathon** (DoraHacks), targeting the
Builder Awards: a small, complete, actually-deployed thing that keeps
shipping — which is also exactly what the product itself is about.

## How it works

### Concepts

- **Project** — registered by any address (`RegisterProject`). One address
  can register many projects; project names are globally unique.
- **Check-in** — the project owner posts one progress note per day
  (`CheckIn`, ≤ 280 characters). Checking in on consecutive days builds a
  **streak**; miss a day and the streak resets to 1. A second check-in on
  the same day is a no-op.
- **Kudos** — any *other* address can give a project kudos (`Kudos`), once
  per address per project. No self-kudos.
- **Points** — a check-in earns 10 points + 1 per streak day beyond the
  first (capped at +10, so 10–20 per check-in). Each kudos earns the
  project 5 points.
- **Leaderboard** — the realm's home page ranks all projects by points,
  then total check-in days, then streak, then registration order.

### Pages (Render)

| Path       | Page                                             |
| ---------- | ------------------------------------------------ |
| *(home)*   | Shipping leaderboard                             |
| `p/<id>`   | One project: stats + full check-in timeline      |
| `u/<addr>` | One builder: all their projects                  |

## Code layout

```
gnowork.toml            workspace file linking the two packages locally
p/shiplogic/            pure rules package (no state, no chain deps)
  shiplogic.gno           day math, streak rules, points rules
  shiplogic_test.gno      unit tests for every rule incl. edge cases
r/shiplog/              the realm (state + permissions + rendering)
  shiplog.gno             RegisterProject / CheckIn / Kudos + state
  render.gno              leaderboard / project / builder pages
  shiplog_test.gno        end-to-end realm tests
```

All day/streak/points logic lives in `p/shiplogic` as pure functions of
day numbers, so the rules are deterministic and fully unit-tested. The
realm only adds state, caller checks and markdown rendering. User text
(project names, notes) is sanitized before it reaches rendered markdown.

Package paths (testnet demo namespace for now):

- `gno.land/p/demo/shiplogic`
- `gno.land/r/demo/shiplog`

## Local development

Requires the `gno` toolchain (built from
[gnolang/gno](https://github.com/gnolang/gno) v1.8.0 in our setup).

```bash
# run all tests (pure package + realm)
gno test ./p/shiplogic ./r/shiplog

# verbose
gno test -v ./p/shiplogic ./r/shiplog

# lint + format check
gno lint ./p/shiplogic ./r/shiplog
gno fmt -diff p/shiplogic r/shiplog
```

Current status: 17/17 tests pass, lint clean.

## Deployment

Deployment to the Onyx testnet (`onyx-1`) is the next milestone
(scheduled ahead of the submission deadline to leave room for the
chain's package-activation review). A one-command `deploy.sh`
(faucet → key → `addpkg` for both packages) will land with it, so the
project can be redeployed from scratch in minutes if the testnet is
ever reset.

## Rules summary (from `p/shiplogic`)

- Streak: first check-in = 1; next-day check-in = +1; gap of 2+ days = reset to 1.
- A streak whose last check-in was 2+ days ago displays as expired (0)
  even before the next check-in formally resets it.
- Points per check-in: `10 + min(streak - 1, 10)`. Points per kudos: `5`.
