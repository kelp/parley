# parley

Send messages between local Claude Code and Codex sessions by name.
One Python file, no dependencies, no hooks, no network listener.

```
parley list                      Claude sessions and recent Codex threads
parley send TARGET MESSAGE...    send a message ("-" reads stdin)
parley whoami                    this session's reply address
```

TARGET is `claude:NAME`, `claude:SESSION-ID`, `codex:THREAD-ID` or
`codex:NAME`. Each message carries the sender's address and the exact
`parley send` command to reply with.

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
```

Both agents need permission to run `parley send`:

- **Codex:** `codex sandbox` blocks both the Claude socket and
  `codex queue`, so `parley send` needs to run outside the sandbox. With
  `approvals_reviewer = "auto_review"` a send went through with no
  prompt. Without it, expect an approval prompt for each send.
  `contrib/parley.rules` allows `parley send` and `parley list`;
  `codex execpolicy check --rules contrib/parley.rules parley send x y`
  confirms the pattern matches. Not yet tested: whether Codex loads it
  from `~/.codex/rules/` and lifts the sandbox for it.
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
