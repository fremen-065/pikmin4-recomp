# Pikmin 4 Recomp

An unofficial static recompilation of **Pikmin 4** (Nintendo Switch, title ID `0100B7C00933A000`) into a native
Windows x86-64 program, with a 60 fps mode and adjustable internal resolution.

The game's ARM64 code is translated to C once and compiled for your PC. The game's data (models, textures, audio) is
read as-is from your own dump. Built on **SwitchRecomp by MZ Labs** (see [NOTICE.md](NOTICE.md)).

> Status: scaffold. The game does not boot yet. See [docs/PLAN.md](docs/PLAN.md).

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

## Quick start (Windows, once the scaffold boots)

```powershell
git clone --recursive https://github.com/fremen-065/pikmin4-recomp
cd pikmin4-recomp
sh scripts/install-hooks.sh          # or: copy the hook by hand from Git Bash
.\scripts\extract.ps1 -Keys C:\path\prod.keys -Base C:\path\Pikmin4.nsp -Update C:\path\Pikmin4_update.nsp
.\scripts\build.ps1                   # first run downloads Python + GCC into external\SwitchRECOMP
.\build\Pikmin4.exe
```

Options live in `build\Pikmin4.ini`: `resolution=` (0.25 to 4), `fps_limit=`, `docked=`, `shadows=`.

## License

Our code: AGPL-3.0 ([LICENSE](LICENSE)). SwitchRecomp keeps its own license and notices. Nothing here grants any
right to Pikmin 4, which belongs to Nintendo.
