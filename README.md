# vimfiles

Windows Vim configuration files based on the recommendations of
[Ruslan Osipov], [Keep Your vimrc file clean] and [The musings of bluz71].

`:help vimrc` recommends moving vimrc and gvimrc to vimfiles to make the setup
more portable.

## Installation

Several applications are assumed to be in the `PATH`.
[chezmoi] manages the Windows applications and configuration
needed by the Vim configuration.
[dotfiles-chezmoi] provides details.

```powershell
winget install --Id twpayne.chezmoi

chezmoi init --apply jfishe/dotfiles-chezmoi
```

### `vimfiles` installation

To install in Windows under `$env:LOCALAPPDATA\vimfiles` and symbolic link to
`$HOME`.

```powershell
cd $env:TMP
curl  --output Install-Vimfiles.ps1 `
  https://raw.githubusercontent.com/jfishe/vimfiles/master/Install-Vimfiles.ps1

# To change defaults:
Get-Help .\Install-Vimfiles.ps1 -Full
```

```powershell
# Clone and install submodules.
.\Install-Vimfiles.ps1 -Clone

# Symlink vimfiles to $HOME.
.\Install-Vimfiles.ps1 -Link

# Create Start-Menu shortcuts.
.\Install-Vimfiles.ps1 -Shortcut

# Copy wsl -d Ubuntu /usr/share/dict/words to vimfiles/dictionary/words.
# Install dictionary if needed.
.\Install-Vimfiles.ps1 -Dictionary

# Download Moby Thesaurus from
# https://raw.githubusercontent.com/zeke/moby/master/words.txt
.\Install-Vimfiles.ps1 -Thesaurus
```

### Install Vim on Windows Subsystem for Linux

On Debian derivatives, like Ubuntu, the [dotfiles] repository provides an
installation script for a compatible version of Vim with GTK3.

## `vimfiles` Update

Install the plugins in the Git repository.

```powershell
git pull
git submodule update --init --recursive
vim -c 'packloadall | helptags ALL | qa'
```

Update to the newest commits and releases that are at least 7 days old, then
review and commit the changes, if any.

```bash
./update.sh                  # submodules, vim-plug plugins, coc.nvim extensions
./update.sh submodules       # or only one of them
./update.sh plug
./update.sh coc
COOLDOWN_DAYS=0 ./update.sh  # newest commits, e.g., for an urgent fix
```

```powershell
.\Update-Vimfiles.ps1
.\Update-Vimfiles.ps1 -Only Plug -CooldownDays 0
```

```bash
git commit -am "chore: update submodules and plugins"
git push
```

Most malicious or broken releases are yanked within a few days, so the scripts
hold back commits younger than the cool down (`COOLDOWN_DAYS`, default 7):

- Submodules move to the newest such commit of their tracked branch (the
  `.gitmodules` `branch`, else the remote default branch). Avoid
  `git submodule update --remote`: it takes the tip.
- vim-plug plugins are pinned in [`vimfiles/plug-lock.vim`](vimfiles/plug-lock.vim),
  which `vimrc` passes to `Plug` as `{'commit': ...}`, so `:PlugUpdate` checks
  out the pinned commit. Do not edit the lock by hand.
- `vimfiles/autoload/plug.vim` is updated the same way. Avoid `:PlugUpgrade`.
- coc.nvim extensions are updated by coc.nvim, which reads the cool down from
  `~/.npmrc`. Add `min-release-age=7` there, in Windows and WSL separately;
  otherwise the scripts skip this step. The setting also applies to `npm`
  itself, and to `:CocUpdate` and `:CocInstall`. `COOLDOWN_DAYS=0` does not
  override it. Extensions are installed outside this repository, so their
  updates do not appear in `git diff`.
- Repositories under `github.com/jfishe/` are not held back.
- Nothing is committed: review `git diff` first.

On Linux and WSL, `~/.dotfiles/update.sh` runs `./update.sh plug`; its own
submodule update already covers these submodules.

## List Swap Files on Windows

In Windows Terminal, console Vim switches to the alternate screen at startup,
before it reads the vimrc. `vim -L` (or `vim -r` without a file) prints the
swap list there, and Vim clears it when it switches back on exit. Vim skips the
alternate screen when `VIM_TERMINAL` is set, which is why `vim -r` works inside
`:terminal`. To prevent orphan `nodejs` instances, include `--noplugin`.
Set it for the one command:

```powershell
# pwsh
$env:VIM_TERMINAL = 1; vim --noplugin -L; Remove-Item Env:VIM_TERMINAL
```

```bat
:: cmd
cmd /c "set VIM_TERMINAL=1&& vim --noplugin -L"
```

Redirecting stderr also works: `vim --noplugin -L 2>&1 | Out-Host` (pwsh) or
`vim -L 2>&1 | more` (cmd).

## Vimwiki

### New Vimwiki Diary

When creating a new diary (Journal) file, `VimwikiTitleJournal` creates the
title heading and copies the previous diary entry from `Todo` second-level
heading through the end of file.

### VimwikiLinkHandler

`VimwikiLinkHandler` opens `local:` and `file:` URLs with `wslview` or, on
Windows, with `start!`.

### Registered Wikis

- Assume registered wikis, `g:vimwiki_list` are in the Windows Documents folder
  or user home directory.
- To locate the Windows Documents folder in `cmd.exe`:

```dos
set REG_PATH=HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\
set REG_PATH=%REG_PATH%User Shell Folders
reg query "%REG_PATH%" /v Personal
```

- or with PowerShell:

```powershell
powershell -NoProfile -NonInteractive -Command `
'[Environment]::GetFolderPath([Environment+SpecialFolder]::MyDocuments)'
```

## Thesaurus

[Moby Thesaurus List by Grady Ward] maintains [Project Gutenberg files.zip].
Use a browser; the site blocks scripted download.
Copy `mthesaur.txt` to `vimfiles/thesaurus/`.

## Dictionary

Refer to `:help dictionary` and download or symlink `dictionary/words`. See
below for symlink instructions.

`Install-Vimfiles.ps1 -Dictionary` assumes '/usr/share/dict/words'
points to a compatible file.

## Vim Dependencies

Vim configuration depends on [junegunn fzf.vim].

- [fzf] a general-purpose command-line fuzzy finder and
  an interactive terminal toolkit
- [bat] for syntax-highlighted preview
- If [delta] is available, `GF?`, `Commits` and `BCommits` will use it to
  format `git diff` output.
- `Rg` requires [ripgrep (rg)] as do `:he grepprg` and `:he grepformat`.
- `Tags` and `Helptags` require Perl
- `Tags PREFIX` requires `readtags` command from [Universal Ctags]

## Gutentags & Universal ctags

- [Gutentags]
- [Universal Ctags]

Universal Ctags reads `~/ctags.d/*.ctags` and project-root `.ctags.d`.
[chezmoi] installs `~/.ctags.d/default.ctags` from [dotfiles-chezmoi], which
provides the default global excludes.
Use a project-local `.gutctags` only for project-specific overrides.

## Conquer of Completion (CoC)

[Conquer of Completion] does not depend on the python compiled with Vim. It
supports `node.js` modules that perform the linting functions of [ALE].

The script `after/plugin/coc.vim` installs extensions using
`g:coc_global_extensions`. Install CoC under `opt` instead of `start` to allow
disabling when `node.js` is unavailable.

## Asynchronous Lint Engine (ALE)

The [Asynchronous Lint Engine] supports various linting (ALELint) and
formatting (ALEFix) tools. Many of these are `node.js` packages. See
[jfishe/ALE_Nodejs] for a list and installation instructions. Others can be
installed by `pixi` or `uv`.

[Ruslan Osipov]: http://www.rosipov.com/blog/vim-pathogen-and-git-submodules/
[Keep Your vimrc file clean]: http://vim.wikia.com/wiki/Keep_your_vimrc_file_clean
[The musings of bluz71]: https://bluz71.github.io/2017/05/15/vim-tips-tricks.html
[chezmoi]: https://www.chezmoi.io/
[dotfiles-chezmoi]: https://github.com/jfishe/dotfiles-chezmoi
[dotfiles]: https://github.com/jfishe/dotfiles
[Moby Thesaurus List by Grady Ward]: https://www.gutenberg.org/ebooks/3202
[Project Gutenberg files.zip]: http://www.gutenberg.org/files/3202/files.zip
[junegunn fzf.vim]: https://github.com/junegunn/fzf.vim
[fzf]: https://github.com/junegunn/fzf
[bat]: https://github.com/sharkdp/bat
[delta]: https://github.com/dandavison/delta
[ripgrep (rg)]: https://github.com/BurntSushi/ripgrep
[Universal Ctags]: https://ctags.io/
[Conquer of Completion]: https://github.com/neoclide/coc.nvim
[Gutentags]: https://github.com/ludovicchabant/vim-gutentags
[ALE]: #asynchronous-lint-engine-ale
[Asynchronous Lint Engine]: https://github.com/dense-analysis/ale
[jfishe/ALE_Nodejs]: https://github.com/jfishe/ALE_Nodejs
