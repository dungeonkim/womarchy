# Development

How to build, change and test womarchy. Read [ARCHITECTURE.md](ARCHITECTURE.md) first for the big
picture.

## Repository layout

| Path | Contents |
|---|---|
| [install.ps1](../install.ps1) | The one-step installer for users (WSL check/update, download, `omarchy install`). |
| [windows/omarchy](../windows/omarchy) | `omarchy.exe` (Rust): viewer, launcher, installer. |
| [protocol/wdp.h](../protocol/wdp.h) | The display protocol between the compositor and the viewer: the reference for both sides. |
| [patches/](../patches/README.md) | Our patches to aquamarine, Hyprland and Mesa, plus the pinned versions. |
| [linux/packages](../linux/packages) | PKGBUILDs for the `[womarchy]` pacman repo (same package names as Arch, so they replace Arch's), and `womarchy-session`. |
| [linux/overlay](../linux/overlay), [linux/image](../linux/image/README.md) | The Omarchy WSL overlay and the `.wsl` image builder. |
| [lab/](../lab) | Experiments, benchmarks and end-to-end tests. |
| [tools/](../tools) | Developer helpers (`setup-src.sh`). |
| `src/`, `out/` | Not committed: the upstream forks, and build outputs (`out/repo`, images). |

## Prerequisites

- Windows 11 with WSL 3.0.1 or newer and a GPU driver with WSL support.
- [Rust](https://rustup.rs) (stable, MSVC toolchain) for `omarchy.exe`.
- An Arch Linux WSL distro for building packages and images. [linux/image/README.md](../linux/image/README.md) shows how to create it (`setup-build-distro.sh`).
- For testing, an installed Omarchy distro. Name test distros `omarchy-test*` and remove them when you're done.

## Building

**omarchy.exe**
```
cd windows/omarchy
cargo build --release                 # target/release/omarchy.exe
cargo test --release                  # protocol parsing and monitor-id unit tests
cargo clippy --release --all-targets -- -D warnings   # must stay clean
```

**Packages** (inside the Arch build distro, as a user with sudo; Mesa and Hyprland take a while and run under `nice`):
```
bash linux/packages/build-all.sh
```
- `build-all.sh` writes `out/repo` (repo name `womarchy`) and installs what it built into the build distro.
- `womarchy-session` needs no fork: edit it in place and bump `pkgrel` in its PKGBUILD.

**Image** (needs `out/repo`):
```
wsl -d <build distro> -u root -e bash -c "LITE=1 bash <repo>/linux/image/build-image.sh"
```
The lite image leaves out Omarchy's large preinstalled apps (LibreOffice, OBS, ...) so that it fits in a GitHub release asset (2 GB limit).

## Trying a change quickly

### Windows ARM64

집 PC에 필요한 파일은 `out/arm64/omarchy-arm64.exe`와 `out/arm64/Omarchy-arm64.wsl`입니다. 현재 포크의 릴리스에는 완성된 ARM64 이미지가 없습니다. 다음 절차는 Windows 11 ARM64와 네이티브 Arch Linux ARM 빌드 배포판을 사용합니다. 아래 PowerShell 명령은 모두 포크를 복제한 폴더에서 실행합니다.

**1. Windows 실행기 준비.** ARM64용 Visual Studio C++ Build Tools와 Rust를 설치한 PowerShell에서 실행합니다. 이 포크의 GitHub Actions에서 성공한 `checks` 실행의 `omarchy-arm64` 아티팩트를 내려받아 같은 폴더에 풀어도 됩니다.

```powershell
rustup target add aarch64-pc-windows-msvc
cargo build --release --locked --manifest-path windows/omarchy/Cargo.toml --target aarch64-pc-windows-msvc
New-Item -ItemType Directory -Force out/arm64 | Out-Null
Copy-Item windows/omarchy/target/aarch64-pc-windows-msvc/release/omarchy.exe out/arm64/omarchy-arm64.exe
```

**2. 빌드 전용 WSL 준비.** 이미 Arch Linux ARM 빌드 배포판이 있다면 다음 단계로 갑니다. Docker에서 Linux 컨테이너를 실행할 수 있다면 Omarchy가 ARM 미러 검사에 사용하는 Arch Linux ARM 컨테이너로 빌드 배포판을 만들 수 있습니다. 디스크 경로는 여유 공간이 있는 위치로 지정하세요.

```powershell
$container = docker create --platform linux/arm64 menci/archlinuxarm@sha256:3e1074c407fc1a57c2a2117af6920c96a7cc906fa6f1f2da8a4a7fd3aa2c2f4e /bin/bash
docker export -o "$env:TEMP\womarchy-builder-arm64.tar" $container
wsl --import womarchy-build-arm64 "$env:LOCALAPPDATA\womarchy-build-arm64" "$env:TEMP\womarchy-builder-arm64.tar" --version 2
docker rm $container
```

**3. WSL 이미지 빌드 및 설치.** 첫 명령의 예상 출력은 `aarch64`입니다. 설정 스크립트는 빌드 배포판의 pacman 저장소를 Omarchy의 ARM stable 스냅샷으로 바꿉니다. 패키지 컴파일과 이미지 압축에는 시간이 걸립니다.

```powershell
wsl -d womarchy-build-arm64 --exec uname -m
wsl -d womarchy-build-arm64 -u root --cd "$PWD" --exec bash linux/image/setup-build-distro.sh
wsl -d womarchy-build-arm64 -u builder --cd "$PWD" --exec bash linux/image/build-arm64-local.sh
.\install.ps1
```

빌더는 이 이미지 전용 키로 WSL 패키지와 저장소 DB에 서명합니다. 이미지에는 공개키와 ARM64 패키지 저장소가 들어갑니다. Omarchy와 Arch Linux ARM 패키지는 ARM stable 미러에서 업데이트됩니다. WSL용 Mesa 등을 갱신하려면 해당 패키지도 다시 빌드해야 합니다.

**4. Adreno 확인.** PowerShell에서 아래 명령을 실행합니다. 첫 줄은 WSL 커널의 GPU 장치 노출을, 둘째 줄은 Mesa가 선택한 실제 렌더러를 확인합니다. `D3D12`와 `Adreno`가 함께 표시되는지 보세요. `llvmpipe`는 CPU 렌더링을 뜻합니다. 마지막으로 창에서 한글 입력, 클립보드, 창 크기 변경을 시험하세요.

```powershell
wsl -d Omarchy --exec ls -l /dev/dxg
wsl -d Omarchy --exec env GALLIUM_DRIVER=d3d12 eglinfo -B | Select-String 'renderer|device'
omarchy --windowed 1280x720
```

### 안정판 빌드와 업데이트

전용 Arch 빌드 환경에서 다음 명령으로 현재 CPU의 Omarchy 안정판에 맞는 디스플레이 패키지를 만듭니다.

```bash
bash linux/packages/build-all.sh aquamarine hyprland womarchy-wsl-display womarchy-session
```

빌드는 Omarchy의 공식 `omarchy.db`에서 Hyprland와 Aquamarine의 버전 및 패키지 리비전을 확인합니다. 두 값이 검증된 조합이면 `womarchy-wsl-display`에 해당 Omarchy 버전을 부여합니다. 배포용 이미지에는 같은 버전의 Omarchy와 디스플레이 패키지가 들어갑니다. 소스나 리비전이 변경되면 빌드가 중단된 패키지의 공식 레시피와 WSL 패치를 `linux/packages/omarchy/`에서 갱신해야 합니다. 기존 `patches/`의 Hyprland와 Aquamarine 시리즈는 4.5 기준입니다.

GitHub Actions의 **packages**는 예약 실행이 켜진 저장소에서 새 x86_64 안정판의 패키지를 빌드해 실행 결과의 아티팩트로 보관합니다. 수동 실행에서는 `packages`에 위 네 패키지 이름을 넣고 `publish`를 끄면 빌드만 시험할 수 있습니다. Windows 창에서 화면 출력을 확인한 뒤, 해당 저장소의 서명 키를 갖춘 관리자가 게시하면 그 피드를 사용하는 PC는 `omarchy update`로 받습니다. 기존 설치도 `womarchy-session` 업데이트 시 버전 패키지를 함께 받습니다. ARM64는 ARM64 빌드 환경에서 같은 버전 검사를 거칩니다.

### 기존 WSL을 로컬 빌드로 4.5에 올리기

4.0.4에서 4.5로 업데이트할 때는 WSL용 Mesa와 LLVM이 같은 pacman 트랜잭션에서 교체되어야 합니다. 서명된 정식 저장소에 새 패키지가 올라간 뒤에는 Windows에서 `omarchy update`를 실행하면 됩니다. 공개 전의 빌드를 시험하려면 다음 절차로 해당 배포판 전용 저장소를 준비합니다.

Omarchy의 WSL 셸에서 이 체크아웃의 루트로 이동하세요. 아래 명령은 `out/packages`에 직접 빌드한 Mesa 계열 패키지, `womarchy-compat`, `womarchy-session`이 들어 있다고 가정합니다. 기존 설치를 통째로 백업하려면 먼저 Windows에서 `omarchy backup`을 실행합니다.

```bash
sudo bash -s -- "$PWD/out/packages" <<'SH'
set -euo pipefail
stage=$(mktemp -d /var/lib/womarchy/local-update-XXXXXX)
chmod 0755 "$stage"
cp -a /var/lib/womarchy/repo/. "$stage/"
cd "$stage"
export GNUPGHOME=/etc/pacman.d/gnupg
packages=()
for path in "$1"/*.pkg.tar.zst; do
  name=${path##*/}
  install -m 0644 "$path" "$name"
  gpg --batch --yes --detach-sign "$name"
  packages+=("$name")
done
repo-add --sign womarchy.db.tar.gz "${packages[@]}"
previous=$(sed -n 's/^WOMARCHY_REPO_URL=//p' /etc/womarchy/config | tail -1)
printf 'Previous feed: %s\n' "$previous"
WOMARCHY_REPO_URL="file://$stage" womarchy-apply-system --reassert
pacman -Syy
pacman-key --verify /var/lib/pacman/sync/womarchy.db.sig /var/lib/pacman/sync/womarchy.db
SH
```

Windows 터미널에서 `omarchy update`를 실행한 뒤 WSL에서 `pacman -Q omarchy mesa llvm-libs`로 버전을 확인합니다. 업데이트가 끝나면 아래 명령의 URL을 위에서 출력한 기존 주소로 지정해 다음 업데이트도 받을 수 있게 합니다. Windows 뷰어는 이 체크아웃에서 빌드한 `windows/omarchy/target/release/omarchy.exe`로 실행합니다.

```bash
sudo WOMARCHY_REPO_URL=https://github.com/sytelus/womarchy/releases/download/packages womarchy-apply-system --reassert
sudo pacman -Syy
sudo pacman-key --verify /var/lib/pacman/sync/womarchy.db.sig /var/lib/pacman/sync/womarchy.db
```

### Testing individual packages

Install the new packages into a test distro, then start it with the dev build:
```
wsl -d omarchy-test -u root -- pacman -U --noconfirm /mnt/<repo>/out/repo/<package>.pkg.tar.zst
windows\omarchy\target\release\omarchy.exe --distro omarchy-test --windowed 1600x900 --stats
```
- `--windowed WxH [--monitors N] [--scale S]` runs in windows instead of full screen; `--monitors 3` simulates three monitors.
- `--session PATH` runs another session script (e.g. the repo's copy of `womarchy-session`).
- `--input-script FILE` drives the session (keys, typing, pointer, screenshots; see `windows/omarchy/src/script.rs`).
- `--dump-frame FILE --dump-after FRAMES` saves what the first output shows.

## Tests

End-to-end tests run from Windows (PowerShell) against an installed distro (`-Distro omarchy-test`):

| Test | Checks |
|---|---|
| `lab/viewer-test.ps1` | Start, connect, frames, clean exit with the session's exit code; dumps the final frame. `-EndBy kill` ends it from the Linux side. |
| `lab/clipboard-test.ps1` | Text both ways, at connect and live, including line endings. |
| `lab/gpu-clients-test.ps1` | A GL (es2gears) and a Vulkan (vkcube) client render on the GPU inside the session. |
| `lab/display-change-test.ps1` | Live monitor add/remove/resize with fake monitors; outputs and monitor rules follow. |
| `lab/fullscreen-test.ps1` | The real thing on your monitors (takes over the screens for ~1.5 min): apps on each monitor, DPI, a Windows-side screen capture, frame rates and the viewer's CPU time. |
| `lab/installer-test.ps1` | `omarchy install`/`uninstall` on a throwaway distro. |
| `linux/image/test-image.ps1` | Installs a freshly built image as a throwaway distro and checks the system and user setup. |

Benchmarks behind design decisions (for example `bench-upload.c` for the Mesa upload-heap patch, `bench-dax-alloc.c` for shm buffer allocation) are listed in [lab/README.md](../lab/README.md). Their results are in [WORKLOG.md](WORKLOG.md).

## Changing the protocol

[protocol/wdp.h](../protocol/wdp.h) is the specification. A change touches all of these:
- `wdp.h` itself (bump `WDP_VERSION` for incompatible changes);
- its copy in the aquamarine backend (`src/backend/wsl/wdp.h`);
- `windows/omarchy/src/wdp.rs`;
- for the clipboard, `linux/packages/womarchy-session/womarchy-clipd`.

The viewer and the compositor refuse to talk across versions, so release them together. Adding a message type doesn't need a version bump: receivers skip types they don't know (that's how `CLIP_IMAGE` was added). Clipboard-only additions can wait for the next aquamarine change to reach its copy of the header, since aquamarine doesn't use them.

## Rules for working on a shared machine

WSL distros share one VM, kernel and memory. A mistake in a test distro can affect the user's other distros, so:
- Never write to paths the VM shares between distros: `/usr/lib/modules`, `/mnt/wslg`, `/usr/lib/wsl`, WSLg's `/tmp/.X11-unix`.
- No kernel modules, and no changes to `%UserProfile%\.wslconfig` or `.wslgconfig`.
- Install images only with `wsl --install --from-file`. A named `wsl --install <distro>` can trigger DISM to change Windows features.
- Avoid `wsl --shutdown`: it stops every distro. Use `wsl --terminate <distro>`.
- Build under `nice`, and stop build/test distros when done.

## Continuous integration

All of it runs on GitHub's free runners for public repositories; nothing runs on your machine.

| Workflow | When | What |
|---|---|---|
| [checks](../.github/workflows/checks.yml) | Every push and pull request | `omarchy.exe` build, unit tests and clippy; shellcheck and `bash -n`; Python and PowerShell parse checks; docs links ([tools/check-links.py](../tools/check-links.py)); secrets and personal paths ([tools/check-secrets.py](../tools/check-secrets.py)). A few minutes. |
| [packages](../.github/workflows/packages.yml) | On demand (Actions → packages → Run workflow) | Builds the listed packages in an Arch container on Omarchy's package snapshot. Then **waits for a maintainer's approval** before signing and publishing them to the `packages` release (the signed `[womarchy]` repository). |
| [snapshot watch](../.github/workflows/snapshot-watch.yml) | Daily | If Omarchy's snapshot moved: checks our packages still install and link on it, and opens or closes a `rebuild-needed` issue. Under a minute when nothing changed. |

The signing key exists only as the `womarchy-repo` environment's secret. That environment only runs on `main` and requires a reviewer's approval.

## Releasing

1. Change the code and push; `checks` must pass.
2. Rebuild packages whose sources changed: run the **packages** workflow with their names (e.g. `womarchy-session womarchy-compat`), then approve its publish step. Installed systems pick them up with their next `omarchy update`.
3. For a new image (when the overlay or the first-run experience changed):
   - fetch the signed repository: `linux/packages/fetch-signed-db.sh --fetch-packages --prune`;
   - build the lite image ([linux/image/README.md](../linux/image/README.md)) and test it with `linux/image/test-image.ps1`.
4. Set the new version in [windows/omarchy/Cargo.toml](../windows/omarchy/Cargo.toml) (`omarchy --version` and `omarchy status` print it), build `omarchy.exe`, then create a GitHub release with:
   - `Omarchy.wsl` (the lite image), `omarchy.exe`, and a `.sha256` file for each (`sha256sum` format; the installers check them);
   - a copy of [install.ps1](../install.ps1).

   Release asset names must not contain `:`; `build-all.sh` already renames packages that would.
5. Add a [CHANGELOG.md](../CHANGELOG.md) entry, update the status in [PLAN.md](PLAN.md), and add a [WORKLOG.md](WORKLOG.md) entry.

The old `repo` release is the frozen, unsigned repository of v0.1.0. It only exists so those installs can move to the signed one: it holds just the `womarchy-compat`, `womarchy-keyring` and `womarchy-session` builds that make the move. Never add signatures to it (a v0.1.0 install has no key, so its pacman would refuse the database), and don't publish other updates there.
