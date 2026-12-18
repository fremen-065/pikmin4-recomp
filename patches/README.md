# patches/

Our own changes to Pikmin 4's behaviour, written as **code hooks against addresses or symbols**, never as copies of
game code or data. Examples planned here:

- `fps60`: done as `0008-game-fps60-option.patch` (runtime option `game_fps=60`, default 30). Pikmin 4 1.0.0 caps
  itself twice: Unreal's fixed frame rate (30.0, so each frame steps the game 1/30 s) and the render thread's sync
  interval (2). Both are raised in memory. Because the step is fixed, the game runs slower than real time whenever a
  frame takes over 16.7 ms: in the tutorial it reaches about 32 FPS, so 60 needs more speed first (see docs/PLAN.md).
- `resolution/`: let the dynamic-resolution and render-target sizes follow the runtime's `resolution` scale.

Each patch states the game version it targets (see `docs/PLAN.md`, "Game version"). A patch file may name an address
and the new instruction or value; it must not contain blocks of the game's original code.

Controllers (`0009`, `0010`): every pad SDL2 sees is read as player 1, by position as on a Switch: the right face button
is A and the bottom one is B, also on Xbox and PlayStation pads (their A / Cross acts as Switch B). `controller_ab_swap=1`
swaps A/B and X/Y. Rumble goes to all connected pads.
