# direnv, ~/.local/bin, OpenRouter routing and work-tooling completions load on macOS only.
if [[ $(uname) == "Darwin" ]]; then
    eval "$(direnv hook zsh)"
    export PATH="$HOME/.local/bin:$PATH"
    export SENTRY_POST_MERGE_AUTO_UPDATE=1

    [[ -r "$HOME/.config/zsh/claude-or.zsh" ]] && source "$HOME/.config/zsh/claude-or.zsh"

    # sentry-devenv and copilot completions
    fpath=("/Users/jessebox/.local/share/zsh/site-functions" $fpath)
fi
