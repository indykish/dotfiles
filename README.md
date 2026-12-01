# Indy's dotfiles

[![gitleaks](https://github.com/indykish/dotfiles/actions/workflows/gitleaks.yml/badge.svg?branch=master)](https://github.com/indykish/dotfiles/actions/workflows/gitleaks.yml)
[![orly](https://img.shields.io/npm/v/@agentsfleet/orly?label=orly)](https://www.npmjs.com/package/@agentsfleet/orly)

My shell configuration, development tools, and 1Password setup for AI work on macOS and Linux.

## Set up with an agent

Give your agent this README link and the prompt for the machine where it runs commands.

**Cloud VM · Agy Desktop, Codex, or Claude**

> Set up this VM using the Cloud VM steps below. Reuse my dotfiles checkout or clone indykish/dotfiles to ~/dotfiles. Install the tools, then use the host's OP_SERVICE_ACCOUNT_TOKEN for the agentsfleet scope. Use my existing desktop app. In its workspace instructions, record the absolute fleet-start path for chat startup and project commands. Run the smoke check below and report the result without printing secrets.

**Local Mac · Claude or OpenCode**

> Follow the Local Mac steps below in my existing checkout. Keep the bootstrap token available. Back up my active shell files before linking the three files from this repo. Set up xterm-kitty for Rex. Once doctor passes, remove the old provision-env-1password launcher and any env files you confirm it owned and fleet-env replaced. Verify both scopes in a fresh zsh without printing values.

## Cloud VM

1. Set `OP_SERVICE_ACCOUNT_TOKEN` in the VM's secret settings. Give the service account read access to `ZMB_LOCAL_ENV` and `ZMB_CD_DEV`.
2. Start with Git, Bash, and [mise](https://mise.jdx.dev/getting-started.html). Reuse the dotfiles checkout or clone it with `git clone https://github.com/indykish/dotfiles.git ~/dotfiles`. From that checkout, run `./bin/fleet-tools` and `./bin/fleet-tools --check`.
3. From the **project checkout**, run `~/dotfiles/bin/fleet-start` at the start of each chat to check tools and sync the branch. Prefix project commands with the same path. Substitute your actual dotfiles path if needed.

```sh
~/dotfiles/bin/fleet-start sh -ec 'test -r "$AGENTSFLEET_UI_ENV_FILE" && test -r "$AGENTSFLEET_RUNNER_ENV_FILE" && test -r "$AGENTSFLEET_RUSTD_ENV_FILE"'
```

With a command, `fleet-start` calls `fleet-env --only agentsfleet --run`. The command inherits the shared credentials and three private file paths. The files are removed when it exits. For an interactive session, run `~/dotfiles/bin/fleet-start bash`.

## Local Mac

Open a terminal on your Mac. If your dotfiles checkout is somewhere other than `~/dotfiles`, change the first line to its path. Link the shell files once. Save any local edits first. `ln -i` asks before replacing an existing file.

```zsh
cd ~/dotfiles &&
git switch master &&
git pull --ff-only &&
mkdir -p ~/.config/zsh &&
ln -si "$PWD/.config/zsh/interactive.zsh" ~/.config/zsh/ &&
ln -si "$PWD/.zshenv" "$PWD/.zshrc" "${ZDOTDIR:-$HOME}/"
```

For Rex, install the Kitty terminfo entry if it’s missing. Run this once on the Mac.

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

| Files under `~/.config/` | How they load |
| --- | --- |
| `agentsfleet/.env`, `e2e/.env` | [.zshenv](.zshenv) loads each available file in interactive and non-interactive zsh. |
| `agentsfleet/ui.env.local`, `agentsfleet/runner.env.local`, `agentsfleet/agentsfleetd.env.local` | The services read their respective files. |

Zsh reads `.zshenv` automatically. The single line in [.zshrc](.zshrc) loads [interactive settings](.config/zsh/interactive.zsh). In a fresh local Rex tab, run `print -r -- "$TERM"` to confirm `xterm-kitty`. Inside tmux, expect `tmux-256color`.

## Change a version or vault reference

`fleet-tools` installs Bun, Rust, cargo-shear, orly, gstack, EGM, the 1Password CLI, and the shared command-line tools. Edit `[tools]` for binary versions or `[vars]` for orly, gstack, and EGM, then rerun `./bin/fleet-tools`. [Version configuration](.config/mise/config.toml)

The workstation runner token comes from `op://ZMB_CD_DEV/agentsfleet-dev-runner-ant/runner-token`. To override a mapped secret, set its `NAME_REF` to the full 1Password field reference. [Vault mappings](lib/fleet/environment.py)

[MIT license](LICENSE)
