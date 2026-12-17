# patches/

Our own changes to Pikmin 4's behaviour, written as **code hooks against addresses or symbols**, never as copies of
game code or data. Examples planned here:

- `fps60/`: raise the game's frame cap from 30 to 60 and fix logic that assumes a 30 fps step.
- `resolution/`: let the dynamic-resolution and render-target sizes follow the runtime's `resolution` scale.

Each patch states the game version it targets (see `docs/PLAN.md`, "Game version"). A patch file may name an address
and the new instruction or value; it must not contain blocks of the game's original code.
