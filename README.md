# my-scripts

Reusable shell utilities, copied into other workspaces as needed.

## zsh/nvmrc-autoload.zsh

Auto-switches the active Node version via `nvm` when you `cd` into a
directory containing a `.nvmrc` (and reverts to the `nvm` default when you
leave one). Add to `.zshrc`:

```zsh
source /path/to/my-scripts/zsh/nvmrc-autoload.zsh
```

Requires `nvm` to already be loaded (this hooks into `nvm_find_nvmrc`).

### Tests

```bash
zsh tests/test_nvmrc_autoload.zsh
```

No real `nvm`/Node installation needed — `nvm` and `nvm_find_nvmrc` are
mocked per test case.

## claude-skills/cleanup-processes

A Claude Code skill that finds and kills leftover processes on macOS:

- orphaned Claude Code processes and their shells, MCP servers, headless browsers, dev servers,
  test runners and simulator log streams (processes whose parent exited)
- interactive Claude sessions that have been idle for more than an hour. Each closed session is
  logged with the `claude --resume <id>` command that reopens it.

Install it by linking it into your skills folder:

```bash
ln -s /path/to/my-scripts/claude-skills/cleanup-processes ~/.claude/skills/cleanup-processes
```

Then run `/cleanup-processes` in Claude Code, or call the script yourself:

```bash
~/.claude/skills/cleanup-processes/scripts/cleanup-leftovers          # dry run
~/.claude/skills/cleanup-processes/scripts/cleanup-leftovers --kill   # kill
```

Limits and the keep and kill lists are in `SKILL.md` and at the top of the script.

### Tests

```bash
bash tests/test_cleanup_leftovers.sh
```

Uses fake `claude` processes and a throwaway `HOME`. It never reads your real Claude sessions,
and it never kills real processes.
