# parley

Send messages between local Claude Code and Codex sessions by name.
One Python file, no dependencies, no hooks, no network listener.

```
parley list                      running Claude and Codex sessions
parley send TARGET MESSAGE...    send a message ("-" reads stdin)
parley whoami                    this session's reply address
```

TARGET is `claude:NAME`, `claude:SESSION-ID`, `codex:THREAD-ID` or
`codex:NAME`. Each message carries the sender's address and the exact
`parley send` command to reply with.

## How discovery works

- **Claude:** `~/.claude/sessions/<pid>.json` files whose process is
  running.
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
  acknowledgement, so parley reports "sent", not "delivered".

## Install

```
ln -sfn ~/code/parley/parley ~/.local/bin/parley
ln -sfn ~/code/parley/skills/parley ~/.claude/skills/parley
ln -sfn ~/code/parley/skills/parley ~/.codex/skills/parley
```

The skill tells agents how to find a session, send, wait for the
answer, and reply.

Both agents need permission to run `parley send`:

- **Codex:** the sandbox blocks both the Claude socket and
  `codex queue`. Copy `contrib/parley.rules` to `~/.codex/rules/`. Codex
  then runs `parley send` and `parley list` outside the sandbox with no
  approval. Tested with `codex exec -c approval_policy='"never"'
  --sandbox workspace-write`.
- **Claude:** a session in auto mode ran `parley send` itself with no
  block. When another session asked it to send, auto mode blocked the
  send as unsanctioned communication. Replies are always requested by
  another session, so expect that block. Not yet tested: an allow rule
  `Bash(parley send:*)` in `permissions.allow` as the fix.

## Security

A message arrives as a user-role prompt. Any session that can run
`parley send` can give instructions to any other local session, so a
session that reads untrusted content can pass instructions on. Allow
`parley send` only for sessions you trust with that.
