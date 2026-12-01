# AgentsFleet setup

Use the same commands on macOS or Linux with Antigravity, Codex, Claude Code, or a terminal. Run them on the computer where the agent executes shell commands.

## 1. Install tools once per host

Start with Git, Bash, curl, your agent CLI, and access to the AgentsFleet repository. On a plain VM use Bash as your agent shell.

```bash
git clone https://github.com/indykish/dotfiles.git "$HOME/dotfiles"
cd "$HOME/dotfiles"
# Install mise if this machine needs it.
if ! command -v mise >/dev/null && ! test -x "$HOME/.local/bin/mise"; then
  installer=$(mktemp) && curl -fsSL https://mise.run -o "$installer" && sh "$installer"
fi
bin/fleet-tools agy
```

Choose `agy`, `codex`, `claude`, or `vm` for the last argument. The installer sets up Bun, Rust, cargo-shear, Python, Node, the 1Password CLI, orly, gstack, EGM, GitHub CLI, yq, gitleaks, shellcheck, actionlint, CMake and Tuist. The VM option installs skills locally and uses gstack's Codex layout. Restart your agent after installing its skills. Docker-dependent tests also require a running Docker engine with the privileges required by the test.

## 2. Configure 1Password once

1. In vault `ZMB_LOCAL_ENV`, create an item named `agent-session`. Add four fields named exactly `ENCRYPTION_MASTER_KEY`, `AGENTSFLEET_API_KEY`, `ANTHROPIC_API_KEY`, and `ANTHROPIC_WORKSPACE_ID`. Populate them from the intended existing environment. Keep the encryption key that protects the data you will use.
2. In vault `ZMB_CD_DEV`, check that the `clerk-dev` item's `publishable-key`, `secret-key`, and `issuer` belong to your intended development Clerk instance. Both publishable-key names in the UI file use this field. To use another field, set `NEXT_PUBLIC_CLERK_PUBLISHABLE_KEY_REF` and `CLERK_PUBLISHABLE_KEY_REF` to its full 1Password reference.
3. Give a 1Password service account read access to those two vaults. Set `OP_SERVICE_ACCOUNT_TOKEN` in the host's secret environment settings. For a local Bash terminal, enter it at a hidden prompt:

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

From the checkout or worktree you want to use, run **one** command:

| Host | Command |
| --- | --- |
| Antigravity CLI | `~/dotfiles/bin/fleet-start -- agy` |
| Codex CLI | `~/dotfiles/bin/fleet-start -- codex` |
| Claude Code | `~/dotfiles/bin/fleet-start -- claude` |
| VM terminal | `~/dotfiles/bin/fleet-start -- bash` |

The launcher checks tools, fetches the current branch's upstream, fast-forwards when possible, and starts the command with its environment. It reports dirty trees that would need updating, diverged branches and detached heads. To synchronize several checkouts, pass one `--repo /absolute/path` per checkout before `--`. A development command runs in the directory where you invoked the launcher.

For a hosted chat with an existing agent process, configure its task-start instructions to run `~/dotfiles/bin/fleet-start --sync-only` from the checkout. Run development commands through `~/dotfiles/bin/fleet-start -- make <target>` in that environment. Replace `~/dotfiles` with the installed path. A shell hook's exports reach its children. GUI apps need a hook or a wrapped shell command inside the app's execution environment.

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
