# dotfiles

A universal zsh setup for **macOS** and **Arch Linux**, managed as symlinks with GNU `stow`.
`~/dotfiles` is the source of truth and `$HOME` is the target; files are never copied, so edits
always happen inside this repository.

This configures the shell, prompt, terminal, editor and AI-agent rules on every machine. Setting up
a Sentry development environment is **out of scope** — Sentry documents that itself, and the
[work layer](#work-layer) below links to it.

## Dependencies

`packages.tsv` is the single source of truth, one row per tool, with a `scope` column
(`core`, `core-optional`, `work`) and a `ref` column naming the `file:line` that justifies each row.
Read it with the commands in step 2 rather than from a list here, so there is only ever one copy to
keep true.

`git` and `zsh` ship with both platforms. `fzf`, `ripgrep` and `bat` are installed by Zinit in
step 5 and are deliberately absent from the manifest — they are not package-manager dependencies.
`claude` is a self-managing install under `~/.local/share/claude/versions/`.

Version managers such as `pyenv`, `volta` and `nvm` are not tracked here. Neither are two generated
files: `~/.zprofile`, because login-shell environment setup is machine-local and Homebrew's installer
writes its own line into it in step 1, and `~/.p10k.zsh`, which powerlevel10k's wizard generates in
step 5.

## Bootstrap

### 1. Prerequisites — human required

These need a GUI dialog, an administrator password, or an interactive build. An agent cannot
complete them unattended.

**macOS** — the Command Line Tools installer opens a dialog that must be accepted:

```bash
xcode-select -p >/dev/null 2>&1 || xcode-select --install
```

Then Homebrew, which prompts for an administrator password and appends its `shellenv` line to
`~/.zprofile`:

```bash
command -v brew >/dev/null 2>&1 || \
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$([ -x /opt/homebrew/bin/brew ] && /opt/homebrew/bin/brew shellenv || /usr/local/bin/brew shellenv)"
```

Apple Silicon installs to `/opt/homebrew`, Intel to `/usr/local`; the `eval` above covers both for
this session.

**Arch** — `sudo` prompts for a password:

```bash
sudo pacman -Syu --needed base-devel git
```

An AUR helper is needed only for the optional and work tiers, never for the core path. Building one
requires an interactive `makepkg`:

```bash
command -v paru >/dev/null 2>&1 || {
  git clone https://aur.archlinux.org/paru-bin.git /tmp/paru-bin
  cd /tmp/paru-bin && makepkg -si
}
```

### 2. Install packages

Clone first so the manifest is available:

```bash
git clone git@github.com:Jesse-Box/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

**macOS:**

```bash
awk -F'\t' '$2=="core" && $4=="formula" {print $3}' packages.tsv | xargs brew install
awk -F'\t' '$2=="core" && $4=="cask"    {print $3}' packages.tsv | xargs brew install --cask
```

**Arch:**

```bash
awk -F'\t' '$2=="core" && $6=="repo" {print $5}' packages.tsv | xargs sudo pacman -S --needed
```

Swap `core` for `core-optional` to add the terminal, editor and multiplexer, or for `work` to add
the work layer's tools. Rows whose `pacman_source` is `aur` need the helper from step 1 instead of
`pacman`.

The core tier includes a Nerd Font. **Setting the terminal to use it is a human step** — select
*JetBrainsMono Nerd Font* in the terminal's preferences, or the prompt renders as blank boxes. The
package also ships `Mono`, `Propo` and no-ligature `NL` families whose names differ; the prompt
needs any one of them, so match the name exactly as the terminal lists it.

### 3. Link

Stow refuses to overwrite a file it does not manage, so list conflicts first:

```bash
cd ~/dotfiles && git ls-files | grep -vE '^(README\.md|\.gitignore|packages\.tsv|\.stow-local-ignore|\.agents/(AGENTS\.md\.proposed|pr-comment-examples\.md))$' | while read -r f; do
  [ -e "$HOME/$f" ] || continue
  [ "$(readlink -f "$HOME/$f")" = "$(readlink -f "$HOME/dotfiles/$f")" ] || echo "$HOME/$f"
done
```

Back up anything it prints, then move the original aside so stow can take the path:

```bash
cd ~/dotfiles && git ls-files | grep -vE '^(README\.md|\.gitignore|packages\.tsv|\.stow-local-ignore|\.agents/(AGENTS\.md\.proposed|pr-comment-examples\.md))$' | while read -r f; do
  [ -e "$HOME/$f" ] || continue
  [ "$(readlink -f "$HOME/$f")" = "$(readlink -f "$HOME/dotfiles/$f")" ] && continue
  mv "$HOME/$f" "$HOME/$f.bak"
done
```

Then link:

```bash
cd ~/dotfiles && stow .
```

Between here and step 5 the shell is half-configured. That is expected.

### 4. Default shell — human required

`chsh` prompts for the account password:

```bash
[ "$(basename "$SHELL")" = zsh ] || chsh -s "$(command -v zsh)"
```

### 5. First shell start — human required

```bash
exec zsh -l
```

On first start `.zshrc` clones Zinit into `~/.local/share/zinit/zinit.git`, then installs and
compiles these:

- `powerlevel10k` — the prompt
- `fzf` — `CTRL-T`, `CTRL-R`, `ALT-C`
- `ripgrep` — content search behind `CTRL-F`
- `bat` — syntax-highlighted previews for `CTRL-T` and `CTRL-F`
- `fast-syntax-highlighting`, `zsh-completions`, `zsh-autosuggestions`, `fzf-tab`

That part needs network access and a few minutes, but no input. None of it comes from the system
package manager.

Powerlevel10k then finds no prompt configuration and **launches its interactive wizard at the first
prompt**, which an agent cannot complete unattended. Several of its questions ask which glyphs render
correctly, so **the terminal must already be using the Nerd Font from step 2** before answering — a
terminal still on its default font produces a prompt configured around missing glyphs.

Answer in this order to reproduce the tracked setup:

```text
nerdfont-v3 + powerline, small icons, unicode, lean, 24h time, 1 line,
compact, few icons, fluent, transient_prompt, instant_prompt=verbose
```

The wizard writes `~/.p10k.zsh`, which is machine-local and not tracked here. Rerun it at any time
with `p10k configure`.

### 6. Verify

```bash
cd ~/dotfiles && git ls-files | grep -vE '^(README\.md|\.gitignore|packages\.tsv|\.stow-local-ignore|\.agents/(AGENTS\.md\.proposed|pr-comment-examples\.md))$' | while read -r f; do
  if [ "$(readlink -f "$HOME/$f")" = "$(readlink -f "$HOME/dotfiles/$f")" ]
  then printf 'linked  %s\n' "$f"; else printf 'MISSING %s\n' "$f"; fi
done

for c in stow tree fzf rg bat; do
  command -v "$c" >/dev/null 2>&1 && printf 'ok      %s\n' "$c" || printf 'MISSING %s\n' "$c"
done

[ -f ~/.claude/CLAUDE.md ] && echo 'ok      CLAUDE.md resolves through the symlink'
zsh -lic 'true' 2>&1 | grep -qi 'not found' \
  && echo 'FAIL    shell startup errors' || echo 'ok      clean shell startup'
```

Every line must read `ok` or `linked`. The link check compares **resolved paths** rather than
testing for a symlink, because stow folds directories: `~/.config/ghostty` and `~/.config/zsh`
become directory symlinks, so the files inside them are real files reached through the link and a
per-file `[ -L ]` test reports false failures.

## What gets linked

| Target in `$HOME` | Purpose |
| --- | --- |
| `.zshrc` | Shell configuration |
| `.gitconfig` | Git identity, editor, GitHub URL rewriting |
| `.agents/AGENTS.md` | Agent rules, harness-agnostic |
| `.agents/skills/herdr-orchestration/` | Shared agent skill |
| `.claude/CLAUDE.md` | Symlink to `AGENTS.md`, committed as a symlink |
| `.config/ghostty/config` | Ghostty terminal |
| `.config/zed/settings.json` | Zed editor |
| `.config/zsh/sentry.zsh` | Work layer |
| `.config/zsh/claude-or.zsh` | OpenRouter routing for Claude Code |
| `.local/bin/herdr-claude-or` | Herdr pane routing wrapper |

Stow folds a directory that does not already exist in `$HOME` into a single directory symlink, and
descends into one that does. Where `~/.config/zed` already exists but `~/.config/zsh` does not, the
result is a file link at `~/.config/zed/settings.json` and a directory link at `~/.config/zsh` —
both correct, differing only in granularity. It is also why `~/.claude` and `~/.agents` keep
working: they hold unmanaged state, so stow descends and links only the files above.

`stow -D .` removes every link this repository owns. `packages.tsv` is tracked but deliberately not
linked — it is repository metadata rather than configuration, so `.stow-local-ignore` holds it out
of `$HOME` along with `README.md`, `.gitignore` and `.git`.

`.gitconfig` hardcodes `user.name` and `user.email`, so **anyone else who stows this commits as
Jesse**. It also sets `credential.helper = store`, which writes credentials in plaintext to
`~/.git-credentials`, and rewrites `https://github.com/Jesse-Box/` URLs to SSH — that rule is
scoped to this owner, so third-party `https` remotes are untouched. Change the identity and the
credential helper before using this on someone else's machine.

## Features

| Key | Action |
| --- | --- |
| `CTRL-T` | Fuzzy file search under the current directory, inserts the path at the cursor. Respects `.gitignore`. Previews with `bat` |
| `CTRL-R` | Fuzzy command history search |
| `ALT-C` | Fuzzy directory search and `cd`, previewed with `tree` |
| `CTRL-F` | Live `ripgrep` content search with `bat` preview, opening the match in `vim` at the matching line |

## Making changes

A file's path inside `~/dotfiles` must match where its symlink should appear relative to `$HOME`:

```text
$HOME
├─ .zshrc        → symlink
└─ dotfiles/
   └─ .zshrc
```

Edit files inside `~/dotfiles`, never the symlink. Run `stow .` again after adding files; existing
links need no refreshing.

`.agents/AGENTS.md` holds the agent rules and assumes nothing about which agent reads it. Each
harness gets a pointer at the filename it expects — `.claude/CLAUDE.md` is a committed symlink back
to it — so another harness means another pointer, not another copy. Skills live under
`.agents/skills/` because `~/.agents/skills` is already shared between agent tools.

## Work layer

Getting a Sentry development environment running is not this repository's job. Sentry maintains it,
and these are the authority — follow them rather than anything here:

- [Environment setup](https://develop.sentry.dev/development-infrastructure/environment/)
- [`devenv` install](https://github.com/getsentry/devenv#install)

What this repository contributes is `.config/zsh/sentry.zsh`, sourced from `.zshrc`. Its four
statements load behind a `uname` check for `Darwin`. That guard is a **proxy for "this is the work
machine"**, not a statement about operating systems — it holds only while the sole Mac is the work
machine, and a personal Mac or a Linux work machine would need an explicit switch instead.

- The `direnv` shell hook. Sentry's docs assume direnv already works and only tell you to run
  `direnv allow`.
- `SENTRY_POST_MERGE_AUTO_UPDATE=1`, which makes Sentry's `post-merge` git hook run `devenv sync`
  automatically.
- `claude-or.zsh`, routing Claude Code through the work OpenRouter account. It reads a credential
  from 1Password, so it needs the CLI from the `work` tier and an `op signin` first.
- An `fpath` entry for the zsh completions devenv installs to `~/.local/share/zsh/site-functions`.

`.local/bin/herdr-claude-or` wraps that routing for Herdr panes and additionally needs `herdr`,
`claude`, `python3`, `curl` and `HERDR_ENV=1`. Run `herdr-claude-or --help` for its contract.

## FAQ

**Stow reports a conflict and suggests `stow --adopt`.** `--adopt` moves the conflicting file from
`$HOME` into `~/dotfiles` and replaces the original with a symlink — **overwriting the repository's
copy** with whatever was in `$HOME`. Use it only when migrating a setup you trust into this
repository, and check `git diff` immediately afterwards. On a fresh machine, back up and move the
conflicts aside instead, as in step 3.

**The prompt shows blank boxes.** The Nerd Font from step 2 is not installed, or the terminal is not
set to JetBrainsMono Nerd Font.

**A new shell prints `command not found`.** A `core` tool from `packages.tsv` is missing; re-run
step 2.

**Zinit fails to clone its plugins.** It clones over `https`, so this is network or proxy trouble —
the `insteadOf` rule in `.gitconfig` is scoped to this owner's repositories and does not affect it.
