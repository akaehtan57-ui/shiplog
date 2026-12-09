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

- `gno.land/p/g1gjsadfkq8ps5hqv0c6umptvfyglepc6xge92k7/shiplogic`
- `gno.land/r/g1gjsadfkq8ps5hqv0c6umptvfyglepc6xge92k7/shiplog`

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

Deployed to the Onyx testnet (`onyx-1`) — see below. New packages start
out **inert** and need the chain's automatic GPAS review before they go
live, so deployment is deliberately ahead of the submission deadline.

```bash
# one-command deploy (both packages, via a local reverse proxy —
# the VM's gnokey cannot reach the Onyx RPC directly)
./deploy.sh            # deploys p/shiplogic, then r/shiplog
./deploy.sh --dry-run  # simulate only, no broadcast
```

- Deploy key: `shiplog-deploy`, address `g1gjsadfkq8ps5hqv0c6umptvfyglepc6xge92k7`
  (mnemonic + passphrase kept in `.deploy/key-output.txt`, 600 perms,
  never committed). Faucet: https://faucet.gno.land (onyx-1).
- Live realm (after GPAS activation): https://onyx.testnets.gno.land/r/g1gjsadfkq8ps5hqv0c6umptvfyglepc6xge92k7/shiplog

### Deployment status

- [x] Faucet claimed for the deploy address (100 GNOT, 2026-12-06)
- [x] `./deploy.sh` run — p/shiplogic tx `6lw22lwpMxzMC2dMScWJc1hP7O7zlwOVYdVoZXHfRdQ=`, r/shiplog tx `FWOAu67QzbzZdK+8FLitgg5p+jvYgkLxm3fdN4nc5VU=` (heights 1657326/1657327, 2026-12-06)
- [x] GPAS activation confirmed (realm page renders, 2026-12-06)
- [x] Live smoke test passed 2026-12-06: RegisterProject "ShipLog" (tx `m4BVFz/Pad1cSgNmFf8+KcT+9QSU9gKzscu3/o9NWKs=`) + first CheckIn (tx `F61Wrdpg/fdO65jR8g9p6lzXAOnWEMQOIHfQXB+JAnA=`); project page shows streak 1, 10 points

## Rules summary (from `p/shiplogic`)

- Streak: first check-in = 1; next-day check-in = +1; gap of 2+ days = reset to 1.
- A streak whose last check-in was 2+ days ago displays as expired (0)
  even before the next check-in formally resets it.
- Points per check-in: `10 + min(streak - 1, 10)`. Points per kudos: `5`.
