# Omarchy on WSL with full GUI and Graphics

[![checks](https://github.com/sytelus/womarchy/actions/workflows/checks.yml/badge.svg)](https://github.com/sytelus/womarchy/actions/workflows/checks.yml)
[![release](https://img.shields.io/github/v/release/dungeonkim/womarchy)](https://github.com/dungeonkim/womarchy/releases/latest)
[![license](https://img.shields.io/github/license/sytelus/womarchy)](LICENSE)

**Your [Omarchy](https://omarchy.org) desktop on Windows 11, one command away.** It runs in
[WSL](https://learn.microsoft.com/windows/wsl/about), full screen on every monitor, on your GPU. No
dual boot, no reboot: type `omarchy` at any Windows prompt to get the desktop, and log out to get your
prompt back.

![Demo: typing omarchy in Windows Terminal opens the Omarchy desktop: fastfetch on an NVIDIA GPU, tiling windows with btop, Omarchy's menu, the theme gallery switching themes live, and OpenGL gears with a Vulkan cube running through Direct3D 12](docs/img/demo.gif)

## 이 포크에서 달라진 점

이 포크 소스에는 Omarchy 4.6.0 대상 WSL용 Hyprland와 Aquamarine 빌드가 포함되어 있습니다. 일반 설치는 아래 하이브리드 방식으로 원작자의 WSL 이미지를 사용합니다. `womarchy-wsl-display` 버전은 빌드 대상 Omarchy 안정판을 따릅니다. 포크 전용 Linux 패키지를 설치한 경우 PowerShell에서 `wsl -d Omarchy -- pacman -Q omarchy womarchy-wsl-display`로 버전을 확인할 수 있습니다. [안정판 빌드와 업데이트](docs/DEVELOPMENT.md#안정판-빌드와-업데이트)

Windows 뷰어는 창 크기에 맞춰 데스크톱 해상도를 바꾸고, 첫 설정이 끝나면 데스크톱을 엽니다. 공식 Omarchy 한글 입력 설정을 사용합니다. 오른쪽 Shift는 일반 Shift로 전달하고, Windows의 한국어 전환 키 이벤트를 Linux Hangul 키로 전달합니다.

일반 x64 설치는 **이 포크에서 빌드한 Windows 실행기**와 **원작자의 체크섬 검증된 WSL 이미지**를 조합합니다. 설치 후 Omarchy 공식 업데이트를 실행하고 한국어 입력을 설정합니다. 이 포크에서 별도로 개발한 Linux 패키지는 일반 설치에 포함되지 않습니다. [빌드 및 기존 WSL 업데이트 방법](docs/DEVELOPMENT.md#trying-a-change-quickly)

**Snapdragon 등 Windows 11 ARM64 PC**에서는 이 포크를 복제한 뒤 ARM64용 실행기와 WSL 이미지를 준비하고 `.\install.ps1`을 실행하세요. 설치기는 Windows CPU를 확인해 `out/arm64`의 파일을 선택합니다. Adreno에서 GPU 가속이 작동하는지는 설치 후 Mesa 렌더러 이름으로 확인할 수 있습니다. [ARM64 설치 및 Adreno 확인](docs/DEVELOPMENT.md#windows-arm64)

## Highlights

- 🖥️ **Every monitor, full screen.** Each monitor gets its native resolution and the scale Windows uses for it (mixed DPI is fine). Plug in or rearrange monitors while it runs. Tested on three 4K monitors.
- 🚀 **On your GPU.** Hyprland composites on your graphics card, and finished frames reach Windows through shared memory, without copies. OpenGL and Vulkan apps are GPU accelerated too.
- ⌨️ **One command in, log out to leave.** `omarchy` from any terminal, or **Omarchy** in the Start menu.
- 📋 **Clipboard both ways**, for text and images.
- 🔊 **Sound and microphone**, through WSL.
- 🛟 **Updates you can undo.** `omarchy update` runs Omarchy's own updater. A rollback point is recorded before every update, and `omarchy rollback` puts the previous versions back. womarchy's packages come from a signed repository.
- 💾 **Whole-distro backups** with `omarchy backup` and `omarchy restore`.
- 🧹 **Leaves Windows alone.** No custom kernel, no kernel modules, no global WSL settings. `omarchy uninstall` removes everything.

![Omarchy on three 4K monitors with mixed DPI, a GL and a Vulkan app running](docs/img/three-monitors.png)

## Install

**You need:** Windows 11 and a GPU driver with WSL support (any current NVIDIA, AMD or Intel driver).

Open **PowerShell** (no need to run it as administrator) and paste:

```powershell
irm https://raw.githubusercontent.com/dungeonkim/womarchy/main/install.ps1 | iex
```

**x64 (Intel/AMD) 테스트 설치:** [포크 릴리스](https://github.com/dungeonkim/womarchy/releases)의 `omarchy.exe` 및 `omarchy.exe.sha256`와 [원작자 v0.2.0 이미지](https://github.com/sytelus/womarchy/releases/tag/v0.2.0)의 `Omarchy.wsl` 및 SHA-256을 사용합니다. 실행기와 이미지의 체크섬을 확인하며 어느 하나가 준비되지 않았다면 WSL 설치/업데이트 전에 중단합니다.

설치기가 변경사항을 설명하고 확인을 받은 뒤:
1. 필요하면 WSL을 설치하거나 업데이트합니다.
2. 포크 실행기와 원작자 x64 이미지를 설치합니다 (약 1.7 GB 다운로드, 7 GB 디스크).
3. 처음 실행할 Linux 사용자 이름과 암호를 설정합니다.
4. 새 설치라면 `omarchy update`를 대화형으로 실행한 뒤 `omarchy setup input hangul`로 한글 입력을 설정합니다. 업데이트가 실패하면 한글 설정은 실행하지 않습니다. 한국어 입력 키 또는 Super+I로 전환하며, 오른쪽 Alt는 Windows 한국어 키보드가 Hangul 이벤트를 보낼 때 동작합니다.

이미 설치된 배포판은 실행기만 갱신하며, 데이터는 유지됩니다. 기존 배포판에도 업데이트/한글 설정을 실행하려면 이 스크립트를 내려받아 PowerShell에서 `& .\install.ps1 -PostSetup`을 실행하세요. 새 설치의 후처리를 생략하려면 `-SkipPostSetup`을 사용하세요.

**ARM64:** 원작자의 x64 이미지를 사용하지 않습니다. 별도 네이티브 이미지와 실행기를 준비해야 하며 [소스 빌드 안내](docs/DEVELOPMENT.md#windows-arm64)를 따르세요. 이 테스트 릴리스는 x64만 지원합니다.

## Use

| | |
|---|---|
| Start the desktop | **Omarchy** in the Start menu, or `omarchy` in a terminal |
| Back to Windows | Log out (Super+Escape opens the system menu), or **Ctrl+Alt+End** to minimise |
| 창 모드 ↔ 전체 화면 | **Super+Alt+Enter**로 전환합니다. `omarchy --windowed 1280x720`으로 창에서 시작할 수 있습니다. 창 테두리를 드래그하면 마우스를 놓을 때 Linux 해상도가 한 번 바뀝니다. 최대화와 복원도 지원합니다. |
| 한영 전환 | 설치 시 한국어 키보드(`kr`)를 선택하면 **오른쪽 Alt** 또는 **한/영**으로 전환합니다. |
| Windows ↔ Omarchy 복사·붙여넣기 | Windows에서는 **Ctrl+C / Ctrl+V**, Omarchy에서는 **Super+C / Super+V**를 사용합니다. 터미널에서는 **Ctrl+Shift+C / Ctrl+Shift+V**도 사용할 수 있습니다. |
| Omarchy's menu / keyboard shortcuts | Super+Space / Super+K |
| Update Omarchy | `omarchy update` (or "Update System" inside the desktop) |
| Undo the last update | `omarchy rollback` |
| Back up / restore everything | `omarchy backup` / `omarchy restore` |
| Check the installation | `omarchy status` |
| Remove everything | `omarchy uninstall` |

- Windows keeps **Win+L** and **Ctrl+Alt+Del** for itself, so Omarchy's shortcuts on those keys move to Super+Alt+L and Super+Ctrl+Alt+Backspace.
- To save download size, the image leaves out Omarchy's largest apps (LibreOffice, OBS, Kdenlive, ...). Install any of them from Omarchy's menu.

Problems? See [Troubleshooting](docs/TROUBLESHOOTING.md).

> [!WARNING]
> **Work in progress, and so far it "works on my machine".** It was developed and tested on one PC
> (Windows 11, NVIDIA RTX 5070, three 4K monitors). Expect rough edges elsewhere, and please
> [tell us](https://github.com/sytelus/womarchy/issues/new/choose) how it went.
> - **WSL gets upgraded.** womarchy needs WSL 3.0.1 or later, so the installer updates WSL (or installs it). Your other WSL distros keep their files, but WSL restarts and anything running in it stops. Windows asks for administrator permission and may need a restart.
> - Some Ubuntu distros then report a harmless `degraded` state; [here's the fix](docs/TROUBLESHOOTING.md#other-wsl-distros-after-the-wsl-update).
> - womarchy adds a WSL distro named "Omarchy", a Start menu entry and the `omarchy` command for your user. Nothing else on Windows changes.
>
> An unofficial project, not affiliated with Omarchy or Basecamp.

## How it works

```mermaid
flowchart LR
  subgraph wsl["WSL 2: Arch Linux + Omarchy"]
    apps["Apps<br/>(Wayland, X11, OpenGL, Vulkan)"] --> hypr["Hyprland<br/>+ a WSL display backend"]
  end
  hypr -- "renders with Mesa's Direct3D 12 driver" --> gpu[("Your GPU")]
  hypr -- "frames, through shared memory" --> exe["omarchy.exe<br/>a full-screen window per monitor"]
  exe -- "keyboard, mouse, clipboard, monitor changes" --> hypr
```

Hyprland normally needs display hardware, which WSL doesn't have. womarchy adds a display backend that
hands each finished frame to `omarchy.exe` on Windows through memory both sides can see, so nothing
is copied on the way. `omarchy.exe` shows each monitor's frames in a full-screen window and sends
keyboard, mouse and clipboard events back.

**Good to know:**
- **Chromium draws pages on the CPU.** Everyday browsing is fine, but 3D web pages (WebGL) need [a flag](docs/TROUBLESHOOTING.md#using-the-desktop).
- **Games:** OpenGL and Vulkan run through Direct3D 12, which suits apps and light 3D more than serious gaming.
- **Windows owns the hardware.** Wi-Fi, Bluetooth, power and the kernel are managed by Windows, so the matching Omarchy menu entries don't apply.

Want the details? Start with [the journey](docs/JOURNEY.md), the story of how this was built: the dead
ends, the bugs and how each was found. Then see [the architecture](docs/ARCHITECTURE.md).

## Documentation

| | |
|---|---|
| [Troubleshooting](docs/TROUBLESHOOTING.md) | Logs, common problems, updates and rollback, fixes for other distros after the WSL update, manual removal |
| [The journey](docs/JOURNEY.md) | How it was built: insights, bugs, how they were debugged and fixed |
| [Architecture](docs/ARCHITECTURE.md) | Components, session lifecycle, frames, input, DPI, updates, security model |
| [Development](docs/DEVELOPMENT.md) | Building, testing, CI, changing the protocol, releasing |
| [Patches](patches/README.md) and [upstreaming](docs/UPSTREAMING.md) | What we change in aquamarine, Hyprland and Mesa, and how it goes upstream |
| [Feasibility study](docs/FEASIBILITY.md), [plan](docs/PLAN.md), [work log](docs/WORKLOG.md), [install notes](docs/INSTALL-NOTES.md) | The research, the plan and its status, the full dated record, and the distilled install requirements |

## Contributing

**Issues are the way to contribute.** [Open an issue](https://github.com/sytelus/womarchy/issues/new/choose)
for bugs, ideas, or a test report from your machine (what worked is useful too). We don't accept pull
requests directly: if you have a fix, describe it in an issue, with a link to your branch if you like.
See [CONTRIBUTING.md](CONTRIBUTING.md). Security problems: [SECURITY.md](SECURITY.md).

## Thanks

womarchy stands on [Omarchy](https://github.com/omacom/omarchy), [Hyprland](https://hypr.land),
[Mesa](https://mesa3d.org) and [WSL](https://github.com/microsoft/WSL) with
[WSLg](https://github.com/microsoft/wslg). Our small patches to them are in [patches/](patches/).

## License

MIT (see [LICENSE](LICENSE)). The patches keep their upstream projects' licenses. Omarchy and the Arch
packages in the image are under their own licenses.
