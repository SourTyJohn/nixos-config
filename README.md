# SourTyJohn's nixos config

NixOS + Home Manager flake with KDE Plasma 6.

*Last updated: December 25, 2026*

## Screenshots

| VS Code | Firefox | Albert Launcher |
| :---: | :---: | :---: |
| ![Vscode](git-images/vscode.png "Vscode") | ![Firefox](git-images/firefox.png "Firefox") | ![Albert](git-images/albert.png "Albert") |

## Hosts

| Flake target | Laptop | GPU configuration |
| --- | --- | --- |
| `#default` (formerly `#amd`) | Thunderobot Range 17 G2A EVO · Ryzen 7 255, Radeon 780M, RTX 5050 | [Open NVIDIA kernel modules](modules/hardware/_ryzen7_rtx5050.nix) |
| `#legacy` (formerly `#default`) | Intel Core i5, GTX 1050 Ti | [NVIDIA 580 proprietary driver](modules/hardware/_i5_1050ti.nix) |

Only `#default` includes [Clevo Control Center and Clevo Keyboard](modules/hardware/clevo.nix).
`ccenterd` starts at boot. Launch `ccenter` for the GUI or run `ccenterctl status`
to check fan readings. Opening Fan Speed Setting for the first time writes a default fan curve.

## Install

```bash
git clone https://github.com/SourTyJohn/nixos-config ~/Documents/nix-config
cd ~/Documents/nix-config
```

Choose **one** host. Before switching, check `hosts/<host>/hardware-configuration.nix`
against the target machine. `#legacy` also uses [Disko](hosts/legacy/disk-cfg.nix)
with `/dev/sda` as the disk target. Verify the device before partitioning.

```bash
host=default  # Use legacy for the Intel laptop
sudo nixos-rebuild switch --flake ".#$host"
```

Both hosts share [one Home Manager profile](hosts/base_home.nix). Apply it as `nix`:

```bash
nix-shell -p home-manager --run "home-manager switch --flake .#nix"
```

The PRIME bus IDs are already set in the GPU modules linked above. To check them:

```bash
nix-shell -p pciutils --run "lspci -D -d ::03xx"
```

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
