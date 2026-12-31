# Workstation Setup (Ubuntu 26.04 LTS + Multi-Device)

Repositorio modular e idempotente para provisionar y mantener tu ecosistema de máquinas en **Ubuntu 26.04 LTS (`resolute`)**, con registro central de dispositivos ([devices.yaml](devices.yaml)), perfiles por equipo (`profiles/`) y herramientas de scaffolding y seguridad.

- **Objetivo de SO:** Ubuntu 26.04 LTS (`resolute`) con `sudo-rs`, `uutils coreutils` y GNOME 50 (Wayland).
- **Ecosistema documentado:** ver [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Perfiles disponibles

| Perfil | Equipo | Enfoque |
| --- | --- | --- |
| `lab1` | PC Razer / Home Server (`ezqdav`, Ryzen 7 5700, 32 GiB, RTX 4060 Ti 16 GB) | Docker, NVIDIA GPU, ML, Tailscale, backups, hardening, Antigravity |
| `dell` | Dell Latitude 3410 (`dell`, i3-10110U, 16 GiB, Intel UHD) | GNOME 50 + Unite (estilo macOS), PlemolJP Console NF, Antigravity, Tailscale, Steam |

## Uso rápido

```bash
# Notebook Dell
./bootstrap.sh --profile dell

# Home Server lab1
./bootstrap.sh --profile lab1

# Override puntual de cualquier módulo
INSTALL_DOCKER=1 ./bootstrap.sh --profile dell
```

## Verificación

```bash
./scripts/verify_workstation.sh --profile dell
./scripts/verify_workstation.sh --profile lab1
```

## Modo de trabajo e inventario

`HOY.md` es una hoja de enfoque diaria: un resultado, una siguiente acción y
bloques cortos de trabajo. Mantén el objetivo concreto y evita instalar o
reconfigurar herramientas durante el bloque de concentración.

Genera un inventario local de paquetes, procesos, servicios y herramientas de
trabajo con:

```bash
./scripts/workday_inventory.sh
```

El reporte se guarda por defecto en
`~/.local/state/workstation-setup/inventory/`. El script no instala ni detiene
nada; no incluye argumentos de línea de comandos de los procesos. Para elegir
otra ruta, usa `--output <archivo>`.

## Recomendación de uso

Deja la Dell como terminal liviana para planificar, escribir y estudiar; deriva
Docker, GPU/ML, compilaciones y trabajos largos a `lab1`. Conéctate con
`ssh lab1` en la LAN o `ssh lab1-ts` por Tailscale. Usa tmux para que los
procesos remotos sobrevivan a desconexiones, y Sunshine/Moonlight solo si
necesitas una aplicación gráfica remota. El flujo paso a paso está en
[docs/WORKFLOW.md](docs/WORKFLOW.md).

## Estructura principal

```text
workstation_setup/
├── bootstrap.sh                 # Orquestador con soporte --profile
├── HOY.md                       # Enfoque diario para producto y estudio
├── devices.yaml                 # Registro central de dispositivos (sin secretos)
├── profiles/
│   ├── dell.env
│   └── lab1.env
├── docs/
│   ├── ARCHITECTURE.md          # Topología Tailscale y política de aislamiento
│   └── WORKFLOW.md              # Flujo diario Dell -> lab1
├── modules/
│   ├── base.sh                  # Herramientas base + CLI en Rust (rg, fd, bat)
│   ├── shell.sh                 # tmux + direnv
│   ├── git.sh                   # Git + SSH aliases (GitHub + lab1/lab1-ts)
│   ├── dotfiles.sh              # chezmoi
│   ├── python.sh                # pyenv + pipx + poetry (PEP-668)
│   ├── node.sh                  # nvm + Node LTS
│   ├── docker.sh                # Docker Engine + Compose
│   ├── gpu.sh                   # NVIDIA + Container Toolkit (con guarda de hardware)
│   ├── secrets.sh               # sops + age + gitleaks
│   ├── hardening.sh             # ufw + fail2ban + unattended-upgrades
│   ├── backup.sh                # restic scaffold
│   ├── monitoring.sh            # healthcheck local
│   ├── tailscale.sh             # Tailscale mesh VPN
│   ├── antigravity.sh           # Google Antigravity APT + agy CLI + inotify + settings.json
│   ├── desktop_gnome.sh         # PlemolJP NF + Unite + Blur My Shell + Just Perfection + Ptyxis
│   ├── gaming.sh                # i386 + Mesa/Vulkan + Steam (.deb oficial)
│   └── sunshine.sh              # Sunshine host (NVENC/HEVC/AV1) + fix idle/DPMS para lab1
├── scripts/
│   ├── workday_inventory.sh
│   ├── verify_workstation.sh
│   ├── install-dev-hooks.sh
│   ├── new_project.sh
│   └── disaster_recover.sh
├── skills/
│   └── workstation-context/     # Skill para que cada IA identifique el equipo y mantenga integridad
├── templates/
└── tools/wscli/
```

## Skill de contexto para IA (`workstation-context`)

El módulo `modules/antigravity.sh` enlaza automáticamente `skills/workstation-context` en `~/.agents/skills/workstation-context`. Así cualquier IA que opere en `dell` o `lab1` identifica en qué máquina está, qué recursos tiene y respeta la integridad de `devices.yaml` y la política de aislamiento de `pc-trabajo`.

## Quality Gates
```bash
bash -n bootstrap.sh modules/*.sh scripts/*.sh
shellcheck bootstrap.sh modules/*.sh scripts/verify_workstation.sh
```
