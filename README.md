# parley

Send messages between Claude Code, Codex, and Antigravity (`agy`)
sessions on the same machine. A message arrives in the other session as
a new prompt, with the command to reply.

parley is one Python file with no dependencies, no hooks, and no network
listener. It carries messages across Claude, Codex, and Antigravity, as
well as Antigravity-to-Antigravity. Claude-to-Claude messages use Claude
Code's own SendMessage tool; Codex-to-Codex messages are not supported.

```
parley list                      reachable sessions
parley send TARGET MESSAGE...    send a message ("-" reads stdin)
parley whoami                    this session's reply address
```

TARGET is `claude:SESSION-ID`, `claude:NAME`, `codex:THREAD-ID`,
`codex:NAME`, `agy:CONVERSATION-ID`, or `agy:TITLE`. A bare NAME
resolves across reachable sessions.

## Requirements

- macOS, with `/usr/bin/python3`
- Claude Code, the Codex CLI (tested with codex-cli 0.172.0), and/or the
  Antigravity CLI (`agy`)
- Rex, to reach an open `agy` window
- [just](https://just.systems) to install

## Install

```
just install
```

This runs the tests and installs copies, not links:

- `parley` to `~/.local/bin/parley`
- the skill to `~/.claude/skills/parley`, `~/.codex/skills/parley`, and
  `~/.gemini/config/skills/parley`
- `contrib/parley.rules` to `~/.codex/rules/parley.rules`

For Claude, add these to `permissions.allow` in
`~/.claude/settings.json`. Without them, auto mode blocks a send that
another session asked for.

```json
"Bash(parley send:*)", "Bash(parley list:*)", "Bash(parley whoami:*)"
```

For Antigravity, add these to `permissions.allow` in
`~/.gemini/antigravity-cli/settings.json`:

```json
"command(regex:parley (send|list|whoami).*)"
```

Restart running sessions to load the skill and the rule.

## How it works

- **Finding Claude sessions:** `~/.claude/sessions/<pid>.json` files
  whose process is running.
- **Finding Codex sessions:** `lsof` on each running `codex` process
  gives its working directory and its open thread file. A Codex has no
  thread until its first prompt, and until then it cannot receive
  messages.
- **Finding Antigravity sessions:** `agy conversations list` gives
  active conversations, their IDs, and their titles.
- **To Codex:** `codex queue --thread ... --message ...`. A running TUI
  gets the message at once, or after its current turn.
- **To Claude:** the session's cross-session inbox socket, the channel
  that SendMessage uses. This protocol is internal to Claude Code, so an
  update can break it. The socket sends no acknowledgement, so parley
  reports "sent", not "delivered".
- **To Antigravity, in an open window:** agy has no command that
  queues a prompt, so parley pastes the message into the window's Rex
  pane and presses Enter. agy holds a lock file for the conversation
  on its screen. parley finds the process that holds it and the pane
  that process runs in, and checks that agy is the pane's foreground
  program. It waits up to 60 seconds for a busy agy. It refuses to
  type at a permission prompt, over unsent text, or into an open menu.
  A window outside Rex, or one that uses the shared server (`agy
  --server`), is not reachable. An agy update that changes the prompt
  box makes parley refuse.
- **To Antigravity, with no open window:** `agy --conversation ... --print
  ...`. Runs a background turn on the saved conversation and prints its
  response.

Each message carries the sender's address as an ID, never a name,
because a name can change hands. A message sent from a plain shell has
no reply address.

## Codex sandbox

The Codex sandbox blocks both the Claude socket and `codex queue`. The
installed rule lets `parley send` and `parley list` run outside the
sandbox with no approval. The rule matches only this form:

```
/Users/you/.local/bin/parley send TARGET 'message'
```

- The program must be the full installed path. A bare `parley` stays in
  the sandbox and fails with a message that names the path.
- The rule does not match a heredoc, a pipe, or a `'\''` quote splice.
  The skill tells Codex to write each `'` in a message as `’`.

Nothing that runs outside the sandbox comes from a place that a
sandboxed agent can write: parley runs `/usr/bin/python3`, `pgrep` and
`lsof` by absolute path, and `codex`, `agy`, and `rex` only from fixed
install locations such as `~/.local/bin`, never from `PATH`. This holds
only when the Codex workspace does not contain `~/.local/bin`, so do not
start Codex in `~`.

## Security

A message arrives as a user-role prompt. Any session that can run
`parley send` can give instructions to a session on the other side, so
a session that reads untrusted content can pass instructions on. The
sender address is a routing hint, not proof of identity: any local
process can write to these inboxes.

## Test

```
just test
```

## License

MIT. See [LICENSE](LICENSE).
