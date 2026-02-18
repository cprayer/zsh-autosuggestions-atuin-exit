# zsh-autosuggestions-atuin-exit

Color `zsh-autosuggestions` suggestions based on the last recorded exit status from `atuin`.

## Why

When you mistype a command once, `zsh-autosuggestions` can keep suggesting that same command.
Atuin stores whether each command succeeded/failed, so we can show:

- soft green for "last exit = 0"
- soft red for "last exit != 0"

So you can notice "this suggestion failed last time" before accepting it.

## Features

- Success/failure color for suggestions
- Directory-aware fallback:
  - If the command exists in Atuin history for the current directory, use that status
  - Otherwise, fall back to the most recent status globally
- Simple per-prompt cache (fast; avoids calling atuin on every keystroke)

## Requirements

- zsh
- `zsh-autosuggestions`
- `atuin`

## Installation

### Manual

Source the plugin after `zsh-autosuggestions` and after `atuin` is available:

```zsh
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
eval "$(atuin init zsh)"

source /path/to/zsh-autosuggestions-atuin-exit/zsh-autosuggestions-atuin-exit.plugin.zsh
```

### Oh My Zsh

Clone into `$ZSH_CUSTOM/plugins`:

```sh
git clone https://github.com/YOURNAME/zsh-autosuggestions-atuin-exit \
  "$ZSH_CUSTOM/plugins/zsh-autosuggestions-atuin-exit"
```

Then add to `~/.zshrc`:

```zsh
plugins=(... zsh-autosuggestions zsh-autosuggestions-atuin-exit ...)
```

Make sure `zsh-autosuggestions` is loaded before this plugin.

### zinit

```zsh
zinit light zsh-users/zsh-autosuggestions
zinit light YOURNAME/zsh-autosuggestions-atuin-exit
```

### Antigen

```zsh
antigen bundle zsh-users/zsh-autosuggestions
antigen bundle YOURNAME/zsh-autosuggestions-atuin-exit
```

## Configuration

Optional flag (off by default):

```zsh
export ZSH_ATUIN_AUTOSUGGEST_FORCE_GLOBAL_FILTER=1
```

When enabled, the plugin forces `atuin search --filter-mode global` so the global fallback is not affected by your Atuin `filter_mode` (e.g. `directory`, `workspace`).

Edit these 2 lines in `zsh-autosuggestions-atuin-exit.plugin.zsh`:

```zsh
typeset -g _ATUIN_AUTOSUGGEST_SUCCESS_STYLE='fg=#5fa980'
typeset -g _ATUIN_AUTOSUGGEST_FAILURE_STYLE='fg=#a06a6a'
```

The `fg=#rrggbb` values are RGB hex colors.

## Demo (asciinema)

This repo includes a short asciinema recording showing:

- a suggestion colored as success (exit = 0)
- a suggestion colored as failure (exit != 0)

Click to play (opens on asciinema.org):

[![asciicast](https://asciinema.org/a/dBNgHjtxR4JucbQl.svg)](https://asciinema.org/a/dBNgHjtxR4JucbQl?autoplay=1)

Re-upload and update the ID if you ever replace the cast:

```sh
asciinema upload --server-url https://asciinema.org demo/autosuggest-success-failure.cast
```

Play it locally:

```sh
asciinema play demo/autosuggest-success-failure.cast
```

Note: GitHub README doesn't run the interactive player inline, so the link opens the player page.

## Tests

There is no standard test framework for zsh plugins, but you can run the included script:

```sh
zsh ./tests/test.zsh
```

## Troubleshooting

- Suggestions are always the same color:
  - confirm `atuin search --limit 1 --search-mode prefix --format '{exit}' -- "<your command>"` prints something
  - confirm this plugin is sourced after `zsh-autosuggestions`
- Colors look different than expected:
  - terminal themes vary; tweak `_ATUIN_AUTOSUGGEST_*_STYLE` values
  - run `zsh ./preview-colors.zsh` to preview options
