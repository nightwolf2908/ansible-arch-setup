#!/usr/bin/env bash
# Comprueba, sin cambiar nada, que esta máquina coincide con la suite.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
fallos=0
mal() { echo "  FALTA  $*"; fallos=$((fallos + 1)); }
lista() { grep -hvE '^[[:space:]]*(#|$)' "$@"; }

echo "==> Paquetes"
listas=(packages/pacman.txt packages/extra.txt packages/aur.txt)
grep -q GenuineIntel /proc/cpuinfo && listas+=(packages/intel.txt)
while read -r p; do mal "$p"; done < <(lista "${listas[@]}" | xargs pacman -T)

echo "==> Comandos"
for c in $(sed -nE 's/^ *- *nombre: *//p' group_vars/all.yml) aws claude qshare rscode; do
    PATH="$HOME/.local/bin:$PATH" command -v "$c" >/dev/null || mal "$c"
done

echo "==> Servicios"
while read -r s; do
    systemctl --root=/ is-enabled --quiet "$s" 2>/dev/null || mal "$s"
done < <(sed -n '/^servicios:/,/^$/s/^ *- *//p' group_vars/all.yml)

echo "==> Dotfiles"
while read -r r; do
    sed "s|@HOME@|$HOME|g" "dotfiles/$r" | cmp -s - "$HOME/$r" || mal "dotfile $r (no existe o es distinto)"
done < <(lista dotfiles.txt)

echo
if [ "$fallos" -eq 0 ]; then echo "Todo coincide."; else echo "$fallos diferencias."; exit 1; fi
