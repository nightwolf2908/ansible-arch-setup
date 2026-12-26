#!/usr/bin/env bash
# Deja un Arch recién instalado como la máquina original.
#   ./bootstrap.sh [--secretos archivo.tar.gpg] [opciones de ansible-playbook]
# Ejemplos: ./bootstrap.sh --tags dotfiles,gnome    ./bootstrap.sh --skip-tags aur
set -euo pipefail
cd "$(dirname "$0")"

[ -f /etc/arch-release ] || { echo "Esto sólo funciona en Arch Linux." >&2; exit 1; }
[ "$(id -u)" -ne 0 ] || { echo "Ejecútalo con tu usuario (con sudo), no como root." >&2; exit 1; }

secretos=
if [ "${1:-}" = --secretos ]; then
    secretos=${2:?Falta la ruta del archivo de secretos}
    [ -f "$secretos" ] || { echo "No existe $secretos" >&2; exit 1; }
    shift 2
fi

if ! command -v ansible-playbook >/dev/null; then
    echo "==> Instalando Ansible"
    sudo pacman -Syu --needed --noconfirm ansible
fi

if [ -n "$secretos" ]; then
    echo "==> Restaurando secretos"
    scripts/secretos.sh restaurar "$secretos"
fi

echo "==> Aplicando la configuración (pide tu contraseña de sudo)"
exec ansible-playbook -i inventories/local.ini site.yml --ask-become-pass "$@"
