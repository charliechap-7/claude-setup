# claude-setup

Sets up Claude Code cloud sessions: the skills Claude uses and the command-line tools those skills need.

- `skills.txt`: the skills to install, one repository per line, pinned to a commit:
  `<owner/repo>#<commit> <skill> <skill> ...`
- `setup.sh`: installs the skills, the tools (each pinned to a version, and each download checked
  against a SHA-256), and a standing rule for Claude (`~/.claude/CLAUDE.md`)

## How sessions get it

The cloud environment's setup script downloads `setup.sh` and `skills.txt` from **one exact commit**
of this repository and runs them at the start of every new session. Every step is non-fatal: if one
install fails, the rest still run and the session still starts.

Because of that, nothing reaches your sessions by itself:

1. A change is pushed here (Claude does this only when you ask).
2. The environment is pointed at the new commit, which you approve on the environment change card.

## Updating

- **Add a skill:** add it to `skills.txt`, on its repository's line or a new line with the commit to pin.
- **Update a skill repository:** review what changed upstream since the pinned commit, then change the commit.
- **Add or update a tool:** add or change its step in `setup.sh` with a pinned version and, for a
  download, its SHA-256. Test the step in a session first.

`setup.sh` runs with full control of each new session's container, so review changes to it like code.
