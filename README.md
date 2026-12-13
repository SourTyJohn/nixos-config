# SourTyJohn's nixos config

Declarative **NixOS + Home Manager** flake configuration featuring dual **KDE Plasma 6**, split-proxy browser & messenger workflows (`v2rayN` + `xray` + `zapret`), reproducible Python/Go dev shells, and self-hosted services.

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
│   ├── desktop/               # Desktop environments (hyprland, plasma)
│   ├── home-programs/         # User applications (albert, brave, discord, fastfetch, firefox, gpg, kitty, obs, programming, telegram, vlc, zsh)
│   └── services/              # System services (drive-monitoring, postgres, trillium, zapret)
└── packages/
    ├── home/                  # Custom Home Manager derivations (firefox-betterfox, firefox-minifox, nix-user-repos)
    └── nixos/                 # Custom NixOS derivations (elegant-grub-theme, happ, zapret-data)
```

---

## Programs & Stack

### Desktop & System
* **Desktop Environments:** KDE Plasma 6 (`plasma-manager`) & Hyprland
* **Launcher & Terminal:** Albert launcher (`widgetsboxmodel-ng`), Kitty terminal, Fastfetch
* **Bootloader:** GRUB with custom `elegant-grub-theme`
* **Gaming:** Steam + Proton (configured for Intel CPU / NVIDIA GPU)
* **Hardware & Monitoring:** SMART drive monitoring (`modules/services/drive-monitoring.nix`)

### Browsers & Networking
* **Firefox:** General usage with declarative Betterfox & Minifox presets (`packages/home/`)
* **Brave:** Minimalist enterprise policies (`brave_policies.nix`), dynamic `.env` User-Agent injection, and **SOCKS5 proxy lock (`127.0.0.1:10808`)**
* **Telegram Desktop:** Wrapped with `proxychains-ng` — routes exclusively through the local SOCKS5 proxy (`127.0.0.1:10808`)
* **v2rayN (+ Xray core):** Capability-wrapped ELF binary (`cap_net_admin,cap_net_raw+ep`), Polkit rules for `systemd-resolved`, and declarative port/log/fingerprint seeding
* **Anti-Censorship:** `zapret-discord-youtube` service with custom hostlists (`zapret-data`) + custom `happ` package

### General Apps & Self-Hosted Services
* **Productivity & Media:** LibreOffice, Discord, OBS Studio, VLC media player, GPG
* **Notes:** Trilium Notes (`modules/services/trillium.nix`)

### Development
* **Editors:** VS Code (with separate **Python** and **Golang** profiles) & Cursor
* **Runtimes & Containers:** Python `3.13.9`, Go, Docker
* **Databases:** PostgreSQL service + `pgadmin4`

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

* **Brave Custom User-Agent:** Create `~/.config/brave-custom.env` containing `BRAVE_USER_AGENT="..."` to override Brave's User-Agent at runtime without rebuilding.
* **v2rayN Subscriptions:** Import your server nodes inside `v2rayN`; local SOCKS5 port `10808`, `info` logging, and `random` TLS fingerprint are applied automatically on `home-manager switch`.

---

## Thanks!

Config was built with inspiration and parts from:
* [sund3RRR/sunderOS](https://github.com/sund3RRR/sunderOS)
* [AlexNabokikh/nix-config](https://github.com/AlexNabokikh/nix-config)