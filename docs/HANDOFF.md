# Handoff notes (paused 2026-12-23)

Notes for picking the work back up. The detailed history of every patch and measurement is in docs/PLAN.md (row "6. 60 fps"). This file is the short version: where things stand, how to test, and what's next.

## State when paused

- Branch `perf-smooth`. The SwitchRECOMP submodule's local changes are `patches/0001`–`0047`. `build\Pikmin4.exe` is built from exactly that set.
- The maintainer's own files: `build\Pikmin4.ini` (a copy is kept as `build\Pikmin4.ini.bak`), `build\Pikmin4_data\save`, `build\vulkan_native\shader_cache`, and his F3 captures in `build\captures` (the Dec 20 15:27–20:40 shots are his). Don't change or delete any of these without his say-so, and never test while he's playing.
- The maintainer's last choice (Dec 22): **visual bugs first**, then 60 fps. No texture-cache redesign for now.

## Recently fixed

- **Black cutscenes** (patch 0035): with `async_shaders=1`, full-screen passes were skipped while their shader compiled. They now wait for their pipeline.
- **One-frame flicker** (patch 0038): black captain, extra model, ship drawn whole. Cause: a buffer moved into GPU memory ("own" buffer, `buffer.c buf_get`) kept an older contents' hash, because the hash step had been skipped (patch 0023). Data that went back to those contents then reused the newer copy for one frame. Fix: set `e->hash` from the bytes copied when making an own buffer. Results: 0 bad frames in 4 walks (before: 1–13 per walk); `SNX_BUF_VERIFY` found 0 stale reuses out of 18M; speed unchanged.

## Open items, in order

1. ~~Area-select menu blinks black~~: fixed by patch 0039 (buffers handed out in the order last used). 0 black frames in 3 runs.
2. ~~HUD clock vanishes for one frame~~: fixed by patch 0040 (the present waited only 100 ms for a frame's fences). It always followed a stall; the stalls (0.3-1.5 s, while the game loads) are still there.
2a. **Stalls (hitches of 0.2-1 s).** Ranked with the sampler (patch 0042, `SNX_STALL_PROF=1`): (1) the driver making staging memory in play, fixed by 0041 (pool plus 2x256 MB made at startup; driver time in play 233-731 ms down to about 20 ms per run); (2) the game waiting on its own threads while it loads (condvar waits, renderer idle), mostly at the area load about 118 s into the harness run; (3) the game waiting for the GPU or the display queue behind the renderer. Shader pipelines: none in any slow frame, so 0035 adds no stalls with a warm cache. The rare 0.5-1.1 s gaps with every thread idle were the log: every line was written and flushed by the thread that logged it, under one lock, and the frame thread logs each IPC call at log=2 (the maintainer's ini). Fixed by 0043 (writer thread); frames over 100 ms per run 7-14 down to 3-4. 0043 also fixes a lost wakeup in WaitProcessWideKeyAtomic (mutex released before the condvar waiter flag was set), which once hung the game at frame 177. What is left is the area load about 118 s in: the frame thread waits on a game loading thread busy in recompiled code (no interpreter fallback). The harness F3 screenshots cost about 120 ms each, so leave frames within 0.3 s of a "screenshot:" line out of hitch counts.
3. **60 fps at the pond.** Currently about 35–36 fps (the game thread is about 14 ms per frame; see PLAN.md).
4. **Not reachable by the harness:**
   - Caves: saves resume at base, surface or menu. A cave check needs the maintainer to play there, or a save made inside a cave.
   - Grey triangles and missing body parts that the maintainer reported earlier. These may have had the same cause as the flicker; that hasn't been confirmed.

## Test harness (`scripts/test-harness`)

The game window takes keyboard input from these scripts, so the PC must be free while they run.

- `gprof4.ps1 -NoBuild -Tag t -Total s -Extra "k=v;k=v"`:
  - backs up the save, writes a test ini (the maintainer's `.bak` plus `frame_stats=1` and the extras), runs `drive3.ps1`, then restores the ini and save;
  - copies the log to `build\run20\<tag>.log`;
  - with `FLICK_SAVE=<dir>`, loads that save copy instead.
- `drive3.ps1`: starts the game, presses through the menu into the save, then walks in a loop, pressing F3 on each lap.
- `flick.ps1 -Tag t -Total 300 [-Extra ...]`: gprof4 with the frame watch on (`SNX_WATCH=0`: one small capture per frame, with a 144-value grid in the log). Frames go to `build\run20\<tag>.watch`.
- `flick2.py <log> 190`: flags frames where at least 2 grid cells differ by more than 30 from both neighbours while the neighbours agree. Typical baseline before the fix: 1–13 per ~2,100 frames.
- `watchscan.py <log>`: dark stretches, and single odd frames.
- `drawodd.py`, `drawfreq.py`, `texodd.py`: read `SNX_DRAW_LOG` files, struct `<4I4Q6Q6Q6Q6I`.
- `newgame.ps1` / `coldrun.ps1`: new-game opening on an empty save (coldrun also uses an empty shader cache, and renames the maintainer's cache back afterwards).
- `startloop.ps1 -N n`: repeated quick starts, to catch startup hangs.

Build: `.\scripts\build-runtime.ps1 -Python python -Cc C:\WinLibs\mingw64\bin\gcc.exe -Force`, then copy `external\SwitchRECOMP\bin\runtime_win64_win32.exe` to `build\Pikmin4.exe`. Check first that Pikmin4 isn't running.

**Harness caveats**
- The "save = the maintainer's" check compares against `build\run27\save-copy`, which currently equals his live save. It proves nothing for runs that load that copy. Compare against `build\run20\save-before-<tag>` instead.
- If a run ends early, gprof4 can abort before restoring the ini. Afterwards, check `Pikmin4.ini` against `Pikmin4.ini.bak` and restore it if they differ.
- Captures, logs, draw logs and profile files are game-derived. Never commit or send them.

## Environment switches for tests (all off unless set)

| Switch | What it does |
|---|---|
| `SNX_LOG_KEEP=0` | Turns off log rotation |
| `SNX_WATCH=ms` | Frame watch (`0` = one capture per frame) |
| `SNX_SHOT_STEP=n` | Downscale for watch captures |
| `SNX_OCC_OFF=1` | Turns off occlusion counters |
| `SNX_CB_NOCACHE=1` | No constant-buffer reuse |
| `SNX_DRAW_LOG=file` | Per-draw records (addresses and hashes only) |
| `SNX_BUF_NOCACHE=n` | Bits: 1 copy every buffer, 2 no same-epoch reuse, 4 no unwritten-own reuse, 8 no timed reuse, 16 no own buffers |
| `SNX_BUF_VERIFY=1` | Logs stale own-buffer reuses (slow) |
| `SNX_WW_NOSKIP=1` | Write tracking scans on every query |
| `SNX_VI_FENCE_MS=n` | How long a present waits for its frame (default 3000; 100 = old) |
| `SNX_VI_LOWEST=1` | Old buffer choice (lowest free slot), brings back the menu blink |
| `SNX_RING_OLD=1` | Old staging-ring rules (no pool, no preallocation) |
| `SNX_RING_PREALLOC_MB=n` | Size of the 2 staging rings made at startup (default 256, 0 = none) |
| `SNX_LOG_SYNC=1` | Old log writing (every line flushed by the thread that logs it) |
| `SNX_CV_OLD=1` | Old condvar wait order (lost wakeups possible) |
| `SNX_STALL_PROF=1` | Stall sampler: `stallprof:` / `gamestall*:` lines for every hitch over 200 ms |

## Rules that stay in force

- Never commit, upload or send game files, keys, decrypted data, recompiler output, or captures and logs from the game. Run `python scripts/check_no_game_files.py --all` before every commit.
- SwitchRECOMP changes go in as small patches marked with a "pikmin4-recomp patch" comment.
- Keep NOTICE and the startup screen.
- Don't edit README.md.
- Pushes to perf-smooth are OK; don't open PRs unless asked.

## 2026-12-24: game crash in Cave 004, F3 frame report, crash report detail

- The maintainer's game crashed (invalid memory access) ~30 s into Cave 004 floor 2. The main game thread loaded a pointer of
  0x8000000000 from a 192-byte list entry (field +144) in guest function df94c20 and faulted on it. A real Switch would
  fault on that value too, so something wrote it earlier. Not repeated yet: test runs from his save resume on the
  surface, and reaching the cave needs manual play.
- 0045: F3 also writes `captures/<shot>_frame/` (report.txt with every draw, cbufs.txt, PFM thumbnails of every
  render target). Verified in two runs. A 4x1 RGBA32F target read as 1x1 (likely exposure) holds 1,1,1,1 in a good
  frame: compare it in a black cutscene / green-glow frame.
- 0046: crash reports show -64..+512 bytes around each pointer register and the stack, plus the last interpreter
  entries. The sead heap ring stays empty in this game (UE4, no sead::ExpHeap).
- 0047: LDAR/STLR/LDAXR are real acquire/release atomics; the 128-bit CAS uses lock cmpxchg16b. A rare startup crash
  (garbage FName length from a zero-filled blob, loader thread) gave 0 repeats in 180 quick starts; 0047 is a
  correctness fix, not a proven cure. Installed DLL is recomp #13 (`build\recomp13`); `build\recomp12` is the fallback.
- PC crash of 12/23 was bugcheck 0x7C (network driver), not the game.
