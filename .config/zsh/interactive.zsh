typeset -U path
path=("$HOME/.opencode/bin" "$HOME/.bun/bin" "$HOME/.local/bin" "$HOME/bin" "$HOME/.grok/bin" $path)
export EDITOR=vim VISUAL=vim GOPATH="$HOME/code/go" GPG_KEY_ID=72980C0F4BF701C8

# Let the AgentsFleet CLI use its stored endpoint and telemetry preference.
unset AGENTSFLEET_API_URL AGENTSFLEET_STATE_DIR AGENTSFLEET_TELEMETRY_DISABLED

if [[ $OSTYPE == darwin* ]]; then
  export CLICOLOR=1 LSCOLORS=DxFxdxdxCxGxGxBxBxDcDd
  alias ls='ls -G'
fi
alias claude='CLAUDE_CONFIG_DIR="$HOME/.claude" "$HOME/.local/bin/claude"'
alias claude2='CLAUDE_CONFIG_DIR="$HOME/.claude2" "$HOME/.local/bin/claude"'
alias codex='codex --no-alt-screen'

if [[ ( $TERM == xterm-rex || ${TERM_PROGRAM:l} == rex ) && $TERM != (tmux*|screen*|dumb) &&
      -z $TMUX && -z $STY && -z $SSH_CONNECTION ]] && infocmp xterm-kitty >/dev/null 2>&1; then
  export TERM=xterm-kitty
fi

if [[ -s "$HOME/.railway/env" ]]; then
  source "$HOME/.railway/env"
fi
(( $+commands[mise] )) && eval "$(mise activate zsh)"
fpath=("$HOME/.bun" "$HOME/.grok/completions/zsh" $fpath)
autoload -Uz compinit && compinit
if (( $+commands[starship] )); then
  eval "$(starship init zsh)"
fi
