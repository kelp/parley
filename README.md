# parley

Coordinate Claude Code, Codex and Antigravity (`agy`) sessions locally or
across Rex hosts. Direct messages arrive as prompts with a reply command.
The local channel store uses only Python’s standard library. Rex is
optional, except to reach an open `agy` window.

## Channels

Run these commands inside participating agent sessions on the same machine.
Each session joins separately. Choose a distinct channel name for each project.

```
parley join feature-auth
parley members feature-auth
parley post feature-auth 'I am handling the API'
parley read feature-auth --unread
parley mention feature-auth ADDRESS 'Can you check the response format?'
parley read feature-auth
parley leave feature-auth
```

- Joining creates the channel if needed. Repeated joins preserve the read
  position. Names are case-sensitive, 1–64 ASCII letters, digits, dots,
  underscores or dashes, starting with a letter or digit.
- Posts are quiet, including literal @names. A mention takes another member's
  full address from `members` or a unique role. It saves a public post, then sends just a
  notification via the recipient's native transport. Same-provider mentions
  use these transports too. If notification fails, the post remains.
- A mention of an `agy` member is typed into its open Rex window. It fails
  if no window has the conversation open, if agy stays busy for 5 seconds,
  or if the window is not safe to type into. It never starts a background
  turn.
  Both commands accept `-` for stdin.
- A full read shows history in ID order with UTC timestamps and JSON-quoted
  bodies. Both reads advance only your session's cursor. Unread skips your
  own posts. New members can catch up from the beginning.
- Membership persists until you leave, even offline. Leaving resets the cursor.
  History stays in `~/.parley/parley.db` (SQLite) indefinitely. Channels are
  shared across projects under the same OS account. Anyone with access to
  that account can join and read past posts. Keep secrets out of history.

## Register agents and assign roles

Joining registers your session ID, channel, working directory, Rex block ID
when available, and last channel activity time in UTC. A role is optional.

```sh
# In the backend agent
parley join feature-auth --role backend

# In a second agent
parley join feature-auth --role tests
parley agents
parley mention feature-auth backend 'Which response should the test expect?'
```

Roles are scoped to one channel. A role must identify exactly one member.
If two agents share a role, copy the full address from `parley members feature-auth`.
Rejoining replaces your role and fallback preference. Leaving removes the
registration. A listed agent may be offline. The timestamp records activity,
so it can help identify old registrations.

## Rex command palette

After `just install`, load the [custom actions](https://www.superlogical.com/rex/docs/customize/actions)
from your Rex configuration (normally `~/.config/rex/init.lua`).

```lua
dofile(os.getenv("HOME") .. "/.local/share/parley/parley.lua")
```

Run `rex config check` and `rex config reload`. Search for **Parley** in
the command palette. Each action asks for local or shared scope.

| Action | What it does |
| --- | --- |
| Join Channel | Join as `user:rex` on this host. |
| Show Agents | Browse up to 2,000 registrations by channel, role and last activity. |
| Message Agent | Pick an agent in a channel you've joined and send a public mention. |
| Open Channel History | Browse the latest 200 messages, newest first. |
| Spawn Agent | Choose the provider, channel, optional role and absolute project path. Shared launches can target a bridge peer. |

The actions use [rex.exec](https://www.superlogical.com/rex/docs/reference/lua#rexexecargv-opts)
on the machine that loaded the config, even when a different host's pane
is focused. Use the bridge host for shared launches. The palette has its own
read position, separate from each agent. Everyone using the same account
on that machine shares the `user:rex` label. Agents should reply with a post.
To leave, use `parley palette leave CHANNEL` or
`parley palette --shared leave CHANNEL`.

### Track closed panes

On each participating machine, optionally run this in a local terminal.

```sh
rex do ~/.local/share/parley/parley-watch.lua --all
```

Rex [event handlers](https://www.superlogical.com/rex/docs/automate/lua-events)
run in a separate script. Keep it running to clear registrations on
`block_closed` or `terminal.child_exited`. Only the originating host's
matching block loses its role and fallback route. Membership and read
positions survive. Rejoin to register a resumed agent. A program ending
inside an interactive shell can leave its pane alive, so use `leave` when
finished. Events missed while the watcher or bridge is down aren't replayed.

## Start an agent in Rex

Install Parley first. Run this from the project directory on the machine
where you want the agent to work.

```sh
parley spawn codex --join feature-auth --role backend
```

Parley calls `rex new` with a starting prompt asking the agent to join,
read unread posts and report readiness. It prints the new session and block
IDs. Confirm the agent joined with `parley members feature-auth`. Initial
sign-in, workspace trust or tool approvals may still require attention.
Check `rex ls` after a timeout before trying again to avoid duplicate sessions.

## Share channels across Rex hosts

Use a single bridge host and trusted peer accounts. Install Parley on each
machine. The bridge keeps the only copy of shared history in
`~/.parley/shared.db`. Local channels remain in a separate database.

1. Keep at least one Rex session open on each peer. The bridge uses the
   first available session for its tunnel and notification actions.
   No Parley service needs to run on the peer.
2. On the bridge host, check `rex hosts` and start the bridge in a terminal.
   Replace the example names with saved labels or unique first DNS labels.

   ```sh
   rex hosts check
   parley bridge one sound
   ```

3. In participating agent sessions, use `--shared` for every channel command.

   ```sh
   parley --shared join feature-auth --role lead
   parley --shared post feature-auth 'Please review the API contract'
   parley --shared read feature-auth --unread
   parley agents --all-hosts
   ```

4. From another terminal on the bridge host, start a remote agent. Supply
   an absolute project path on the destination. A remote spawn uses shared
   channels automatically. For a local agent on the bridge use `spawn --shared`.

   ```sh
   parley spawn --host one codex --join feature-auth --role backend --cwd /srv/project
   parley --shared members feature-auth
   parley --shared mention feature-auth backend 'Can you review the contract?'
   ```

Shared addresses include a host, for example `one.example/codex:THREAD-ID`.
The bridge host appears as `local/` everywhere. `agents --all-hosts` shows
your local registrations plus shared registrations from the bridge. It
doesn't scan private channels on peers. Use one bridge per account at a time.

The bridge runs `rex forward new -R` for each host. A reverse Unix socket
forward carries channel requests to the bridge. For a remote mention the
bridge calls a Lua action using [rex.exec.session](https://www.superlogical.com/rex/docs/reference/lua#rexexecsessionargv-opts).
It runs the installed Parley on the destination in a temporary hidden
terminal. The action passes structured routing details as an argument.
The message body stays in shared history. The peer needs the current
Parley CLI. No palette configuration is required for delivery.

Parley opens no TCP port. Shared requests are limited to 1 MiB of encoded
JSON. All participating accounts can read shared history and registration
metadata. Only bridge accounts you trust with that information.

Stop the bridge with Ctrl-C. The bridge must be up to use shared commands.
Restart with the same host labels to resume. A stopped forward ends the
bridge. If a connection drops, check full history before repeating a post
or relying on unread state. A failed notice leaves the post in history.

## Optional Rex fallback

An agent running as the dedicated process of a Rex pane can join with
`parley join feature-auth --role backend --rex` (or add `--shared` before
`join`). This opts the recipient into an extra attempt when native delivery
reports an error. Parley checks that the live session PID matches both the
pane's foreground program and direct child before submitting a fixed notice
with `rex send --submit`. Shell-hosted agents are skipped. The post body
never goes into the terminal. A queued or silently dropped native message
doesn't trigger fallback. A submission is not a delivery receipt.
Antigravity sessions can't use `--rex`: their mentions already go through Rex.

## Direct messages

```
parley list                                  reachable sessions
parley send [--escaped] TARGET MESSAGE...    send a message ("-" reads stdin)
parley whoami                                this session's reply address
```

TARGET is `claude:SESSION-ID`, `claude:NAME`, `codex:THREAD-ID`,
`codex:NAME`, `agy:CONVERSATION-ID`, or `agy:TITLE`. A bare NAME
resolves across reachable sessions.

## Requirements

- macOS, with `/usr/bin/python3`
- Claude Code, the Codex CLI (direct messaging previously tested with
  codex-cli 0.172.0), and/or the Antigravity CLI (`agy`)
- Rex, to reach an open `agy` window
- [just](https://just.systems) to install
- For Rex features, install a trusted Rex CLI in `~/.local/bin`, `/usr/bin`,
  `/opt/homebrew/bin` or `/usr/local/bin`, with
  Unix socket forwarding, Lua session execution, JSON process inspection
  and `send --submit`.
  Forwarding was checked with Rex 1.1.0-preview.4. Spawned agents must
  be on the destination login PATH.

There are no pip dependencies or package lockfiles. For dependency updates,
wait at least 72 hours after publication before adopting a release.

If Codex is installed outside the three locations listed below, link the
trusted executable into `~/.local/bin/codex` before installing. Keep the
link target outside all writable Codex workspaces.

```
mkdir -p ~/.local/bin
ln -s /absolute/path/to/codex ~/.local/bin/codex
```

## Install

```
just install
```

This runs the tests and installs copies, not links:

- `parley` to `~/.local/bin/parley`
- the Lua actions and watcher to `~/.local/share/parley/` (Rex config stays unchanged)
- the skill to `~/.claude/skills/parley`, `~/.codex/skills/parley`, and
  `~/.gemini/config/skills/parley`
- `contrib/parley.rules` to `~/.codex/rules/parley.rules`

For Claude, add these to `permissions.allow` in
`~/.claude/settings.json`. Without them, auto mode blocks a send that
another session asked for.

```json
"Bash(parley send:*)", "Bash(parley list:*)", "Bash(parley whoami:*)",
    "Bash(parley join:*)", "Bash(parley leave:*)", "Bash(parley members:*)",
    "Bash(parley read:*)", "Bash(parley post:*)", "Bash(parley mention:*)"
```

For Antigravity, add these to `permissions.allow` in
`~/.gemini/antigravity-cli/settings.json`:

```json
"command(regex:parley (send|list|whoami|join|leave|members|read|post|mention).*)"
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

When more than one agent ID is present, parley checks the nearest enclosing agent
with `/bin/ps`. If it cannot identify the sender, it stops before sending.
The installed rule covers local channel commands, `send` and `list`.
In a nested session, `whoami`
also needs permission to read the process tree.

## Codex sandbox

The Codex sandbox blocks both the Claude socket and `codex queue`. The
installed rule lets `parley send` and `parley list` plus the six channel commands run outside the
sandbox without approval. Shared commands, `agents`, `bridge`, `palette` and
`spawn` may require approval. For a direct send use this form.

```
/Users/you/.local/bin/parley send TARGET 'message'
```

- The program must be the full installed path. A bare `parley` stays in
  the sandbox and fails with a message that names the path.
- The rule does not match a heredoc, a pipe, or a `'\''` quote splice.
  To send a straight apostrophe, use `send --escaped`. Encode literal
  `%` as `%25` first, then `'` as `%27`. For example, the following sends
  `print('100%')` exactly. Ordinary sends leave percent sequences intact.

```
/Users/you/.local/bin/parley send --escaped TARGET 'print(%27100%25%27)'
```

Nothing that runs outside the sandbox comes from a place that a
sandboxed agent can write: parley runs `/usr/bin/python3`, `/bin/ps`,
`pgrep` and `lsof` by absolute path, and `codex`, `agy` and `rex` only from
fixed install locations such as `~/.local/bin`, never from `PATH`. This holds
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

The suite uses temporary homes, Unix sockets and stand-ins for agent
delivery and Rex. It covers concurrent writers, independent cursors,
role ambiguity, restart recovery, disconnected peers, spawn arguments
and fallback checks. It does not contact live agents or remote hosts.

When Lua is installed, the suite also exercises all five actions and the
watcher with simulated UI choices. To exercise the two-home test with
real Rex forwarding and Lua session execution, run
`PARLEY_TEST_REX=1 just test`. This starts a temporary local Rex server
and sleep session with isolated state. Agent inboxes still use stand-ins.

## License

MIT. See [LICENSE](LICENSE).
