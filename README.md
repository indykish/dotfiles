# Indy's dotfiles

[![gitleaks](https://github.com/indykish/dotfiles/actions/workflows/gitleaks.yml/badge.svg?branch=master)](https://github.com/indykish/dotfiles/actions/workflows/gitleaks.yml)
[![orly](https://img.shields.io/npm/v/@agentsfleet/orly?label=orly)](https://www.npmjs.com/package/@agentsfleet/orly)

<a id="set-up-with-an-agent"></a>

Give your agent this README and the prompt for its environment.

<a id="cloud-vm"></a>

## Cloud session · Antigravity (Agy), Codex, or Claude

> Set up this cloud session using the steps below. Use my existing desktop app. Record the absolute `fleet-start` path in the workspace instructions for new chats and project commands. Run the file check and report the result without printing secrets.

1. Set `OP_SERVICE_ACCOUNT_TOKEN` in the host’s secret settings. Grant the service account read access to `ZMB_LOCAL_ENV` and `ZMB_CD_DEV`.
2. With Git, Bash, and [mise](https://mise.jdx.dev/getting-started.html) installed, open your dotfiles checkout or clone it with `git clone https://github.com/indykish/dotfiles.git ~/dotfiles`. From the checkout, run `./bin/fleet-tools && ./bin/fleet-tools --check`.
3. From the **project checkout**, run `~/dotfiles/bin/fleet-start` at the start of each chat to check tools and sync the branch. Prefix project commands with that path. Adjust it if your dotfiles live elsewhere.

```sh
~/dotfiles/bin/fleet-start sh -ec '
  test -r "$AGENTSFLEET_UI_ENV_FILE"
  test -r "$AGENTSFLEET_RUNNER_ENV_FILE"
  test -r "$AGENTSFLEET_RUSTD_ENV_FILE"
'
```

With a command, `fleet-start` calls `fleet-env --only agentsfleet --run`. The three service files last until the command exits. For an interactive shell, run `~/dotfiles/bin/fleet-start bash`.

<a id="local-mac"></a>

## Local Mac · Claude Code, Codex, or OpenCode

> Set up this Mac using the steps below. Back up my shell files, preserve the bootstrap token, and enable xterm-kitty for Rex. After doctor passes, remove the old provision-env-1password launcher and only the env files it owned and fleet-env replaced. Verify both scopes in a fresh zsh without printing values.

Open a terminal on your Mac. Save any local edits and link the shell files once. Change the first line if your checkout lives elsewhere.

```zsh
cd ~/dotfiles &&
git switch master &&
git pull --ff-only &&
mkdir -p ~/.config/zsh &&
ln -si "$PWD/.config/zsh/interactive.zsh" ~/.config/zsh/ &&
ln -si "$PWD/.zshenv" "$PWD/.zshrc" "${ZDOTDIR:-$HOME}/"
```

For Rex, install the Kitty terminfo entry if needed.

```zsh
infocmp xterm-kitty >/dev/null 2>&1 || curl -fsSL https://raw.githubusercontent.com/kovidgoyal/kitty/master/terminfo/kitty.terminfo | tic -x -o ~/.terminfo /dev/stdin
```

`fleet-env` uses the exported token or the one in your existing `~/.config/agentsfleet/.env`. If this is your first setup, enter the token at a hidden zsh prompt.

```zsh
read -rs 'OP_SERVICE_ACCOUNT_TOKEN?1Password service account token: ' && export OP_SERVICE_ACCOUNT_TOKEN
```

With `python3` and `op` on your path, generate both scopes, confirm the write prompt, and restart zsh. On later refreshes, start here after `git pull --ff-only`.

```zsh
./bin/fleet-env --only all
./bin/fleet-env --only all --doctor
exec zsh -l
```

`all` also requires read access to `E2E_WORK`. For AgentsFleet alone, use `--only agentsfleet` on both lines.

| File under `~/.config/` | Loaded by |
| --- | --- |
| `agentsfleet/.env` | [.zshenv](.zshenv) in interactive and non-interactive zsh |
| `e2e/.env` | [.zshenv](.zshenv) in interactive and non-interactive zsh |
| `agentsfleet/ui.env.local` | AgentsFleet UI |
| `agentsfleet/runner.env.local` | AgentsFleet runner |
| `agentsfleet/agentsfleetd.env.local` | AgentsFleet daemon |

[.zshrc](.zshrc) loads [interactive settings](.config/zsh/interactive.zsh), including `~/.railway/env` when present. In a fresh Rex tab, `print -r -- "$TERM"` should show `xterm-kitty`. Inside tmux, expect `tmux-256color`.

## Change a version or vault reference

For example, to update Rust from `1.100.0` to `1.100.1`, edit the existing line under `[tools]` in the [mise config](.config/mise/config.toml).

```toml
rust = "1.100.1"
```

From the dotfiles checkout, run `./bin/fleet-tools && ./bin/fleet-tools --check`. Pins for orly, gstack, and EGM live under `[vars]` in the same file.

The runner token defaults to `op://ZMB_CD_DEV/agentsfleet-dev-runner-ant/runner-token`. To use a different field, export its full `op://` reference as `AGENTSFLEET_RUNNER_TOKEN_REF` before running `fleet-env`. [Vault mappings](lib/fleet/environment.py)

[MIT license](LICENSE)
