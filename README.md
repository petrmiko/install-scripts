# Workstation setup

These installers assume a clean system or an existing chezmoi checkout. **Migrate Stow links first** using the [dotfiles migration guide](https://github.com/petrmiko/dotfiles#one-time-stow-migration-macos-and-fedora). The installers do not remove Stow links or switch existing Git branches. Review the scripts before running them.

## macOS, Fedora and Debian

Install Git first (on macOS, `xcode-select --install`). Clone the GitHub mirror so the installer and its supporting files come from the same revision:

```sh
git clone https://github.com/petrmiko/install-scripts.git ~/.install-scripts
cd ~/.install-scripts
```

Run **one** entry point as your normal user:

```sh
bash macos/install.sh
bash linux/fedora/base.sh
bash linux/fedora/install-gnome.sh
bash linux/fedora/install-kde.sh
```

For branch testing, add `--branch chezmoi` to `git clone` and set `export DOTFILES_BRANCH=chezmoi` before running the installer. Both repos otherwise default to `main`. To reapply, run `git pull --ff-only` in the installer checkout and rerun the same command. Fedora installs DNF5 defaults in `/etc/dnf/libdnf5.conf.d/99-petrmiko.conf`; existing `/etc/dnf/dnf.conf` settings take precedence.

Fedora runs `mise install` after applying the dotfiles to install the tools declared there. If mise fails, the installer warns and continues. Once your Stow links are migrated, you can remove the old RPM with `sudo dnf remove stow`.

Fedora desktop installs use the latest [OpenLogi RPM](https://github.com/AprilNEA/OpenLogi/releases/latest) on x86_64 and aarch64. If you already have Solaar, run `sudo dnf remove solaar` after confirming OpenLogi works for your device.

The GNOME and KDE installers show one Flatpak checklist with GNOME, Shared apps, and Discord sections. GNOME apps are preselected only in the GNOME installer. In the Discord section, both clients are unchecked on x86_64. On ARM64, Vesktop is preselected and Discord is visible but disabled. Use Space to toggle apps or Cancel to skip Flatpaks. Non-interactive runs install no Flatpaks.

### Debian nodes using Homebrew

With Git, curl, Zsh and the [Homebrew prerequisites](https://docs.brew.sh/Homebrew-on-Linux#requirements) installed, run these from the installer checkout instead of a Fedora entry point:

```sh
bash linux/brew.sh
bash dotfiles.sh
```

The first command installs Homebrew if missing, then installs Atuin, chezmoi, git-delta, mise, Starship and tpack, just as on Fedora. The second applies the dotfiles and installs Oh My Zsh if missing. Skip these steps on hosts that should not use Homebrew. For branch testing, set `DOTFILES_BRANCH=chezmoi` as above.

## Native Windows

Start in Windows PowerShell 5.1 or PowerShell 7 with current WinGet. From 5.1 the installer installs PowerShell 7 (`Microsoft.PowerShell`) via WinGet and continues in `pwsh` on the same dotfiles branch. It leaves the Windows PowerShell 5.1 profile unchanged.

If Documents is redirected, the installer creates a one-line loader at PowerShell's actual console profile path. It asks before replacing an existing profile and saves a timestamped backup beside it. Declining leaves the old profile active. Review changes when prompted. Old Oh My Posh and fnm initialization should not run alongside Starship and mise.

```powershell
$branch = 'main' # use 'chezmoi' on the test VM for BOTH repositories
$url = "https://raw.githubusercontent.com/petrmiko/install-scripts/$branch/windows"
Invoke-WebRequest -UseBasicParsing "$url/install.ps1" -OutFile ./install.ps1 -ErrorAction Stop
Invoke-WebRequest -UseBasicParsing "$url/packages.json" -OutFile ./packages.json -ErrorAction Stop
Get-Content ./install.ps1, ./packages.json
```

Review both files before running the installer. If Windows blocks scripts on a personal machine, use `Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned` for this session only. If the reviewed download is marked as coming from the internet, run `Unblock-File .\install.ps1`. Neither step overrides Group Policy. New PowerShell sessions must also allow local scripts to load the profile.

```powershell
.\install.ps1 -DotfilesBranch $branch
```

Keep `install.ps1` and `packages.json` together. Edit `windows/packages.json` to change the application list. To install just the missing packages without upgrading existing ones or applying dotfiles, run `winget import --import-file .\packages.json --no-upgrade` from that directory.

### Make PowerShell 7 the default

Restart Windows Terminal. Under **Settings (Ctrl+,) → Startup → Default profile**, choose **PowerShell** (`pwsh.exe`), not **Windows PowerShell** (`powershell.exe`), and save. This is a manual setting. Open a new tab and check:

```powershell
$PSVersionTable.PSVersion.Major # 7
$PROFILE                       # PowerShell, not WindowsPowerShell
chezmoi git -- branch --show-current
chezmoi verify
git config --show-origin --get user.email
Get-Command j, ls, ll, dir, starship, mise, atuin, delta
mise ls
tldr --show-paths
fastfetch
```

Check the prompt, history search and Zed's settings and keymap. Select a Nerd Font for icons. Run the same installer again and confirm `chezmoi diff` is empty. A branch mismatch stops the dotfiles step; inspect the checkout rather than forcing an update.
