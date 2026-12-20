# marsderp apps for Windows

Apps in this bucket install through [Scoop](https://scoop.sh). They need 64-bit Windows 10 or 11.

| App | What it is | Install |
| --- | --- | --- |
| [Nidi](https://github.com/marsderp/packages/tree/main/nidi) | Chat, mail and AI services in one window | `scoop install marsderp/nidi` |
| [D4 DPS](https://github.com/marsderp/packages/tree/main/d4dps) | Screen-only Diablo IV DPS meter with an in-game overlay | `scoop install marsderp/d4dps` |

The installers come from the releases of [marsderp/packages](https://github.com/marsderp/packages).

# Nidi

What it does and screenshots: [Nidi](https://github.com/marsderp/packages/tree/main/nidi).

## Before you start

You need Scoop. If `scoop --version` in PowerShell gives an error, install Scoop first. Open PowerShell (not as administrator) and run:

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
```

Scoop also needs git to add a bucket:

```powershell
scoop install git
```

## Install

```powershell
scoop bucket add marsderp https://github.com/marsderp/scoop-bucket
scoop install marsderp/nidi
```

Windows asks once for administrator permission, because Nidi installs into Program Files with its normal installer. Then open Nidi from the Start menu.

You don't need `scoop hold`. Nidi updates itself, and when it is already on the newest version, `scoop update` skips the installer and only records the version.

## Updates

Nidi updates itself. When a new version is out, an arrow button appears in the sidebar. Click it, then Install, and Nidi restarts on the new version.

If you update with `scoop update nidi` while Nidi is open, Scoop asks Nidi to quit first (Nidi 0.16.0 or later), so services such as Discord keep their logins.

## Uninstall

Remove the app but keep your services, logins and settings:

```powershell
scoop uninstall nidi
```

Windows asks for administrator permission again. To also remove all of Nidi's data (logins, settings, caches), run this after uninstalling:

```powershell
Remove-Item -Recurse -Force "$env:APPDATA\com.marsderp.nidi", "$env:LOCALAPPDATA\com.marsderp.nidi" -ErrorAction SilentlyContinue
```

To also remove this bucket from Scoop:

```powershell
scoop bucket rm marsderp
```

## If Windows shows a warning

Installing through Scoop normally shows no SmartScreen warning. If you see "Windows protected your PC", click More info, then Run anyway.

# D4 DPS

What it does and screenshots: [D4 DPS](https://github.com/marsderp/packages/tree/main/d4dps). Run Diablo IV in borderless windowed mode so the overlay can show.

Add the bucket as shown for Nidi above (skip it if you already did), then:

```powershell
scoop install marsderp/d4dps
```

D4 DPS is portable, so there is no installer and no administrator prompt. Open it from the Start menu (Scoop Apps) or run `d4dps`. F9 shows or hides its window.

It updates itself. `scoop update d4dps` works too. Remove with `scoop uninstall d4dps`; add `-p` to also remove its sessions and settings.

Without Scoop, download `D4DPS_<version>_x64_portable.exe` from [Releases](https://github.com/marsderp/packages/releases?q=d4dps) and run it from any folder. It keeps its data in a `data` folder next to it.
