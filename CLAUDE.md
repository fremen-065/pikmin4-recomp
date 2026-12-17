# Working on this repo

- Hard rule: never add Nintendo code, assets, keys or recompiler output to git. Read the "Rules" section of README.md.
  Run `python3 scripts/check_no_game_files.py --all` before any commit.
- Never ask the owner to upload a dump or keys. Game-derived work happens on the owner's own Windows PC
  (Remote Control or folder access), and only logs, addresses and our own source come back here.
- Logs can quote addresses, symbol names and a few instructions. Do not paste large disassembly or decompiled output
  into commits, issues or docs.
- The recompiler/runtime lives in the `external/SwitchRECOMP` submodule. Prefer fixing things upstream-compatibly
  and keep local runtime changes as small, clearly marked patches; keep its NOTICE.txt and startup screen intact.
- Roadmap and phase status: docs/PLAN.md. Update the status table there when a milestone moves.
