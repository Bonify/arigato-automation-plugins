# These skills are in two places

**A change here must be copied to the plugin repository by hand.** Nothing does it for you.

- **Here** (`bonify-apps`) is where a skill is written and changed. The server reads these files: its `get_how_to` tool gives a skill's text to AI apps that have no plugin.
- **`Bonify/arigato-automation-plugins`** is where merchants install the plugin from. It holds a copy of these skill folders, at `claude/arigato/skills/`.

If only this copy is changed, merchants who use the plugin keep the old skill.

## When you change, add or remove a skill

Do this when the change is launched, not before: the plugin repository's `main` is what merchants get.

1. Copy the skill folders, with both repositories checked out side by side:

   ```
   rsync -a --delete --exclude README.md \
     modules/custom/ta_app/tools/claude-plugin/arigato/skills/ \
     ../arigato-automation-plugins/claude/arigato/skills/
   ```

2. In the plugin repository, raise `version` in `claude/arigato/.claude-plugin/plugin.json`. A merchant gets the update only when the version changes.
3. If a skill was added or removed, update the list of skills in the plugin repository's `README.md`.
4. `claude plugin validate .`, then commit and push `main`.
5. While the `testing` branch exists: `git checkout testing && git merge main && ./build-testing.sh`, then commit and push. It holds a copy of the skills for each test environment.

Never copy the other way, and never copy `.mcp.json`: the one here holds a developer's address.

A copy made by a GitHub Actions workflow was looked at on 2026-12-09 and not built (Dan: not worth the added parts for now).

This file is not a skill and is not copied.
