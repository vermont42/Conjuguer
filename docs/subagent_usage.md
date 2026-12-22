# Checking usage before a wave of subagents

A wave of subagents can use up the five-hour window and be cut off partway, or tip over into paid API
pricing. This check lets the orchestrating session stop between waves instead. Josh asked for it on
2026-12-22, for waves only: he watches usage himself during single-agent tasks.

The measurements below were made in Konjugieren in July 2026 and folded in from its `docs/usage.md`.

## The command

```bash
claude -p "/usage" 2>/dev/null | grep -m1 'Current session'
# Current session: 1% used · 30m of 5h · resets Dec 22 at 11:50am (America/Los_Angeles)
```

The weekly lines, which the `grep` drops, are a separate and slower pool.

## The rules

- **Read it once before each wave**, never in a loop.
- **Past 75%, do not launch.**
- **Check that the wave fits.** The reading shows what is used, not what the next wave will cost. Note
  how much each wave adds. If the next one would pass 75%, make it smaller or wait for the reset.
- **Leave headroom.** The figures are approximate and cover only local sessions on this Mac, so they
  miss other devices and claude.ai.
- **Keep the `grep`.** The full panel is about 1,110 characters, and anything added to a long session's
  context is paid for again on every later turn.

## What a reading costs

The command itself uses no tokens. Measured on 2026-07-26 with CLI 2.1.220 and `--output-format json`, it
reported `num_turns: 0`, zero for every token count, and `total_cost_usd: 0`, in about one second. The CLI
answers the slash command itself and never sends a request. The directory it runs from makes no
difference.

The cost is one turn of the calling session, which re-reads its whole context to run the command and
read the answer. From a large orchestrator that was about one point of the five-hour window, the same as
one shard of 25 verbs in that run. It held at one point across waves of 4, 6, 8, and 9 shards, so wide
waves spread it better than narrow ones. It grows as the session's context grows.

## What a headless child with a real prompt costs

The zero applies only to a bare slash command. A `claude -p` child that is given a prompt pays full
startup, which adds up when a pipeline starts dozens of them. Measured the same day on
`claude-opus-5[1m]`, with a prompt asking for the one word OK and no tools:

| Started from | Cache write | Total input | Cost |
|---|---|---|---|
| Konjugieren (40.9 KB `CLAUDE.md`, an MCP server, project skills) | 24,254 | 39,544 | $0.2503 |
| An empty folder (only the 1.6 KB global `CLAUDE.md`) | 6,471 | 21,746 | $0.0730 |
| An empty folder, with `--safe-mode` | 2,705 | 20,152 | $0.0365 |

- **The project added about 17,800 tokens.** Some 10,000 were its `CLAUDE.md`. The rest was the MCP
  server's tool schemas, the skill list, and the agent definitions.
- **`--safe-mode` is the way to start a child that needs none of that.** It drops `CLAUDE.md`, skills,
  plugins, hooks, and MCP, and keeps the subscription login.
- **Do not use `--bare`.** It looks similar but forces `ANTHROPIC_API_KEY` authentication, which bills at
  API rates.
