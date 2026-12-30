# Arquitectura del Ecosistema (`workstation_setup` v2 — Ubuntu 26.04 LTS)

Este repositorio centraliza el registro de dispositivos ([devices.yaml](../devices.yaml)), los perfiles de máquina (`profiles/`) y los módulos idempotentes (`modules/`) para **Ubuntu 26.04 LTS (`resolute`)**.

## Topología de Red y Dispositivos

```mermaid
flowchart LR
    subgraph Tailnet["Red Privada (Tailscale Mesh)"]
        LAB1["lab1 (ezqdav)\nRyzen 7 5700 • 32 GiB • RTX 4060 Ti 16 GB\nUbuntu 26.04.1 • Docker • ML • SSH"]
        DELL["dell\nLatitude 3410 • i3-10110U • 16 GiB\nUbuntu 26.04.1 • GNOME 50 • Unite • Antigravity"]
        IPHONE["iphone171\niOS • Cliente móvil"]
        TABLET["tablet-lenovo (pendiente)\nAndroid • Cliente liviano"]
        GF["pc-novia (michvic2024, pendiente)\nWindows • ACL selectiva"]
    end

    WORK["pc-trabajo (pendiente)\nWindows 11 corporativa hiper restringida\nAislamiento estricto"]

    DELL <-->|"LAN / Tailscale SSH"| LAB1
    IPHONE <-->|"Tailscale / Remote Control"| LAB1
    TABLET -.->|"Pendiente"| LAB1
    GF -.->|"Solo servicios autorizados"| LAB1
    WORK -.-x|"Sin Tailnet ni llaves personales"| Tailnet
```

## Política de Dispositivos

| ID | Estado | Rol | SO | Perfil |
| --- | --- | --- | --- | --- |
| `lab1` | `active` | Home server / ML workstation | Ubuntu 26.04.1 LTS | `profiles/lab1.env` |
| `dell` | `active` | Notebook portátil / terminal | Ubuntu 26.04.1 LTS (GNOME 50 Wayland) | `profiles/dell.env` |
| `iphone` | `active` | Cliente móvil | iOS | — |
| `tablet-lenovo` | `pending` | Tablet cliente | Android | — |
| `pc-novia` | `pending` | Cliente hogar compartido | Windows | — |
| `pc-trabajo` | `pending` | Corporativa hiper restringida | Windows 11 | — (aislamiento estricto) |

## Notas de Seguridad
- **`devices.yaml`** no contiene correos electrónicos, contraseñas, tokens ni llaves privadas (compatible con `gitleaks`).
- **`pc-trabajo`** permanece completamente fuera de la tailnet personal y nunca recibe llaves SSH ni secretos personales.
- El acceso remoto hacia **`lab1`** funciona por LAN (`ssh lab1`) y por Tailscale (`ssh lab1-ts`).
- Streaming gráfico **`lab1` (Sunshine NVENC/HEVC/AV1)** ↔ **`dell` (Moonlight Flatpak)** disponible por LAN (`192.168.1.7:47989`) y Tailscale (`100.97.238.5:47989`). En `lab1` se mantiene `idle-delay = 0` y `lock-enabled = false` para evitar cortes de captura DRM KMS.

## Contexto Compartido para Agentes IA
- La skill [workstation-context](../skills/workstation-context/SKILL.md) se enlaza en `~/.agents/skills/workstation-context` mediante `modules/antigravity.sh`.
- Permite que cualquier IA que inicie sesión en `dell` o `lab1` identifique el host actual, consulte [devices.yaml](../devices.yaml), envíe cargas Docker/GPU pesadas a `lab1` y mantenga los cambios sincronizados dentro de `workstation_setup`.
