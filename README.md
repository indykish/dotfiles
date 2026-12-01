# dotfiles

[![gitleaks](https://github.com/indykish/dotfiles/actions/workflows/gitleaks.yml/badge.svg?branch=master)](https://github.com/indykish/dotfiles/actions/workflows/gitleaks.yml)
[![orly](https://img.shields.io/npm/v/@agentsfleet/orly?label=orly)](https://www.npmjs.com/package/@agentsfleet/orly)

Kishore's macOS setup. Names, emails, and paths are Kishore's, and the clone
lives at `~/Projects/dotfiles`.

- [Git](https://git-scm.com)
- [tmux](https://github.com/tmux/tmux)
- [Starship](https://starship.rs)
- [mise](https://mise.jdx.dev)
- [iTerm2](https://iterm2.com)
- [Rex](https://www.superlogical.com/updates/public-testing-beginning) (not installed yet)
- Coding agents: [Claude Code](https://claude.com/claude-code),
  [Codex](https://github.com/openai/codex), [Amp](https://ampcode.com),
  [opencode](https://opencode.ai)

> [!IMPORTANT]
> Rules, gates, and agent governance moved to
> [agentsfleet/orly](https://github.com/agentsfleet/orly). Run `orly init` in
> each repository; nothing resolves out of this checkout.

## Before you begin

- Git, with SSH access to GitHub
- [Homebrew](https://brew.sh): `brew install coreutils && brew install --cask iterm2`
- [mise](https://mise.jdx.dev/getting-started.html): `curl https://mise.run | sh`
  (not the Homebrew build; `.zshrc` activates `~/.local/bin/mise`)
- [gstack](https://github.com/garrytan/gstack)
- The coding agents you use

## Set up a new machine

### 1. Clone

```bash
git clone git@github.com:indykish/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
```

### 2. Link the configs

```bash
for f in .zshrc .zshenv .tmux.conf .config/starship.toml .config/mise/config.toml \
  .claude/settings.json .codex/config.toml .config/amp/settings.json \
  .config/opencode/opencode.json bin/provision-env-1password; do
  mkdir -p ~/"$(dirname "$f")" && ln -sfn "$PWD/$f" ~/"$f"
done
```

Symlinks, so changes you or an installer make show up here as a diff to commit.
`ln -sfn` replaces whatever is already at the target; back it up first.

### 3. Copy the Git config and install tools

Change the name and emails in `.gitconfig` and `.gitconfig-agentsfleet` first.
`cp -i` asks before overwriting.

```bash
cp -i .gitconfig .gitconfig-agentsfleet .gitignore_global ~/
~/.local/bin/mise install
exec zsh
```

Then install orly with `bun add -g @agentsfleet/orly`, and set the iTerm2
profile font to MesloLGS NF 13.

### 4. Load AgentsFleet for a session

The same setup works in a Bash session on Antigravity, Codex, Claude, or a VM.
Install Bash, Python 3.8+, and the 1Password CLI. Use your host's secret settings
to inject a read-only `OP_SERVICE_ACCOUNT_TOKEN` scoped to the development vaults
`ZMB_LOCAL_ENV` and `ZMB_CD_DEV` and any vault holding your override references.

From this checkout:

```bash
source bin/env-setup.sh
# Run AgentsFleet commands in this shell or its descendants.
```

The script exports shared credentials and sets the UI, runner, and daemon
environment file paths. It uses a new private temporary directory per invocation
and writes files with mode `600`. The encryption key and session pepper are
exported to the session for the native daemon. Remove the temporary directory
after the services and commands using it have stopped.

```bash
rm -r -- "${AGENTSFLEET_UI_ENV_FILE:?}" "${AGENTSFLEET_RUNNER_ENV_FILE:?}" "${AGENTSFLEET_RUSTD_ENV_FILE:?}"
rmdir -- "${AGENTSFLEET_UI_ENV_FILE%/*}"
unset AGENTSFLEET_UI_ENV_FILE AGENTSFLEET_RUNNER_ENV_FILE AGENTSFLEET_RUSTD_ENV_FILE
```

Supply these through your host's secure settings or configure their corresponding
`_REF` variables with approved 1Password references:

- `ENCRYPTION_MASTER_KEY` (reuse the existing key for existing encrypted data)
- `AGENTSFLEET_API_KEY`
- `ANTHROPIC_API_KEY` and `ANTHROPIC_WORKSPACE_ID`

An explicit reference takes precedence over an existing binding. Existing
bindings otherwise take precedence over vault defaults. For an existing Clerk
deployment, match both publishable key names to the intended Clerk instance.
Set `AGENTSFLEET_RUNNER_TOKEN_REF` if you need an enrolled runner.

Host-specific tool paths, Git authentication, and app sign-ins are configured
on each host. Use the host's startup hook, if available, or source the script
in the same shell command that starts your workload. Run provisioning at session
startup, after secret injection and after any VM snapshot has been restored.

### Legacy workstation and E2E files (optional)

```bash
provision-env-1password            # write
provision-env-1password --doctor   # verify
```

Needs `OP_SERVICE_ACCOUNT_TOKEN` exported; never commit or print it. Writes
these from 1Password, mode `600`:

- `~/.config/agentsfleet/.env`: API keys, the Grafana dev connection
  (`GRAFANA_SERVER` and `GRAFANA_TOKEN` for `gcx`, plus `GRAFANA_DEV_*`
  namespace and datasource UIDs), and paths to the three files below
- `~/.config/agentsfleet/ui.env.local`, `runner.env.local`, `agentsfleetd.env.local`
- `~/.config/e2e/.env`

## macOS process limits (optional)

Only if you see `fork: resource temporarily unavailable`:

```bash
echo "kern.maxproc=16384" | sudo tee -a /etc/sysctl.conf
echo "kern.maxprocperuid=8192" | sudo tee -a /etc/sysctl.conf
sudo sysctl -w kern.maxproc=16384 kern.maxprocperuid=8192
printf '%s\n' 'ulimit -u 8192' 'ulimit -n 65536' >> ~/.zshenv && exec zsh
```

Repeated runs append duplicate lines; inspect both files first.

## License

[MIT](LICENSE)
