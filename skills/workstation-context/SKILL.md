---
name: workstation-context
description: >-
  Identifies which machine in the user's personal fleet the agent is currently
  running on (lab1, dell, etc.), loads its hardware/OS/role capabilities from
  workstation_setup/devices.yaml, and enforces cross-environment integrity,
  Tailscale/SSH routing, and corporate isolation rules. Use whenever inspecting
  the host environment, running system/infra/Docker/GPU commands, working across
  machines (lab1/dell), or changing workstation configuration.
---

# Workstation Fleet Context & Integrity

This skill keeps AI agents seamless and consistent across every machine in the
user's personal **Ubuntu 26.04 LTS (`resolute`)** ecosystem.

## 1. Self-Identification (Run First)

Before assuming hardware, GPU, Docker, or desktop capabilities, identify the
current host and match it against `workstation_setup/devices.yaml`:

```bash
hostname
lsb_release -ds 2>/dev/null || grep PRETTY_NAME /etc/os-release
tailscale ip -4 2>/dev/null || true
```

Primary source of truth:
- Repo path (default): `~/projects/workstation_setup`
- Device registry: `devices.yaml`
- Machine profiles: `profiles/lab1.env`, `profiles/dell.env`
- Architecture doc: `docs/ARCHITECTURE.md`

## 2. Fleet Summary

| ID | Status | Role | Hardware / OS | Network |
| --- | --- | --- | --- | --- |
| `lab1` | `active` | Home server / ML & Docker workstation | Ryzen 7 5700 (16 threads), 32 GiB RAM, RTX 4060 Ti 16 GB, Ubuntu 26.04.1 LTS | LAN `192.168.1.7` (`ssh lab1`) · Tailscale `ezqdav` / `100.97.238.5` (`ssh lab1-ts`) |
| `dell` | `active` | Portable workstation / terminal | Dell Latitude 3410, i3-10110U (4 threads), 16 GiB RAM, Intel UHD, Ubuntu 26.04.1 LTS (GNOME 50 Wayland) | Tailscale `dell` / `100.84.101.76` |
| `iphone` | `active` | Mobile client | iOS | Tailscale `iphone171` / `100.65.78.62` |
| `tablet-lenovo` | `pending` | Tablet client | Android | Pending Tailscale link |
| `pc-novia` | `pending` | Shared home client | Windows | Tailscale `michvic2024` / `100.126.219.1` (ACLs pending) |
| `pc-trabajo` | `pending` | Corporate restricted (`isolation: strict`) | Windows 11 | **Never** join personal tailnet or store personal SSH keys |

## 3. Cross-Environment Integrity Rules

1. **Single source of truth:** All repeatable machine setup, GNOME tweaks,
   Tailscale config, and tooling changes belong in `workstation_setup`
   (`devices.yaml`, `profiles/*.env`, `modules/*.sh`). Avoid leaving ad-hoc
   setup scripts in `$HOME`.
2. **Keep `devices.yaml` secret-free:** Never commit emails, passwords, API
   tokens, or private keys (`gitleaks` is enforced in this repo).
3. **Route workloads to the right machine:**
   - Run heavy **Docker**, **GPU/CUDA**, **ML**, **n8n**, **ChromaDB**, or
     long-running services on **`lab1`** (`ssh lab1` on LAN, `ssh lab1-ts` over
     Tailscale). **Sunshine** (`NVENC/HEVC/AV1`) runs on `lab1` for **Moonlight**
     streaming from `dell` (`192.168.1.7:47989` LAN / `100.97.238.5:47989` Tailscale)
     with GNOME `idle-delay=0` and `lock-enabled=false`.
   - Keep **`dell`** lightweight: IDE, CLI, GNOME 50 + **Unite** (macOS-style
     integrated top bar, `Tiling Assistant` `Super + arrows`, **Ptyxis** as the
     single native terminal), `PlemolJP Console NF`, Steam `.deb` + Intel Vulkan.
4. **Update the registry on drift:** When OS, kernel, hardware, services, or
   pending devices change, update `devices.yaml` and verify with:
   ```bash
   cd ~/projects/workstation_setup
   ./scripts/verify_workstation.sh
   ```
5. **Conventional Commits:** Commit all `workstation_setup` changes using
   Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`).
6. **Strict corporate isolation:** Never bridge `pc-trabajo` into the personal
   tailnet or copy personal credentials/keys onto it.
