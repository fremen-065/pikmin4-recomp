# Pikmin 4 Recomp

> [!WARNING]
> **Alpha build.** This project is under active development. Bugs, visual imperfections and performance issues are
> expected at this stage, and behavior may change between builds.

An unofficial static recompilation of **Pikmin 4** (Nintendo Switch, title ID `0100B7C00933A000`) into a native
Windows x86-64 program, with a 60 fps mode and adjustable internal resolution.

The game's ARM64 code is translated to C once and compiled for your PC. The game's data (models, textures, audio) is
read as-is from your own dump. Built on **SwitchRecomp by MZ Labs** (see [NOTICE.md](NOTICE.md)).

> Status: plays from the title screen into the main game at 30 fps, with 60 fps in calm scenes and 40 to 58 fps in busy ones. See [docs/PLAN.md](docs/PLAN.md).

## Rules: no Nintendo code, assets or keys in this repository

This is not negotiable, for every commit, branch, issue and PR:

1. **Never commit** game dumps or containers (`.nsp .xci .nca .nso .nro .npdm`), extracted `exefs/` or `romfs/`,
   `prod.keys`, `title.keys`, tickets, or anything the recompiler generates from the game (`generated/`, `build/`,
   `*_code.dll`). These are all in `.gitignore`.
2. **Never paste** disassembly or decompiled game code longer than a few instructions into commits, issues or docs.
   Patches name an address and the new value; they do not copy the original code.
3. **Never upload** your dump or keys anywhere, including to Claude. Everything game-derived stays on your own PC.
4. Run `sh scripts/install-hooks.sh` after cloning. The pre-commit hook and the CI job
   (`scripts/check_no_game_files.py`) block dump formats, Switch file magics, key material and large binaries.

You need your own legally obtained copy of Pikmin 4 and the keys from your own console. This project does not explain
how to obtain either.

## Layout

| Path | What |
| --- | --- |
| `external/SwitchRECOMP/` | The recompiler and runtime (git submodule, AGPL-3.0) |
| `game/` | Your extracted dump: `exefs/` and `romfs/` (ignored) |
| `build/` | Recompiled output: `Pikmin4.exe`, `Pikmin4_code.dll` (ignored) |
| `patches/` | Our hooks: 60 fps, resolution, fixes |
| `config/pikmin4.ini` | Default runtime options |
| `scripts/` | Extract, build and the no-game-files guard |
| `docs/PLAN.md` | The roadmap |

## Building it on your own PC

Anyone with their own copy of Pikmin 4 can build it with these steps. The build happens on your PC, from your dump.
This repository holds only our code and patches, and **compiled builds must never be shared**: `Pikmin4_code.dll`
is the game's own code translated, so it belongs to Nintendo.

### What you need

- **Windows 10 or 11, 64-bit**, with about **60 GB free** (the game data is about 11 GB, and the recompiler's C output
  and build are about 3 GB more).
- **A GPU with Vulkan 1.3**: any recent NVIDIA, AMD or Intel card, with an up-to-date driver.
- **Your own Pikmin 4 dump, version 1.0.0** (title ID `0100B7C00933A000`), as an NSP or XCI, plus `prod.keys` from
  the same console. Patches target 1.0.0 only. This project does not explain how to get either.
- **Git for Windows**: <https://git-scm.com/download/win>. Its `bash.exe` is also used to build the VP9 movie decoder.
- **Python 3.10 or newer** on `PATH`: <https://www.python.org/downloads/>.
- **WinLibs GCC (UCRT, x86_64, POSIX threads)**: <https://winlibs.com/>. Unzip it to e.g. `C:\WinLibs` and add
  `C:\WinLibs\mingw64\bin` to `PATH`. It also brings the `cmake`, `ninja`, `mingw32-make` and `nasm` the build needs.
  GCC 14 or newer is fine; tested with 16.2.
- **nstool 1.9.2 or newer**: <https://github.com/jakcron/nstool/releases>. Put `nstool.exe` somewhere on `PATH`
  or pass its path with `-NsTool`. (hactool 1.4.0 can't read this game's keys.)

The build scripts download the rest themselves, from the projects' official releases with checksums: the Vulkan
headers, volk, VulkanMemoryAllocator, glslang, libopus, libvpx and SDL2.

### Steps

Run these in **PowerShell**, from a folder on a drive with enough space:

```powershell
# 1. Get the code, including the SwitchRECOMP submodule
git clone --recursive https://github.com/fremen-065/pikmin4-recomp
cd pikmin4-recomp
sh scripts/install-hooks.sh        # optional: the guard that blocks game files from commits

# 2. Extract your dump into game\exefs and game\romfs (both git-ignored)
.\scripts\extract.ps1 -Keys C:\path\to\prod.keys -Base "C:\path\to\Pikmin 4.nsp"
#    add -Work D:\temp if %TEMP% is on a small drive (it needs about the size of the dump)

# 3. Check it's version 1.0.0: this hash must match
(Get-FileHash game\exefs\main -Algorithm SHA256).Hash
#    00D69574A052DD526AA059CE8E5141A4B4AC65F751FA91D5584187C0A2DA9C02

# 4. Recompile (the first run takes 1.5 to 2 hours: about 1,000 C files at -O3)
.\scripts\build.ps1 -Python python -Cc gcc

# 5. Play
.\build\Pikmin4.exe
```

`build.ps1` applies `patches\` to the submodule, builds the runtime with the Vulkan renderer, audio, movie and
controller libraries (`scripts\build-runtime.ps1`), recompiles the game into `build\`, and copies the default
`config\pikmin4.ini` to `build\Pikmin4.ini` the first time. Later rebuilds keep your own `build\Pikmin4.ini`.

### Making it faster after you play

The recompiler finds most of the game's code ahead of time, but not all of it. Code it missed still runs correctly,
through a slower interpreter, and the runtime records each one in `build\Pikmin4.hints`. After you reach new areas,
run `.\scripts\build.ps1 -Python python -Cc gcc` again. It reads the hints and compiles that code natively. Do this
whenever an area feels slower than it should, or something looks wrong only in a new place.

**After updating**, the first time you play rebuilds the shader cache, so expect a few minutes of stutter while new
effects compile. It's smooth after that. The cache is cleared on its own whenever the patches change how shaders compile.

### Settings (`build\Pikmin4.ini`)

| Setting | Default | What it does |
| --- | --- | --- |
| `game_fps` | `30` | `60` raises the game's frame cap. The game steps a fixed 1/60 s per frame, so it runs slightly slow in heavy scenes that drop below 60 |
| `resolution` | `1` | Internal resolution scale, 0.25 to 4 |
| `docked` | `1` | TV mode (1080p) instead of handheld (720p) |
| `renderer` | `vulkan_native` | Leave on Vulkan; OpenGL hangs on some AMD drivers |
| `async_shaders` | `1` | Keeps playing while a new shader compiles (an effect appears a moment late) instead of freezing. `0` freezes instead |
| `gpu_resident`, `gpu_texture_lag` | `auto` | Speedups that turn on at `game_fps=60` |
| `present_async` | `1` | Shows frames on a separate thread. `0` restores the old behaviour if anything feels off |
| `controller_ab_swap` | `0` | `1` swaps A/B and X/Y (buttons map by position, as on a Switch) |
| `shadows` | `1` | `0` skips shadow maps on weak GPUs |
| `frame_stats` | `0` | `1` logs frame times every 10 s |

### Controls

Switch Pro, Xbox and PlayStation controllers work through SDL2, with rumble. Buttons map by position, as on a
Switch, so the bottom face button is B. Keyboard: arrows = D-pad, WASD = left stick, IJKL = right stick, X/Space = A,
Z = B, C = X, V = Y, Q/E = L/R, 1/3 = ZL/ZR, Enter = +, Backspace = -. F3 saves a screenshot, F5 records a
diagnostic trace, F11 toggles fullscreen and Esc quits. Name entry opens a text box that takes the keyboard or a
controller letter grid.

### Troubleshooting

- **`build.ps1` stops at the patch check**: the submodule has local edits. Run `git -C external/SwitchRECOMP status`.
  `git submodule update --force` resets it.
- **The game closes right after starting**: start it again. A rare startup race in controller setup is being worked on.
- **Something looks wrong or is slow in one place**: press F3 there, then recompile (see above). For a bug report,
  `build\Pikmin4.log` and the F3 captures are what helps. Never attach game files.

## License

Our code: AGPL-3.0 ([LICENSE](LICENSE)). Our patches to the Vulkan renderer: GPL-3.0-or-later
([LICENSES/GPL-3.0.txt](LICENSES/GPL-3.0.txt), see [NOTICE.md](NOTICE.md)). SwitchRecomp keeps its own license and notices. Nothing here grants any
right to Pikmin 4, which belongs to Nintendo.
