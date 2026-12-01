if [[ -r "$HOME/.config/agentsfleet/.env" ]]; then
  source "$HOME/.config/agentsfleet/.env"
fi
if [[ -r "$HOME/.config/e2e/.env" ]]; then
  source "$HOME/.config/e2e/.env"
fi
