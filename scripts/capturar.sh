#!/usr/bin/env bash
# Vuelca el estado de ESTA máquina en el repo: paquetes, dotfiles y GNOME.
# No hace commit: revisa el resultado con git diff.
set -euo pipefail
cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sin_comentarios() { grep -vE '^[[:space:]]*(#|$)' "$1"; }

echo "==> Paquetes"
{ sin_comentarios packages/intel.txt; sin_comentarios packages/extra.txt; } > "$tmp/aparte"
{
    echo "# Generado por scripts/capturar.sh (pacman -Qqen). No editar a mano."
    pacman -Qqen | grep -vxFf "$tmp/aparte"
} > "$tmp/pacman.txt"
{
    echo "# Generado por scripts/capturar.sh (pacman -Qqem). No editar a mano."
    pacman -Qqem | grep -v -- '-debug$' || true
} > "$tmp/aur.txt"

echo "==> Dotfiles"
while read -r ruta; do
    if [ ! -f "$HOME/$ruta" ]; then
        echo "    aviso: no existe ~/$ruta, se conserva la copia del repo" >&2
        continue
    fi
    mkdir -p "$tmp/dotfiles/$(dirname "$ruta")"
    # @HOME@ se sustituye por el home real al desplegar.
    sed "s|$HOME|@HOME@|g" "$HOME/$ruta" > "$tmp/dotfiles/$ruta"
done < <(sin_comentarios dotfiles.txt)

echo "==> GNOME"
# Sólo secciones de preferencias; fuera historial, tamaños de ventana y rutas recientes.
dconf dump / | awk '
    /^\[/ {
        s = substr($0, 2, length($0) - 2)
        ok = s ~ /^org\/gnome\/(Console|mutter.*|shell|shell\/keybindings|desktop\/(app-folders.*|datetime|input-sources|interface|peripherals.*|session|sound|wm.*)|settings-daemon\/plugins\/(color|media-keys.*|power))$/ ||
             s ~ /^org\/gtk\/gtk4\/settings\/file-chooser$/
        cab = $0
        next
    }
    !ok || /^$/ || /^(last-|window-|welcome-dialog)/ { next }
    cab != "" { if (n++) print ""; print cab; cab = "" }
    { print }
' > "$tmp/gnome.ini"

scripts/buscar-secretos.sh "$tmp" || { echo "Captura cancelada: el repo no se ha tocado." >&2; exit 1; }

cp "$tmp/pacman.txt" "$tmp/aur.txt" packages/
cp "$tmp/gnome.ini" dconf/gnome.ini
cp -R "$tmp/dotfiles/." dotfiles/

# Binarios que la suite no sabría reinstalar
conocidos=$(sed -nE 's/^ *- *nombre: *//p' group_vars/all.yml; echo aws aws_completer claude distrobox_sudo_askpass qshare rscode)
for b in "$HOME"/.local/bin/*; do
    grep -qw -- "$(basename "$b")" <<<"$conocidos" ||
        echo "    aviso: $(basename "$b") no está en group_vars/all.yml y no se replicará" >&2
done

echo
git status --short
echo "Revisa con 'git diff' y haz commit."
