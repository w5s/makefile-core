#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/project" "$tmp/module"
cat > "$tmp/bin/curl" <<'EOF'
#!/usr/bin/env bash
while [ "$1" != "-o" ]; do shift; done
cp "$CORE_FIXTURE" "$2"
EOF
chmod +x "$tmp/bin/curl"
export CORE_FIXTURE="$root/core.mk"

cd "$tmp/project"
PATH="$tmp/bin:$PATH" bash "$root/install.sh"
test -f .make/core.mk
grep -Fx 'include .make/core.mk' Makefile
test ! -e .modules

git init -q
git config user.name 'Test'
git config user.email 'test@example.invalid'
git add Makefile Makefile.config.mk .make/core.mk
git commit -qm 'Initial project'

git -C "$tmp/module" init -q -b main
git -C "$tmp/module" config user.name 'Test'
git -C "$tmp/module" config user.email 'test@example.invalid'
printf 'layout-test:\n\t@echo installed\n' > "$tmp/module/module.mk"
git -C "$tmp/module" add module.mk
git -C "$tmp/module" commit -qm 'Initial module'

make self-add name=sample url="$tmp/module"
test -f .make/sample/module.mk
test -f Makefile.modules.json
test ! -e module.json
test "$(make self-list)" = sample
test "$(make layout-test)" = installed

printf 'layout-test:\n\t@echo updated\n' > "$tmp/module/module.mk"
git -C "$tmp/module" add module.mk
git -C "$tmp/module" commit -qm 'Update module'
make self-update.modules
test "$(make layout-test)" = updated
