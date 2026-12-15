# SourTyJohn's nixos config

Declarative **NixOS + Home Manager** flake configuration featuring **KDE Plasma 6**, split-proxy browser & messenger workflows (`v2rayN` + `xray`), a proxy-routed **OpenCode** AI coding agent setup, reproducible Python/Go dev shells, and self-hosted services.

*Last updated: December 13, 2026*

---

## Screenshots

| VS Code | Firefox | Albert Launcher |
| :---: | :---: | :---: |
| ![Vscode](git-images/vscode.png "Vscode") | ![Firefox](git-images/firefox.png "Firefox") | ![Albert](git-images/albert.png "Albert") |

---

## Installation

1. Clone this repository to `~/Documents/nix-config/nixos`:
   ```bash
   git clone https://github.com ~/Documents/nix-config/nixos
   ```
2. Replace `hosts/default/hardware-configuration.nix` with your auto-generated `/etc/nixos/hardware-configuration.nix`:
   ```bash
   sudo nixos-generate-config --show-hardware-config > ~/Documents/nix-config/nixos/hosts/default/hardware-configuration.nix
   ```
3. Apply the NixOS system configuration:
   ```bash
   sudo nixos-rebuild switch --flake ~/Documents/nix-config/nixos#default
   ```
4. Apply the Home Manager configuration:
   ```bash
   nix-shell -p home-manager --run "home-manager switch --flake ~/Documents/nix-config/nixos#default"
   ```


## Install notes

1. modules/configuration/hardware
   ```nix
   # hardware pci ports
   hardware.nvidia = {
      # ...
      intelBusId = "PCI:0@0:2:0";
      nvidiaBusId = "PCI:1@0:0:0";
      # ...
   };
   ```

   This command will show hardware ports:
   ```bash
   nix-shell -p pciutils --run "lspci -D -d ::03xx"
   ```

   ```nix
   hardware.nvidia = {
      # ...
      open = false;  # set to true if using better than gtx 10 series
      # ...
   };
   ```
---

## Repository Structure

```text
.
├── flake.nix                  # Flake inputs, NixOS/Home Manager outputs & devShells
├── flake.lock                 # Pinned dependency versions
├── git-images/                # README screenshots
├── hosts/
│   └── default/
│       ├── configuration.nix  # Core NixOS system configuration
│       ├── disk-cfg.nix       # Declarative disk partitioning (Disko)
│       ├── hardware-configuration.nix
│       └── home.nix           # Home Manager entry point
├── misc/
│   └── wallpaper.jpg          # Desktop wallpaper
├── modules/
│   ├── configuration/         # System modules (bootloader, brave_policies, cursor, hardware, libreoffice, network, steam, vpn)
│   ├── desktop/               # Desktop environment configuration (plasma)
│   ├── home-programs/         # User applications (albert, brave, discord, easyeffects-audio, fastfetch, firefox, gpg, kitty, obs, opencode, programming, telegram, vlc, zsh)
│   └── services/              # System services (drive-monitoring, postgres, trillium)
└── packages/
    ├── home/                  # Custom Home Manager derivations (firefox-betterfox, firefox-minifox, nix-user-repos)
    └── nixos/                 # Custom NixOS derivations (elegant-grub-theme)
```

---

## Programs & Stack

### Desktop & System
* **Desktop Environment:** KDE Plasma 6 (`plasma-manager`)
* **Launcher & Terminal:** Albert launcher (`widgetsboxmodel-ng`), Kitty terminal, Fastfetch
* **Bootloader:** GRUB with custom `elegant-grub-theme`
* **Gaming:** Steam + Proton (configured for Intel CPU / NVIDIA GPU)
* **Hardware & Monitoring:** SMART drive monitoring (`modules/services/drive-monitoring.nix`)

### Browsers & Networking
* **Firefox:** General usage with declarative Betterfox & Minifox presets (`packages/home/`)
* **Brave:** Minimalist enterprise policies (`brave_policies.nix`), dynamic `.env` User-Agent injection, and **SOCKS5 proxy lock (`127.0.0.1:10808`)**
* **Telegram Desktop:** Wrapped with `proxychains-ng` — routes exclusively through the local SOCKS5 proxy (`127.0.0.1:10808`)
* **v2rayN (+ Xray core):** Capability-wrapped ELF binary (`cap_net_admin,cap_net_raw+ep`), Polkit rules for `systemd-resolved`, and declarative port/log/fingerprint seeding

### General Apps & Self-Hosted Services
* **Productivity & Media:** LibreOffice, Discord, OBS Studio, VLC media player, GPG
* **Notes:** Trilium Notes (`modules/services/trillium.nix`)

### Development
* **Editors:** VS Code (with separate **Python** and **Golang** profiles) & Cursor
* **AI Coding Agent:** OpenCode (`modules/home-programs/opencode.nix`) wrapped to route all traffic through the local SOCKS5/HTTP proxy (`127.0.0.1:10808`), with `ripgrep`, `fd` and `git` as extra tools
* **Runtimes & Containers:** Python `3.13.9`, Go, Docker
* **Databases:** PostgreSQL service + `pgadmin4`

#### OpenCode

* **Model:** `opencode/deepseek-v4.1-flash-free`
* **Theme:** `catppuccin`, with autoupdate disabled (versions are pinned by the flake)
* **Proxy:** the `opencode` binary is wrapped with `HTTP_PROXY` / `HTTPS_PROXY` / `NO_PROXY` set to `127.0.0.1:10808`; it refuses to start while the proxy port is not listening (start `v2rayN` first)
* **Config location:** managed declaratively in `opencode.nix` under `programs.opencode.settings`
* **Agents** (declared under `programs.opencode.agents`):
  * `readonly` — primary, read-only: cannot edit files, run shell commands, or launch subagents (including `reviewer`)
  * `coder` — primary, default agent, with its prompt declared inline; after each round of file changes it automatically launches `reviewer` and repeats the review until `NO ERRORS FOUND`
  * `reviewer` — subagent that diffs the working tree, runs tests/linters, and reports `ERRORS FOUND` / `NO ERRORS FOUND`; runs on `opencode/kimi-k2.5-free`
  * The built-in `build` and `plan` agents are hidden (`hidden = true`), so the primary picker only offers `readonly` and `coder`; `general` and `explore` remain available as subagents

---

## Zsh Aliases & Helpers

| Command | Description |
| :--- | :--- |
| `python-shell` | Enters the Python Nix dev shell (`nix develop ~/Documents/nix-config/nixos#default`) |
| `go-shell` | Enters the Golang Nix dev shell (`nix develop ~/Documents/nix-config/nixos#golang`) |
| `proxy_on` | Routes Zsh CLI traffic (`HTTP_PROXY` / `ALL_PROXY`) through `socks5h://127.0.0.1:10808` and shows `[PROXY]` in prompt |
| `proxy_off` | Disables Zsh proxy environment variables |
| `update` | Runs `sudo nixos-rebuild switch` |
| `ll` | Runs `ls -l` |

---

## Post-Install Notes

* **v2rayN Subscriptions:** Import your server nodes inside `v2rayN`; local SOCKS5 port `10808`, `info` logging, and `random` TLS fingerprint are applied automatically on `home-manager switch`.
* **Brave Custom User-Agent:** Create `~/.config/brave-custom.env` containing `BRAVE_USER_AGENT="..."` to override Brave's User-Agent at runtime without rebuilding.
* **OpenCode Proxy Guard:** `opencode` only works while the local proxy is listening on `127.0.0.1:10808`. Start `v2rayN` before launching it, otherwise the wrapper exits with an error message.

---

## Thanks!

Config was built with inspiration and parts from:
* [sund3RRR/sunderOS](https://github.com)
* [AlexNabokikh/nix-config](https://github.com)