# shell-profiles

Personal cross-shell profile configs — bash and PowerShell 7 — with a themed
prompt, smart directory jumping, git aliases, and assorted quality-of-life
functions kept in parity across both shells.

## Contents

| Path                  | Shell                  | Entry point                       |
| --------------------- | ---------------------- | --------------------------------- |
| `bash-profile/`       | bash (Debian/Ubuntu)   | `configs/ndbash-config.sh`        |
| `powershell-profile/` | PowerShell 7+ (pwsh)   | `configs/ndpowershell-config.ps1` |
| `shared/`             | both                   | `fastfetch-config.jsonc`          |

Both configs install their dependencies once on first load, set up a themed
prompt (starship / oh-my-posh), zoxide, fastfetch, readline/PSReadLine
tweaks, and the same set of commands:

| Command | What it does |
| --- | --- |
| `g`, `gs`, `gl`, `gp`, `gpl`, `gc`, `gco`, `ga`, `gd`, `gb` | `git`, `git status`, `log`, `push`, `pull`, `commit`, `checkout`, `add`, `diff`, `branch` (extra args pass through) |
| `gbb [pattern]` | switch to a branch matching `pattern` (fzf picker if installed) |
| `repo [name]` | jump to a repo under your repos folder, or list them |
| `npm-scripts`, `nr [script]` | show `package.json` scripts / `npm run` |
| `mkcd`, `ll`, `la`, `c`, `filestamp`, `history-search`, `code-here`, `..`, `...`, `....` | general utilities |
| `ndbash-update` / `ndpwsh-update` | re-run the dependency installer |

> In PowerShell the profile replaces the built-in `gc`, `gl` and `gp` aliases
> (`Get-Content`, `Get-Location`, `Get-ItemProperty`) with the git versions.

## Bash install

One-line bootstrap (Debian/Ubuntu, amd64 or arm64):

```bash
curl -fsSL https://raw.githubusercontent.com/n3rddoom/shell-profiles/master/install.sh | bash
```

This (`install.sh`):

1. Clones/updates this repo into `~/.local/share/shell-profiles`.
2. Appends `source ".../bash-profile/configs/ndbash-config.sh"` to `~/.bashrc`
   (skipped if already present).
3. Runs `bash-profile/configs/ndbash-deps.sh`, which installs pinned releases
   of `starship`, `zoxide`, `eza` and `fastfetch` into `~/.local/bin` (no
   sudo needed for those; apt is only used for `git`/`curl` if missing).
4. Start a new shell, or run `source ~/.bashrc`, to pick it up.

The FiraCode Nerd Font is **not** installed on headless machines — fonts only
matter on the computer you connect from. It's installed automatically when a
local display is present, or set `NDBASH_INSTALL_FONT=1`.

Bootstrap env overrides:

- `SHPROF_INSTALL_DIR` — clone location (default `~/.local/share/shell-profiles`)
- `SHPROF_BRANCH` — branch/tag to install (default `master`)

Profile env options (set before the `source` line in `~/.bashrc`):

- `NDBASH_REPO_BASE` — folder used by `repo` (default `~/Repos`, or `/mnt/d/Documents/Repos` on WSL)
- `NDBASH_NO_FASTFETCH=1` — skip the startup banner
- `NDBASH_LOGO=<name>` — fastfetch logo to show (any name from
  `fastfetch --list-logos`). Default: the distro's built-in logo, except
  Ubuntu, which uses the classic, more readable `ubuntu_old`
- `NDBASH_SKIP_DEPS=1` — never auto-run the dependency installer
- `NDBASH_STARSHIP_VERSION`, `NDBASH_ZOXIDE_VERSION`, `NDBASH_EZA_VERSION`,
  `NDBASH_FASTFETCH_VERSION`, `NDBASH_NERDFONT_VERSION` — override pinned versions

Dependencies install once; a marker at `~/.local/state/ndbash/deps-done`
stops retries on every shell. Run `ndbash-update` to reinstall or retry.

Manual alternative (no curl-pipe):

```bash
git clone https://github.com/n3rddoom/shell-profiles.git ~/.local/share/shell-profiles
echo 'source "$HOME/.local/share/shell-profiles/bash-profile/configs/ndbash-config.sh"' >> ~/.bashrc
source ~/.bashrc
```

## PowerShell install

Requires **PowerShell 7+** (`winget install --id Microsoft.PowerShell -e`).
Windows PowerShell 5.1 is not supported. From a `pwsh` window:

```powershell
irm https://raw.githubusercontent.com/n3rddoom/shell-profiles/master/install.ps1 | iex
```

This (`install.ps1`):

1. Clones/updates this repo into `$env:LOCALAPPDATA\shell-profiles\repo`
   (override with `SHPROF_INSTALL_DIR`, branch with `SHPROF_BRANCH`).
2. Adds a dot-source line to `$PROFILE.CurrentUserAllHosts`, so it loads in
   both the console and VS Code.
3. Runs first-time setup: installs the `Terminal-Icons` module and
   `oh-my-posh`, `zoxide` and `fastfetch` via winget.

Manual alternative: clone anywhere and add this to your `$PROFILE`:

```powershell
. "D:\Documents\Repos\shell-profiles\powershell-profile\configs\ndpowershell-config.ps1"
```

The oh-my-posh theme (`powershell-profile/configs/mbndposh.json`) is loaded
from the repo automatically.

Profile env options:

- `NDPWSH_REPO_BASE` — folder used by `repo` (default `D:\Documents\Repos` if it exists, else `~\Repos`)
- `NDPWSH_NO_FASTFETCH=1` — skip the startup banner
- `NDPWSH_SKIP_DEPS=1` — never auto-run the dependency installer

Dependencies install once; a marker at `%LOCALAPPDATA%\shell-profiles\deps-done`
stops retries. Run `ndpwsh-update` to reinstall or retry.

## Uninstalling

```bash
bash ~/.local/share/shell-profiles/uninstall.sh            # remove from ~/.bashrc
bash ~/.local/share/shell-profiles/uninstall.sh --purge    # ...and delete the clone
```

```powershell
& "$env:LOCALAPPDATA\shell-profiles\repo\uninstall.ps1"          # remove from $PROFILE
& "$env:LOCALAPPDATA\shell-profiles\repo\uninstall.ps1" -Purge   # ...and delete the clone
```

Both back up the profile file first. Installed tools (starship, oh-my-posh,
etc.) are left in place.

## Development

CI (`.github/workflows/lint.yml`) runs `shellcheck` and `bash -n` on the bash
scripts, checks `starship.toml` parses, and runs PSScriptAnalyzer on the
PowerShell scripts.

Nerd Font glyphs in `starship.toml` and `shared/fastfetch-config.jsonc` are
written as `\u` escapes — raw private-use characters have been silently
stripped by an editor before. Some editing tools decode escapes when they
write a file, so after editing check with:
`grep -nP '[\x{E000}-\x{F8FF}]' bash-profile/configs/starship.toml shared/fastfetch-config.jsonc`
(no output means all icons are still escaped).
