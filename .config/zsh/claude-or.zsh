# Routes Claude Code at Sentry's OpenRouter org instead of the Claude subscription.
# Sourced by .zshrc, and re-sourced on demand by herdr-claude-or so that panes
# started before this file existed can still be primed.

claude-or-env() {
  local key
  key="$(op read 'op://Employee/OpenRouter API Key - sentry/credential' --account sentry.1password.com)" || return 1

  export OPENROUTER_API_KEY="${key}"
  export ANTHROPIC_BASE_URL="https://openrouter.ai/api"
  export ANTHROPIC_AUTH_TOKEN="$OPENROUTER_API_KEY"
  export ANTHROPIC_API_KEY="" # Important: must be explicitly empty
}

claude-or() {
  (claude-or-env && command claude "$@")
}
