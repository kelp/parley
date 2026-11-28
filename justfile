# Run the tests.
test:
    python3 -m unittest discover -s tests

# Install copies, not links: the Codex rule runs parley outside the
# sandbox, so a sandboxed agent must not be able to change what runs.
# Each line stops the install if it fails.
install: test
    mkdir -p ~/.local/bin ~/.codex/rules ~/.claude/skills/parley ~/.codex/skills/parley
    install -m 755 parley ~/.local/bin/parley
    sed 's|@PARLEY@|parley|g' skills/parley/SKILL.md > ~/.claude/skills/parley/SKILL.md
    sed "s|@PARLEY@|$HOME/.local/bin/parley|g" skills/parley/SKILL.md > ~/.codex/skills/parley/SKILL.md
    sed "s|@PARLEY@|$HOME/.local/bin/parley|g" contrib/parley.rules > ~/.codex/rules/parley.rules
