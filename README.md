# parley

Send messages between local Claude Code and Codex sessions. One Python
file, no dependencies, no hooks, no network listener.

parley carries only Claude-to-Codex and Codex-to-Claude messages.
Claude-to-Claude messages use Claude Code's own SendMessage tool, and
Codex-to-Codex messages are not supported. `parley send` refuses a
target on the sender's own side.

```
parley list                      running sessions on the other side
parley send TARGET MESSAGE...    send a message ("-" reads stdin)
parley whoami                    this session's reply address
```

TARGET is `claude:SESSION-ID`, `claude:NAME`, `codex:THREAD-ID` or
`codex:NAME`. A bare NAME means a session on the other side. Each
message carries the sender's address and the `parley send` command to
reply with. The address is always an ID, never a name, because a name
can change hands. A message sent from a plain shell has no reply
address.

## How discovery works

- **Claude:** `~/.claude/sessions/<pid>.json` files whose process is
  running. An exact session ID wins over a session name.
- **Codex:** `lsof` on each running `codex` process gives its working
  directory and the thread file it has open. Reviewer and other subagent
  threads are hidden. A Codex has no thread until its first prompt, so
  until then it shows as "(no thread yet)" and cannot receive messages.
- `codex:NAME` resolves to one thread ID, from running threads first. A
  name that matches more than one thread is refused.

## How delivery works

- **To Codex:** `codex queue --thread ... --message ...`, the official
  command. A running TUI gets the message at once, or after its current
  turn. Tested with codex-cli 0.172.0.
- **To Claude:** the session's cross-session inbox socket, named in
  `~/.claude/sessions/<pid>.json` with its token in `<pid>.*.key`. This
  is the channel the SendMessage tool uses. The protocol is internal
  (`peerProtocol` 1), so a Claude Code update can break it. parley
  refuses any other protocol version. The socket sends no
  acknowledgement, so parley reports "sent", not "delivered". parley
  escapes the `<cross-session-message>` tags in a body, so a body cannot
  close the message wrapper or open a fake one. Other text arrives as
  written.

## Install

```
just install
```

This runs the tests, then installs copies, not links:

- `parley` to `~/.local/bin/parley`
- the skill to `~/.claude/skills/parley` and `~/.codex/skills/parley`
- `contrib/parley.rules` to `~/.codex/rules/parley.rules`

The Codex rule runs `parley send` and `parley list` outside the
sandbox with no approval, because the sandbox blocks both the Claude
socket and `codex queue`. Codex matches a rule on the exact program
path, so the installed rule names `~/.local/bin/parley` by its full
path, and the Codex copy of the skill tells Codex to run it that way. A
bare `parley` stays in the sandbox and fails with a message that names
the right path. The rule does not match a heredoc, a pipe, or a
`'\''` splice, so a message from Codex goes in single quotes with each
`'` written as `’`.

Nothing that runs outside the sandbox comes from a place a sandboxed
agent can write:

- the installed files are copies, not links into this checkout
- the interpreter is `/usr/bin/python3`, not `python3` from `PATH`
- `pgrep` and `lsof` run by absolute path
- `codex` comes only from `~/.local/bin/codex`,
  `/opt/homebrew/bin/codex` or `/usr/local/bin/codex`, never from
  `PATH`. A `PATH` entry can be one that a sandboxed agent writes, such
  as direnv's `PATH_add node_modules/.bin`.

This holds only when the Codex workspace does not contain
`~/.local/bin`. A Codex started in `~` can change the installed copy.
Run `just install` again after you review a change.

For Claude, add `Bash(parley send:*)`, `Bash(parley list:*)` and
`Bash(parley whoami:*)` to `permissions.allow`. Without them, auto mode
blocks a send that another session asked for, as unsanctioned
communication.

## Test

```
just test
```

## Security

A message arrives as a user-role prompt. Any session that can run
`parley send` can give instructions to a session on the other side, so a
session that reads untrusted content can pass instructions on. The
sender address is a routing hint, not proof of identity: any local
process can write to these inboxes.
