# Run the tests.
test:
    python3 -m unittest discover -s tests

# Install copies, not links: the Codex rule runs parley outside the
# sandbox, so a sandboxed agent must not be able to change what runs.
install: test
    install -m 755 parley ~/.local/bin/parley
    for dir in ~/.claude/skills ~/.codex/skills; do rm -rf "$dir/parley"; mkdir -p "$dir/parley"; install -m 644 skills/parley/SKILL.md "$dir/parley/SKILL.md"; done
    mkdir -p ~/.codex/rules
    install -m 644 contrib/parley.rules ~/.codex/rules/parley.rules
