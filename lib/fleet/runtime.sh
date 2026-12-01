# Shared Bash runtime for fleet-start and fleet-tools.
state=${FLEET_TOOL_HOME:-"$HOME/.local/share/fleet-tools"}
if [[ -f "$state/tool-path" ]]; then
    IFS= read -r tool_path < "$state/tool-path"
    export PATH="$tool_path:$PATH"
    export GSTACK_ROOT="$state/gstack"
fi
if [[ $(uname -s) == Linux ]]; then
    export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
    export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
    export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
fi

check_tools() {
    local cmd skill
    for cmd in python3 git bun node rustc cargo cargo-shear op orly gh yq gitleaks shellcheck actionlint cmake tuist; do
        command -v "$cmd" >/dev/null || { echo "Missing $cmd. Run fleet-tools." >&2; return 1; }
    done
    for skill in orly-build egm-review; do
        [[ -r "$HOME/.agents/skills/$skill/SKILL.md" ]] || { echo "Missing $skill skill" >&2; return 1; }
    done
    [[ -r "$HOME/.agents/skills/gstack-review/SKILL.md" || -x "$state/gstack/browse/dist/browse" ]] ||
        { echo "Missing gstack. Run fleet-tools." >&2; return 1; }
}
