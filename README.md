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

## cleanup-processes skill

Moved to the `process-cleanup` plugin in
[adamward459/cc-plugin](https://github.com/adamward459/cc-plugin) (`skills/cleanup-processes`).
