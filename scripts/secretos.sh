#!/usr/bin/env bash
# Exporta/restaura lo que NO puede ir en el repo, en un archivo cifrado con
# contraseña (GPG AES256). Guárdalo en un USB, nunca en git.
#   scripts/secretos.sh exportar [destino.tar.gpg]
#   scripts/secretos.sh restaurar archivo.tar.gpg
set -euo pipefail
umask 077

rutas=(
    .ssh
    .gnupg
    .gitconfig
    .aws/config
    .aws/credentials
    .config/ansible-arch
    .config/deepseek-cli/api-key
    .config/fish/fish_variables
    .config/gh/hosts.yml
    .config/rclone/rclone.conf
    .local/share/termvault/vault.bin
)

# GPG con un directorio propio, para no crear ni usar ~/.gnupg mientras se restaura.
gpgtmp=$(mktemp -d)
parcial=
limpiar() {
    GNUPGHOME=$gpgtmp gpgconf --kill all 2>/dev/null || true
    rm -rf "$gpgtmp" ${parcial:+"$parcial"}
}
trap limpiar EXIT
# SECRETOS_CLAVE_ARCHIVO permite dar la contraseña sin teclado (pruebas).
opciones=(--homedir "$gpgtmp" --quiet)
if [ -n "${SECRETOS_CLAVE_ARCHIVO:-}" ]; then
    opciones+=(--batch --pinentry-mode loopback --passphrase-file "$SECRETOS_CLAVE_ARCHIVO")
fi
GPG_TTY=$(tty) || GPG_TTY=
export GPG_TTY

case "${1:-}" in
exportar)
    destino=${2:-$HOME/arch-secretos-$(date +%F).tar.gpg}
    [ ! -e "$destino" ] || { echo "Ya existe $destino" >&2; exit 1; }
    existentes=()
    for r in "${rutas[@]}"; do
        if [ -e "$HOME/$r" ]; then existentes+=("$r"); else echo "  omitido (no existe): ~/$r"; fi
    done
    [ ${#existentes[@]} -gt 0 ] || { echo "No hay nada que exportar." >&2; exit 1; }
    parcial=$destino.parcial
    tar -C "$HOME" --exclude='S.*' --exclude='*.lock' --exclude='.#*' -cf - "${existentes[@]}" |
        gpg "${opciones[@]}" --symmetric --cipher-algo AES256 -o "$parcial"
    mv "$parcial" "$destino"
    parcial=
    echo "Creado $destino con:"
    printf '  ~/%s\n' "${existentes[@]}"
    ;;
restaurar)
    [ -f "${2:-}" ] || { echo "Uso: $0 restaurar archivo.tar.gpg" >&2; exit 1; }
    # Se descifra entero antes de extraer, para no dejar una restauración a medias.
    gpg "${opciones[@]}" --decrypt -o "$gpgtmp/datos.tar" "$2"
    tar -C "$HOME" --backup=numbered -xpf "$gpgtmp/datos.tar"
    echo "Restaurado en $HOME (lo que ya existía quedó como archivo.~N~)."
    ;;
*)
    sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//'
    exit 1
    ;;
esac
