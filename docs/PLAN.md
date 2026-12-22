# Pikmin 4 Recomp: plan

Goal: Pikmin 4 (Switch 1) running as a native Windows x86-64 program, at 60 fps, with adjustable internal resolution.

## Status

| Phase | Status |
| --- | --- |
| 0. Scaffold, guardrails, base chosen | Done |
| 1. Extraction on the owner's PC | Done (base 1.0.0, nstool) |
| 2. First recompile | Done (3 passes with run-time hints; 0 functions left to the interpreter in a 60 s run) |
| 3. Boot to title screen | Done: keyboard input reaches the title screen and main menu, sound plays. 3D title background is black (compute shaders with SUST and bindless texture handles not translated yet) |
| 4. Playable at 30 fps | In progress: the Story intro plays through to the first controllable tutorial scene (recompile #6, 4 functions still interpreted). patches/0003 and 0005 track bindless texture handles across control flow and predicates, patches/0004 adds compute stores to 3D surfaces: no draw or compute dispatch is skipped in that run. patches/0006 plays the VP9 movies, which sit inside the .pak (506 WebM files), with libvpx 1.15.2 from scripts/build-runtime.ps1: the title screen movie shows. patches/0007 clears new render targets, whose undefined memory put NaN/infinite texels into the bloom chain and washed the 3D picture out, and adds a frame-capture tool (SNX_FRAME_DUMP, files stay on the PC). patches/0009 adds controllers through SDL2 (Switch Pro Controller confirmed by the owner; Xbox and PlayStation pads read the same way, untested here for lack of such pads; buttons by position as on a Switch, controller_ab_swap option, rumble from the game's vibration calls). About 28 fps over a 5-minute run. Left: a check that the remaining brightness matches the console, gameplay past the tutorial 15-minute scripted play at 30 (patches up to 0013): no crash, 27-31 fps each minute, captures look right, still in the indoor opening (blind input doesn't get outdoors). Startup: two kinds of intermittent abort seen, one in the game's rumble setup (nn::hid::GetVibrationDeviceHandles; patches/0014 stops rewriting and re-signalling player 1's controller entry at each SetSupportedNpadStyleSet, 0 aborts in 20 quick starts after, 1 in 20 before) and one right after two functions ran in the interpreter (added to build/Pikmin4.hints for the next recompile, which now has ~290 new entries since the last) Recompile #7 (all hints so far, 986 units, ~85 min): 0 aborts and 0 interpreted functions in 20 quick starts the maintainer played to the first save (no crash). Name entry: the keyboard box closed within 10 ms each time it opened; patches/0015 runs it on its own thread with a letter grid for controllers. Open: after character creation and OK the game keeps drawing but doesn't go on (25 new functions ran in the interpreter just before; F5 thread dump needed) With 0015 the maintainer typed a name and got past character creation (no hang). Only its first letter was kept: patches/0016 answers in UTF-8 when the keyboard config asks (to be confirmed). Cutscene after it: 68 new pipelines were made (async_shaders skips their draws until ready, so effects show late the first time; cached after); patches/0017 stops a compute bind making those skips count as failed pipelines 2026-12-19: after the maintainer's custom character appeared, parts of its body went missing (bones posed wrong, different pieces each frame), in the current and the older build alike. His play had run 256 functions the recompile didn't have, in the interpreter; recompile #8 with the hints those runs wrote (992 units) made it go away. Follow-up (patch 0021): the interpreter isn't the cause. tests/interp_diff.py runs every instruction both ways and finds no difference except which NaN FMUL/FMLA/FMLS by element return; forcing the 686 newly compiled functions back into the interpreter (SNX_INTERP_FORCE) leaves the character whole. In the old build, forcing the 114 functions recompile #8 split differently fixed it at first, but then the old build with nothing forced was whole too: 4 broken runs up to 00:22, none of 9 since, same save, same files apart from a runtime rebuild (rebuilding that exact source didn't bring it back). Cause unknown, intermittent; if it returns: F3, keep build\\Pikmin4.log, note the time |
| 5. Adjustable resolution | Not started |
| 6. 60 fps | In progress: patches/0008 adds game_fps=60 (default 30), which lifts both of the game's 30 fps limiters (Unreal's fixed frame rate and the render thread's sync interval). With them off the tutorial reaches ~32 fps: the game thread is busy ~14 ms a frame, but the GPU timeline spans ~27 ms (6.5 ms of it in render passes, ~13 ms in gaps around compute dispatches). Because the game steps a fixed 1/60 s per frame at 60, it runs slow until frames fit in 16.7 ms. patches/0010: async_shaders=1 (default) no longer stops the game while a new shader's pipeline compiles (0.5-2 s each on this AMD card; compiled ones are kept for later runs), and frame_stats=1 measures frame times. Scripted tutorial play, 110-330 s: 25.7 fps average, 1% low 7.6 fps, 287 frames over 50 ms on a run that compiled new shaders; 27.5 fps, 1% low 15.6 fps, 163 over 50 ms with them compiled. patches/0011: compute dispatches that write color images keep their results on the GPU (full GPU waits in 200 s of tutorial: 8195 taking 10.5 s -> 10 taking 12 ms). Scripted play at 30: 28.3 fps, 1% low 13.5, 150 over 50 ms; at game_fps=60: 30.6 fps, 1% low 20.0, 131 over 50 ms. Still ~31 fps uncapped: two host threads take turns (~60% + ~40% of a core), not the present fence or vsync (both tested). Traced (game_fps=60): the game's render thread (guest thread 101) blocks 22-31 ms a frame in QueueBuffer on the frame's GPU fence; skipping that wait only moves it to the game's own wait on syncpoint 0 (an nvhost event), so the game needs the frame's GPU work finished before it starts the next. Presenting itself takes 0.1 ms. That fence is released after the renderer's GPU thread has recorded the frame (~19 ms of CPU: GPU methods, inline uploads, buffer tracking, memcpy) and the GPU has run it. patches/0012: landing shader storage results got cheaper (GPU thread ~19.5 -> ~15.5 ms of CPU a frame); scripted play at game_fps=60: 30.6 -> 34.1 fps average (1% low 17.2, 141 frames over 50 ms). Telling the game its frame was done as soon as it was submitted (not when the GPU finished) gave no gain, so it isn't included: the GPU thread's frame takes longer than its CPU time, waiting inside the command stream. Traced the GPU thread's mid-frame waits (game_fps=60): ~10 ms a frame was a full GPU wait after each copy-engine or 2D copy into guest memory (~5 a frame, landed at once because this runtime has no memory traps), not game threads or locks (vk_lock ~1 ms). Tried landing those copies later (with the frame's results, or submitted without a wait, with buffer and texture uploads reading pending copies on the GPU): the wait fell to ~2 ms, but scripted play at 60 gave 31.2 / 35.2 / 33.0 fps against 34.1, within run-to-run noise, so it isn't included (its diff is kept locally, not in git). Per-thread CPU at 60 shows no host thread maxed out (busiest ~64%, next ~40%): the frame is a chain of hand-offs (game thread, render thread, GPU thread, GPU, fence), so a faster link only helps once it is on the critical path. The remaining storage-buffer copies (the original bytes kept for diffing, plus staging) can't be dropped safely: without read traps the runtime can't prove the game never reads those buffers back. Overlap ("async GPU") checked: submits already return at once into the GPU thread's queue, and syncpoint 0 (the frame fence) is incremented the moment the GPU thread reaches it, not after the host GPU finishes. Per-thread blocking at 60 (27 ms frames): the game's render thread waits ~21-25 ms a frame on that fence, the game thread is busy ~10-13 ms. A ceiling test letting the game run one frame ahead (both its QueueBuffer wait and its own nvhost event wait on syncpoint 0 lagged by a frame) freed the render thread (blocked 2 ms a frame) but scripted play 110-200 s stayed at 37.6 fps against 36.9-38.3 without it: the GPU thread's ~25 ms a frame is the single limit, so a gpu_async option isn't built. The deferred copy-landing experiment also crashed once (in its landing code) during that test. Per-frame timeline (game_fps=60, scripted play): the game's render thread sends a frame's ~5 GPFIFO submissions within ~4-5 ms (the GPU thread is busy only ~1.5 ms of that), then waits ~21-25 ms on the frame fence while the GPU thread is busy the whole time. So nearly all of the GPU thread's frame (~15.5 ms of CPU plus up to ~10 ms of waits for GPU copies the renderer reads back) runs after the frame's last submission, and frame time is ~4.5 ms + the GPU thread's frame. Estimate: splitting the GPU thread's CPU work over two threads (realistically 1.3-1.5x) would give ~19-21 ms frames (~48-52 fps) only if the copy waits also go; with the waits left, ~41 fps. 60 needs the GPU thread's frame under ~12 ms. patches/0013: copy-engine copies the GPU holds nothing of (fills and uploads into block linear textures, 99% of them) are done in guest memory instead of on the GPU with a full wait each; checked byte for byte against the GPU on 25000 copies. Scripted play at game_fps=60, same build: copies on the GPU 32.8 fps (1% low 16.9, 172 frames over 50 ms); in memory 36.0 and 35.6 fps (1% low 19.6 / 23.8, 128 / 109 over 50 ms). Next: the GPU thread's ~15.5 ms of CPU a frame (split it across threads) Renderer-thread profile (profile=2, patches/0018) at 60 in the maintainer's save: ~36 fps; 40% of that thread's time is memcpy/memcmp, 11% vk_hash, 9% gmmu_aliases. Main cost: a compute dispatch's writable buffer (~1.7 MB) is copied in about 230 times a second, and buf_get rehashes what compute wrote before draws read it (~0.4-0.7 GB/s): GPU results go GPU->CPU->GPU every frame. SWR_WW=1 (Windows write watch) didn't change fps. Next: keep compute-written buffers on the GPU across frames while the CPU doesn't touch them, before splitting the thread patches/0019 gpu_resident=1 (off by default): 97% of those buffers filled from a copy kept on the GPU, no CPU write met one, renderer thread ~20% less busy, same picture, but still ~36 fps at 60: the frame's limit is elsewhere (to measure next) Timing the renderer's GPU waits by caller found the limit: a 10 KB texture a compute pass writes every frame, rebuilt after waiting for the GPU (~8 ms a frame). patches/0020 gpu_texture_lag=1 (off by default) uses the bytes already landed instead: ~36 -> ~41 fps, 1% low ~26 -> ~35, frames over 25 ms ~340 -> ~35 per 10 s, same picture. A present thread (QueueBuffer not waiting for the frame's fence) gave nothing and could stall at startup: dropped 2026-12-19 (patch 0022): the maintainer's save, field scene at 60 (1600x900): ~46.5 -> ~58 fps, 1% low ~40 -> ~45, picture unchanged. Half resolution gave only ~48 before, so the renderer thread was the limit, not the GPU: gmmu_aliases walked every GPU mapping (now an index, ~13% of that thread) and vk_lock's hold count was a MinGW-emulated _Thread_local (~15%). gpu_resident and gpu_texture_lag default to auto: on at 60 (+~5 fps), off at 30 (30 holds as before). The game steps 1/60 s per frame, so at ~58 it runs ~3% slow. Left in the renderer: hashing guest memory (~13%), buffer lookups (~8%) 2026-12-19 (patch 0023): walking in the field at 60 ran at ~20-30 fps (the maintainer's report): ~800 draws a frame, and the renderer re-copied ~64 MB a frame of whole ~2 MB vertex buffers the CPU writes between draws. Now only the vertices a draw reads are copied: ~40-43 fps there. What's left is spread out; the game and renderer threads each wait on the other part of each frame 2026-12-20 (patch 0024): frames are handed in without waiting for the renderer (present_async=1), and sub-millisecond sleeps are precise (the game polls with 0.1 ms sleeps that took 0.6 ms): walking ~40-54 fps, calm scenes a flat 60. The renderer thread is the limit walking now 2026-12-20: the maintainer's play-test at 60 slowed down with many Pikmin out; his session entered 340 functions that weren't recompiled. Recompile #10 has them: his cave save with 20 Pikmin walks at ~45-58 fps at 60 and a flat 30 at 30. Some cutscenes went black for him: not the movies (they decode and show), not yet reproduced 2026-12-20/21: surface field from the maintainer's save is ~46 fps at 60 (dips to 35), 30 holds at 30; recompile #11 adds the 307 functions his cave and surface sessions hit. GPU timer (SNX_GPU_PROFILE=1): the card is busy ~12 ms a frame and idles waiting for the renderer thread (~80% busy, flat profile), so that thread is next. The maintainer saw grey stretched triangles on the surface (not reproduced in 24 captures); 0025 adds a safeguard to 0023's partial vertex copy and SNX_VB_PART=0 to turn it off. scripts/build.ps1 no longer overwrites an existing Pikmin4.ini 2026-12-21: 0026 fixes the black walls, ground and objects (cave and surface) and the washed-out colours: a 983040-texel buffer texture the lighting reads was read as zeros (now rows of 16384). The shader cache had filled its 256 MiB (new shaders re-translated every run, draws skipped meanwhile); now 1 GiB and keyed by the patch level. Near the pond on the maintainer's save: ~38 fps at 60 (dips to 32); the renderer thread is 85-89% busy at ~25 us a draw, the GPU ~11 ms a frame. patches/0027: gpu_texture_lag and gpu_resident are on by default at 30 too: standing at the pond, 30 fps mode went from 24-26 to ~30 (the game waited for textures the GPU was still writing; gpu_resident alone changed nothing). Tried without gain and dropped: a 16x texture memo, a texture-size memo, presents paced to 33.3 ms at sync interval 1. patches/0028: texture lookups compute a texture's level offsets once instead of per drawn target and level (~3.8 million level sizes a second at the pond): standing at the pond at 60, 31.7/33.1 fps before, 34.9/34.1/34.3/33.1 after; profiled, the renderer thread went from 93% to 88% busy and the level sizes left its top list. A gmmu_run memo (pushed as 0029, then reverted) was a loss: per thread it went through MinGW's emulated _Thread_local (~11% of the renderer thread), and as one table under sequence counts it cost as much as the walk it saved. Frame rates standing at the pond vary 28-36 fps between runs of the same build (the scene differs run to run), so small steps are judged by profile share. patches/0029: a new binding of a big vertex buffer copies only the slice its draw reads (the two ~2 MB streaming vertex buffers were bound at a new offset per draw and copied whole): staged bytes at the pond 8.48 -> 4.70 GB per 600 frames, C library time 10.4% -> 8.8% of the renderer thread. patches/0030: the shader cache checks its recorded constant buffer words (BRX tables, ~45 a draw) through one pointer per buffer instead of a guest read each: guest-read costs at the pond ~10% -> ~7.5% of the renderer thread. Tried without gain: inline small copies in copy_runs, texture handles through one pointer. patches/0031: a draw's texture handles (bindless, two halves) read through one pointer per constant buffer span: renderer thread 91% -> 89% busy at the pond. patches/0032: gmmu_run compares a run's pages straight in their page table: 4.0% -> 3.0% of the renderer thread at the pond. patches/0033: CPU copies into block-linear surfaces compute each row's address once and copy 16-byte runs inline: dst_write 3.1% -> 2.5%, C library 11.6% -> 9.5% of the renderer thread at the pond. Tried without gain: rehashing only the 4 KiB pieces of a texture the GPU front end wrote (at the pond the CPU writes those textures too between checks, and ~92% of the pieces were written anyway). Thread 55/78 at ~98% CPU are mostly waiting (two thirds of thread 55's samples in ntdll waits): the renderer is still the limit. Renderer split by draw step at the pond (temporary markers): resolving the fragment shader's textures (fs_key) ~24% of its working time, binding textures ~13%, constant buffers ~11%, outside draws ~19%, compute ~8%. ~410,000 texture handles resolved a second; the memo hits 58%, a quarter are copies of render targets (rt_crop) it skips. Tried without clear gain: keeping those copies in the memo (lookups ~0.6% cheaper, frame rate the same). Stack-walking the renderer from the profiler crashed the game (Windows unwinding): not usable. Texture memo at the pond, measured (rdtsc): misses cost ~3.5G cycles/10 s for plain textures and ~3.4G for textures over a target's memory (mip chains drawn level by level, never memoised; tex_take_drawn each time), render-target copies are cheap. Tried without clear gain, one after another: a 16384-entry memo (collisions 300k -> 27k/10 s, but entries then fell to the write epoch), keeping entries across write epochs when their headers weren't written (epoch drops 310k -> 72k, but then pending-result adds took them), and across adds when none overlaps the texture: hits stayed ~2.5M/10 s and the thread profile moved ~1%. Each check dropped the entries the last one kept. Bug evidence (patches/0034): each start moves the last Pikmin4.log into build/logs (newest 10, 400 MB at most), each F3 shot is named in the log with game_fps/gpu_texture_lag/gpu_resident/async_shaders, and the no-new-image report names held GPU locks and scans stuck threads' stacks. A startup hang at ~3 s (a game thread stuck in a Windows wait inside a GPU map ioctl, frames=0; it looked like a silent stop at ~8 s because the log stops after the first report) was seen once in a profiled run; 0 in 50 quick starts since (25 with the profiler on). Black cutscenes reproduced (2026-12-22): a new game's opening went black for 22 s and 11 s with subtitles and dialogue boxes still on screen, only while its shaders were new; async_shaders skipped the full-screen passes too, blanking the picture. patches/0035 makes those passes wait; with an empty shader cache the opening renders. Flicker reproduced (2026-12-22, every frame captured standing at the pond, ~2,000 frames a run, flagged by frames unlike both neighbours): about 1 frame in 400 is wrong for one frame: the captain drawn as a black silhouette while a second captain model shows up near the wall, or the ship above the base (normally a black dome with no body) drawn whole. Same with occlusion queries off (SNX_OCC_OFF, patches/0036), with gpu_texture_lag and gpu_resident off, and with SNX_VB_PART=0. The second captain looks like the HUD portrait model: suspect draws or targets of one pass landing in another (render targets found by address). Seen once: the game aborted at startup in nn::hid::GetVibrationDeviceHandles (not reproduced) |
| 7. Polish and release tooling | Not started |

## Choosing the base

| | SwitchRECOMP (MZ Labs) | LAS Recomp (Peiikai) | EoWRecomp |
| --- | --- | --- | --- |
| License | AGPL-3.0 + attribution terms (startup screen, NOTICE, credit). Vulkan renderer GPL-3.0 | MIT | MIT |
| Scope | Generic: takes any game's `exefs/` + `romfs/` | Built for Link's Awakening | Fork of LAS, tuned to EoW (title ID, SDK 16.2, RomFS format) |
| Graphics | Emulates the Maxwell GPU below NVN (OpenGL; Vulkan renderer ported from yuzu/Eden) | NVN reimplemented on Vulkan (HLE) | Same as LAS |
| Built-in options | `resolution` scale 0.25 to 4, `fps_limit`, docked mode, shadows, LSFG | Per-game | Per-game |

**Decision: SwitchRECOMP, as a git submodule.** Two reasons:

1. **Unreal Engine 4 favours a generic, low-level base.** Pikmin 4 runs on UE4 (Nintendo's second UE title, per
   [GamingBolt](https://gamingbolt.com/pikmin-4-is-built-on-unreal-engine) and
   [VGC](https://videogameschronicle.com/news/pikmin-4-will-seemingly-be-nintendos-second-unreal-engine-title)).
   UE4's NVN RHI, its job system and its shader pipeline are nothing like Nintendo's in-house Zelda engines. LAS/EoW
   reimplement NVN at the API level, tuned to what those games call. SwitchRECOMP lets the game's own NVN driver code
   (in the SDK module) run as recompiled code and catches the result at the GPU command level, so it does not care
   which engine is on top. That is the same reason yuzu-era emulators run UE4 titles without per-engine work.
2. **The two features the maintainer wants already exist in it:** an internal resolution scale and a frame limiter, with a
   yuzu-derived Vulkan renderer that brought yuzu's resolution scaler with it.

Cost of the choice: AGPL. Our own code is AGPL-3.0 too, and any public build must keep the SwitchRECOMP startup screen
and credit. For a private repo that changes nothing. LAS/EoW remain the reference for NVN-level fixes if we ever
need an HLE fast path.

## Renderer

Use SwitchRECOMP's Vulkan renderer (`renderer=vulkan_native`). On AMD (RX 9060 XT) the OpenGL path hangs inside the
driver about 10 s in. An exe built with the Vulkan renderer is GPL-3.0: anyone given the exe must be offered the source.

## UE4-specific risks

- **Binary size.** A UE4 `main` is typically 80 to 150 MB of code (several times the Zelda titles). Expect a long
  first GCC compile (tens of minutes to hours) and a large `_code.dll`. Use TCC for fast iteration, GCC `-O3` for play.
- **Threads.** UE4 runs a game thread, render thread, RHI thread and a task-graph worker pool. Atomics, condition
  variables and `svcWaitForAddress`/`svcSignalToAddress` must be exact, or it deadlocks at boot.
- **Shaders.** UE4 ships precompiled NVN shader binaries in its pak files. The runtime translates Maxwell shaders as
  they are first used, so the first play-through stutters until the shader cache warms up.
- **Pak files and I/O.** UE4 streams from large `.pak` files with async I/O. Slow or wrong `fsp-srv` reads show up as
  hangs, not crashes.
- **Frame-rate coupling.** UE4 uses a variable delta time, which helps 60 fps, but Nintendo's game code may have its
  own 30 Hz assumptions (Pikmin AI tick, physics substeps, UI tweens, cutscene timing).

## Phase 1: extraction (on the maintainer's PC)

1. Dump the game card or eShop copy plus its latest update from the maintainer's own console, and `prod.keys` (and
   `title.keys` for eShop) from the same console. That is the maintainer's step; the repo does not document it.
2. `.\scripts\extract.ps1 -Keys ... -Base ... -Update ...` with hactoolnet. Output: `game\exefs` (`main`, `rtld`,
   `sdk`, `subsdk*`, `main.npdm`) and `game\romfs`.
3. Record the **game version** and the SHA-256 of `exefs\main` in this doc. Every patch targets one exact version.

### Recorded dump (the maintainer's PC)

- Base game only, **version 1.0.0** (`[v0][Base]` NSP), no update. Key generation 16.
- Engine: **Unreal Engine 4.26.2**, IoStore paks (`Carrot4/Content/Paks/Carrot4-Switch.pak`, `.ucas`, `.utoc`).
- `exefs/main` 65,893,015 bytes, SHA-256 `00d69574a052dd526aa059ce8e5141a4b4ac65f751fa91d5584187c0a2da9c02`
  (about 97 MB of code once decompressed). `sdk` 5.6 MB, `subsdk0` 3.4 MB, `rtld`, `main.npdm`.
- Extractor: **nstool 1.9.2** (jakcron). hactool 1.4.0 fails silently on key generation 16. LibHac not used.
- All patches target 1.0.0 until an update is dumped.

## Phase 2: recompile

1. `.\scripts\build.ps1 -Cc tcc` first for speed, then `-Cc gcc`.
2. Expected trouble: function discovery and jump tables in a UE4-sized binary, C++ exception tables, indirect
   calls through vtables. Fix in the recompiler, or record function boundaries in a per-game config.
3. Output stays in `build\` (ignored). Only logs and our fixes come back to the repo.

## Phase 3: boot (most of the work)

Loop: run, read `Pikmin4.log` and the F5 trace, find the first failing service call or crash, fix, repeat.
Expected order of blockers:

1. **Kernel and memory:** heap size from `main.npdm`, TLS, thread priorities and core masks for UE4's pools.
2. **Services:** `fsp-srv` (romfs, save data, pak streaming), `set`/`set:sys` (language, region), `hid`
   (controllers, Joy-Con pairs), `audren`/`audout` (UE4 audio mixer), `nvdrv`/`nvservices`, `vi` (display, vsync),
   `am`/`appletOE` (focus, performance mode), `account`, `friends`/`prepo` (stub), `ssl`/`nifm` (offline).
3. **GPU:** missing Maxwell methods or texture formats (ASTC is common in UE4 Switch games and must decode on the
   GPU or CPU), compute dispatches, and render-target formats.
4. **Audio and video:** UE4 movies are VP9 WebM files inside the .pak, decoded with libvpx (patches/0006); Opus/ADPCM audio.

Milestones: logo, title screen, a save loads, first day plays through.

## Phase 4: playable at 30 fps

Fix rendering errors and crashes found while playing. Build a shader cache. Measure CPU time per frame on the game
thread to see how much headroom 60 fps has.

## Phase 5: adjustable resolution

- The runtime already scales internal render targets (`resolution=` 0.25 to 4). Validate that UE4's post-process
  chain (TAA, bloom, depth of field, the tilt-shift look) scales cleanly and nothing is sampled at the wrong size.
- Pikmin 4 uses **dynamic resolution** on Switch. Patch the game's dynamic-resolution controller to stay at its
  maximum (or a chosen target) so the scale factor multiplies a fixed base, not a moving one.
- Extras: an output resolution and aspect-ratio option (ultrawide needs UE4 FOV and UI anchoring work), and
  anisotropic filtering and LOD bias overrides.

## Phase 6: 60 fps

1. Find the frame cap. Emulator 60 fps patches for Pikmin 4 exist (for example the yuzu/Ryujinx cheats covered by
   [Wccftech](https://wccftech.com/pimin-4-60-fps-yuzu/)). They show where the game sets its target frame rate or
   swap interval. Re-derive the address ourselves for our game version; write it as a hook in `patches/fps60/`.
2. Turn off the runtime's 60 fps limit only for testing above 60; default stays at 60.
3. Hunt down 30 Hz assumptions: Pikmin movement and throw arcs, onion and day-timer speed, physics substeps,
   animation playback, UI and cutscene timing, audio sync. Compare each against a 30 fps run side by side.
4. Consider an optional higher cap (120/144) once 60 is correct.

## Phase 7: polish

Keyboard and mouse bindings, a settings file or small menu for resolution and fps, save location under
`%APPDATA%`, a one-click build for other owners of the game (still bring-your-own-dump), and release notes that
keep the SwitchRecomp credit.

## How the work runs

- Claude works in this repo (scripts, patches, runtime fixes) and drives builds and test runs on the maintainer's Windows PC
  through Remote Control. The dump and keys never leave that PC.
- The maintainer tests by playing, sends logs and screenshots, and decides on features.
