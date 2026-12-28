# Run the tests.
test:
    python3 -m unittest discover -s tests

# Install copies, not links: the Codex rule runs parley outside the
# sandbox, so a sandboxed agent must not be able to change what runs.
# Files are rendered to a temp directory first, so an old skill link
# into this checkout cannot make sed read and truncate its own source.
install: test
    #!/bin/sh
    set -eu
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    sed 's|@PARLEY@|parley|g' skills/parley/SKILL.md > "$tmp/claude.md"
    sed "s|@PARLEY@|$HOME/.local/bin/parley|g" skills/parley/SKILL.md > "$tmp/codex.md"
    sed "s|@PARLEY@|$HOME/.local/bin/parley|g" contrib/parley.rules > "$tmp/parley.rules"
    mkdir -p "$HOME/.local/bin" "$HOME/.codex/rules"
    for dir in "$HOME/.claude/skills/parley" "$HOME/.codex/skills/parley" "$HOME/.gemini/config/skills/parley"; do
        if [ -L "$dir" ]; then rm "$dir"; fi
        mkdir -p "$dir"
    done
    mkdir -p "$HOME/.local/share/parley"
    install -m 644 contrib/parley.lua contrib/parley-watch.lua contrib/parley-notify.lua "$HOME/.local/share/parley/"
    install -m 755 parley "$HOME/.local/bin/parley"
    install -m 644 "$tmp/claude.md" "$HOME/.claude/skills/parley/SKILL.md"
    install -m 644 "$tmp/codex.md" "$HOME/.codex/skills/parley/SKILL.md"
    install -m 644 "$tmp/claude.md" "$HOME/.gemini/config/skills/parley/SKILL.md"
    install -m 644 "$tmp/parley.rules" "$HOME/.codex/rules/parley.rules"
