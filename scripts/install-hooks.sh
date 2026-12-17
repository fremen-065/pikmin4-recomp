#!/bin/sh
# Installs the pre-commit guard. Run once after cloning: sh scripts/install-hooks.sh
set -e
root=$(git rev-parse --show-toplevel)
cat > "$root/.git/hooks/pre-commit" <<'HOOK'
#!/bin/sh
exec python3 scripts/check_no_game_files.py || exec python scripts/check_no_game_files.py
HOOK
chmod +x "$root/.git/hooks/pre-commit"
echo "pre-commit guard installed"
