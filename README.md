# AgentsFleet setup

[![gitleaks](https://github.com/indykish/dotfiles/actions/workflows/gitleaks.yml/badge.svg?branch=master)](https://github.com/indykish/dotfiles/actions/workflows/gitleaks.yml)
[![orly](https://img.shields.io/npm/v/@agentsfleet/orly?label=orly)](https://www.npmjs.com/package/@agentsfleet/orly)

Set up the macOS or Linux machine where Antigravity Desktop, Codex, Claude, or your terminal runs project commands. Each uses the same tools and the same AgentsFleet environment.

## 1. Install tools once per host

Start with Git, Bash, curl, and access to the AgentsFleet repository.

```bash
git clone https://github.com/indykish/dotfiles.git "$HOME/dotfiles"
cd "$HOME/dotfiles"
# Install mise if this machine needs it.
if ! command -v mise >/dev/null && ! test -x "$HOME/.local/bin/mise"; then
  installer=$(mktemp) && curl -fsSL https://mise.run -o "$installer" && sh "$installer"
fi
bin/fleet-tools
```

The installer builds the shared tools and links skills under `~/.agents/skills`. It can run on a VM before you install or open any agent app. Docker-dependent tests also need a running Docker engine with the privileges required by the test.

### Change a tool version

1. Edit [.config/mise/config.toml](.config/mise/config.toml). Under `[tools]`, change the version next to the tool name, such as `bun`, `rust`, `"cargo:cargo-shear"`, or `tuist`. Replace `latest` with a release to pin a tool.
2. Under `[vars]`, set `orly` to an npm release and `gstack` or `egm` to the desired upstream Git commit. The installer checks out those commits before building gstack and linking the skills.
3. Commit the change. On each host, run `git -C ~/dotfiles pull --ff-only` and `~/dotfiles/bin/fleet-tools`. Chat startup reuses the installed tools. Project-level toolchain pins still apply in their respective repositories.

## 2. Configure 1Password once

The only secret a new VM needs in its process environment is `OP_SERVICE_ACCOUNT_TOKEN`. Complete steps 1 and 2 once in 1Password, then inject the token on each VM.

1. Use the following fields on the existing items in `ZMB_CD_DEV`. On `agentsfleet-anthropic-api-token`, set the `workspace-id` field to the Anthropic workspace ID for its key, or set `ANTHROPIC_WORKSPACE_ID_REF` to the 1Password reference where that ID is stored. When connecting to an existing database, verify that its data was encrypted with the selected master key.

   | Variable | Item | Field |
   | --- | --- | --- |
   | `ENCRYPTION_MASTER_KEY` | `encryption-master-key` | `credential` |
   | `AGENTSFLEET_API_KEY` | `agentsfleet-admin` | `api-key` |
   | `ANTHROPIC_API_KEY` | `agentsfleet-anthropic-api-token` | `credential` |
   | `ANTHROPIC_WORKSPACE_ID` | `agentsfleet-anthropic-api-token` | `workspace-id` |

2. In vault `ZMB_CD_DEV`, check that the `clerk-dev` item's `publishable-key`, `secret-key`, and `issuer` belong to your intended development Clerk instance. Both publishable-key names in the UI file use this field. To use another field, set `NEXT_PUBLIC_CLERK_PUBLISHABLE_KEY_REF` and `CLERK_PUBLISHABLE_KEY_REF` to its full 1Password reference.
3. Give the service account read access to `ZMB_CD_DEV` for the development items and `ZMB_LOCAL_ENV` for the existing tool credentials. Set `OP_SERVICE_ACCOUNT_TOKEN` in the host's secret environment settings. For a local Bash terminal, enter it at a hidden prompt:

   ```bash
   read -rsp '1Password service account token: ' OP_SERVICE_ACCOUNT_TOKEN && echo
   export OP_SERVICE_ACCOUNT_TOKEN
   ```

Session commands use an explicit `NAME_REF` first, an existing `NAME` binding second, and the mapped vault field third. A host with the four bindings already injected can use them immediately. E2E commands also require read access to `E2E_WORK`. An enrolled runner can supply `AGENTSFLEET_RUNNER_TOKEN_REF`.

## 3. Start each chat from the working tree

Clone the project once if you need a checkout:

```bash
git clone https://github.com/agentsfleet/agentsfleet.git "$HOME/agentsfleet"
cd "$HOME/agentsfleet"
```

Open your desktop app normally and select the project checkout. Put these instructions in the app's workspace rules or task-start instructions:

```text
At the beginning of each chat, run ~/dotfiles/bin/fleet-start from the project checkout.
Run project commands through ~/dotfiles/bin/fleet-start so each command inherits the AgentsFleet environment.
```

`fleet-start` checks tools and fetches the current branch's upstream. It fast-forwards when possible and reports a dirty tree that needs updating, a diverged branch, or a detached head. For multiple checkouts, pass one `--repo /absolute/path` per checkout.

To work in the desktop app's terminal or a VM shell, run this once from the checkout:

```bash
~/dotfiles/bin/fleet-start bash
```

Run commands in the resulting shell and type `exit` when finished. For a single tool call use, for example, `~/dotfiles/bin/fleet-start make lint-all`.

## Select only the environment you need

`fleet-start` selects AgentsFleet. For direct use after the tool install, load its executable paths in Bash:

```bash
export PATH="$(cat "${FLEET_TOOL_HOME:-$HOME/.local/share/fleet-tools}/tool-path"):$PATH"
~/dotfiles/bin/fleet-env --only agentsfleet --run bash
~/dotfiles/bin/fleet-env --only e2e --run bash
```

Each command opens a shell for the selected scope. Exit the shell after its services stop. The provisioner removes its temporary UI, runner, and daemon files when the foreground command exits. The session pepper and encryption key are inherited by the native daemon.

To write persistent workstation files, run `~/dotfiles/bin/fleet-env --only agentsfleet` or `--only e2e` and confirm the destination. Use `--only all` for both. Verify the selected files with `~/dotfiles/bin/fleet-env --only agentsfleet --doctor` or the corresponding scope.

## License

[MIT](LICENSE)
