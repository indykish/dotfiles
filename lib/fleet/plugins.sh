# Prepare the pinned sources and expose skills to the shared VM account.
checkout_plugin() {
    local dir=$1 url=$2 revision=$3
    if [[ ! -d "$dir/.git" ]]; then git clone --depth 1 "$url" "$dir"; fi
    if [[ $(git -C "$dir" rev-parse HEAD) == "$revision" ]]; then return; fi
    if [[ -n $(git -C "$dir" status --porcelain) ]]; then
        echo "Pending edits in $dir. Commit or stash them before changing versions." >&2
        return 1
    fi
    git -C "$dir" fetch --quiet --depth 1 origin "$revision"
    git -C "$dir" checkout --quiet --detach FETCH_HEAD
}

link_skill() {
    local skill=$1 name=$2 target="$HOME/.agents/skills/$2"
    [[ -f "$skill/SKILL.md" ]] || { echo "Missing skill $name in $skill" >&2; return 1; }
    [[ "$target" -ef "$skill" ]] && return
    python3 -c 'from pathlib import Path; import sys; Path(sys.argv[2]).symlink_to(sys.argv[1])' "$skill" "$target"
}

link_skills() {
    local state=$1 skill doc
    mkdir -p "$HOME/.agents/skills"
    for skill in "$state"/node_modules/@agentsfleet/orly/skills/orly-* "$state"/elephant-goldfish-model/skills/egm-*; do
        link_skill "$skill" "${skill##*/}"
    done
    link_skill "$state/gstack" gstack
    for doc in "$state"/gstack/*/SKILL.md; do
        skill=${doc%/SKILL.md}
        link_skill "$skill" "gstack-${skill##*/}"
    done
}
