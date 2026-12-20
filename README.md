# SourTyJohn's nixos config

NixOS + Home Manager flake with KDE Plasma 6.

*Last updated: December 20, 2026*

## Screenshots

| VS Code | Firefox | Albert Launcher |
| :---: | :---: | :---: |
| ![Vscode](git-images/vscode.png "Vscode") | ![Firefox](git-images/firefox.png "Firefox") | ![Albert](git-images/albert.png "Albert") |

## Install

```bash
git clone https://github.com ~/Documents/nix-config/nixos
sudo nixos-generate-config --show-hardware-config > ~/Documents/nix-config/nixos/hosts/default/hardware-configuration.nix
bash ~/Documents/nix-config/nixos/scripts/setup-openclaw.sh   # as user nix, before the first rebuild
sudo nixos-rebuild switch --flake ~/Documents/nix-config/nixos#default
nix-shell -p home-manager --run "home-manager switch --flake ~/Documents/nix-config/nixos#default"
bash ~/Documents/nix-config/nixos/scripts/setup-openclaw.sh   # again, to record the sshd host key
```

Second profile for the Ryzen 7 255 + RTX 5050 laptop (`#amd`): regenerate
`hosts/amd/hardware-configuration.nix` on that machine and replace the
placeholder GPU bus IDs in `modules/configuration/hardware-amd.nix` with the
output of `lspci -D -d ::03xx`, then:

```bash
sudo nixos-rebuild switch --flake ~/Documents/nix-config/nixos#amd
nix-shell -p home-manager --run "home-manager switch --flake ~/Documents/nix-config/nixos#amd"
```

NVIDIA bus IDs live in `modules/configuration/hardware.nix`. Find yours with:
```bash
nix-shell -p pciutils --run "lspci -D -d ::03xx"
```
Set `hardware.nvidia.open = true` only for cards newer than the GTX 10 series.

## Installed

* **Desktop:** KDE Plasma 6, Albert, Kitty, Fastfetch, GRUB (elegant theme)
* **Browsers:** Firefox, Brave (SOCKS5 `127.0.0.1:10808`)
* **Proxy:** v2rayN + Xray core
* **Messaging:** Telegram Desktop (via proxychains), Discord
* **Media/office:** OBS Studio, VLC, LibreOffice, EasyEffects, GPG
* **Dev:** VS Code (Python and Go profiles), Cursor, OpenCode, Python 3.13.9, Go, Docker, PostgreSQL + pgadmin4
* **Gaming:** Steam + Proton
* **Services:** Trilium Notes, SMART drive monitoring, Ollama (`qwen3:4b`), OpenClaw Telegram agent

## Commands

| Command | Description |
| :--- | :--- |
| `update` | `sudo nixos-rebuild switch` |
| `python-shell` | Python dev shell |
| `go-shell` | Go dev shell |
| `proxy_on` / `proxy_off` | Route the shell through `socks5h://127.0.0.1:10808` or stop |
| `ll` | `ls -l` |

## Notes

* **Proxy first:** start v2rayN before `opencode`, which refuses to run while `127.0.0.1:10808` is not listening.
* **Brave User-Agent:** put `BRAVE_USER_AGENT="..."` in `~/.config/brave-custom.env`.
* **OpenClaw:** `scripts/setup-openclaw.sh` creates all secrets and SSH keys under `/home/nix`. Add the `openclaw_github.pub` it prints as a deploy key on GitHub.
