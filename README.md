# Indy's dotfiles

[![gitleaks](https://github.com/indykish/dotfiles/actions/workflows/gitleaks.yml/badge.svg?branch=master)](https://github.com/indykish/dotfiles/actions/workflows/gitleaks.yml)
[![orly](https://img.shields.io/npm/v/@agentsfleet/orly?label=orly)](https://www.npmjs.com/package/@agentsfleet/orly)

My shell configuration, development tools, and 1Password setup for AI work on macOS and Linux.

## Set up with an agent

Give your agent this README link and the prompt for the machine where it runs commands.

**Cloud VM · Agy Desktop, Codex, or Claude**

> Set up this VM using the Cloud VM steps below. Reuse my dotfiles checkout or clone indykish/dotfiles to ~/dotfiles. Install the tools, then use the host's OP_SERVICE_ACCOUNT_TOKEN for the agentsfleet scope. Use my existing desktop app. In its workspace instructions, record the absolute fleet-start path for chat startup and project commands. Run the smoke check below and report the result without printing secrets.

**Local Mac · Claude or OpenCode**

> Migrate my existing dotfiles checkout using the Local Mac steps below. Preserve access to the bootstrap token while replacing the generated files. Update my active .zshenv and .zshrc to load the files as documented, preserving other settings. After doctor passes, remove the obsolete provision-env-1password launcher or symlink and its startup references. Remove ~/.config/.env or old .local files only when you confirm the old provisioner owned them and the new files cover their settings. Keep unrelated files. Verify loading in a fresh zsh without printing values, then tell me to restart my terminal.

## Cloud VM

1. Set `OP_SERVICE_ACCOUNT_TOKEN` in the VM's secret settings. Give the service account read access to `ZMB_LOCAL_ENV` and `ZMB_CD_DEV`.
2. Start with Git, Bash, and [mise](https://mise.jdx.dev/getting-started.html). Reuse the dotfiles checkout or clone it with `git clone https://github.com/indykish/dotfiles.git ~/dotfiles`. From that checkout, run `./bin/fleet-tools` and `./bin/fleet-tools --check`.
3. From the **project checkout**, run `~/dotfiles/bin/fleet-start` at the start of each chat to check tools and sync the branch. Prefix project commands with the same path. Substitute your actual dotfiles path if needed.

```sh
~/dotfiles/bin/fleet-start sh -ec 'test -r "$AGENTSFLEET_UI_ENV_FILE" && test -r "$AGENTSFLEET_RUNNER_ENV_FILE" && test -r "$AGENTSFLEET_RUSTD_ENV_FILE"'
```

With a command, `fleet-start` calls `fleet-env --only agentsfleet --run`. The command inherits the shared credentials and three private file paths. The files are removed when it exits. For an interactive session, run `~/dotfiles/bin/fleet-start bash`.

## Local Mac

The provisioner uses the exported service account token or the one in your existing `~/.config/agentsfleet/.env`. On first setup, use a hidden zsh prompt:

```zsh
read -rs 'OP_SERVICE_ACCOUNT_TOKEN?1Password service account token: ' && export OP_SERVICE_ACCOUNT_TOKEN
```

From the dotfiles checkout, with `python3` and `op` on your path, run:

```zsh
git pull --ff-only
./bin/fleet-env --only all
./bin/fleet-env --only all --doctor
exec zsh -l
```

Confirm the write prompt. `all` provisions both AgentsFleet and E2E and also needs read access to `E2E_WORK`. For AgentsFleet alone, use `--only agentsfleet` on both lines.

| Files under `~/.config/` | How they load |
| --- | --- |
| `agentsfleet/.env` | [.zshenv](.zshenv) loads shared exports and the service-file paths in each zsh process. |
| `agentsfleet/ui.env.local`, `agentsfleet/runner.env.local`, `agentsfleet/agentsfleetd.env.local` | The services read their respective files. |
| `e2e/.env` | [.zshrc](.zshrc) loads E2E settings in interactive shells. |

## Change a version or vault reference

`fleet-tools` installs Bun, Rust, cargo-shear, orly, gstack, EGM, the 1Password CLI, and the shared command-line tools. Edit `[tools]` for binary versions or `[vars]` for orly, gstack, and EGM, then rerun `./bin/fleet-tools`. [Version configuration](.config/mise/config.toml)

The workstation runner token comes from `op://ZMB_CD_DEV/agentsfleet-dev-runner-ant/runner-token`. To override a mapped secret, set its `NAME_REF` to the full 1Password field reference. [Vault mappings](lib/fleet/environment.py)

[MIT license](LICENSE)
