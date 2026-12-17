# claude-setup

Sets up Claude Code cloud sessions: the skills Claude uses and the command-line tools those skills need.

- `skills.txt`: the skills to install, one repository per line: `<repo> <skill> <skill> ...`
- `setup.sh`: installs the skills, the tools, and a standing rule for Claude (`~/.claude/CLAUDE.md`)

The cloud environment's setup script runs `setup.sh` at the start of every new session.
Every step is non-fatal: if one install fails, the rest still run and the session still starts.

To add a skill, add it to `skills.txt`. To add a tool, add its install step to `setup.sh`,
after testing the step in a session.
