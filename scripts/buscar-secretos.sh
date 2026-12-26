#!/usr/bin/env bash
# Falla si algún archivo de las rutas dadas parece contener una clave.
# Sólo muestra archivo y línea, nunca el valor.
set -euo pipefail
cd "$(dirname "$0")/.."

patron='sk(-|\\x2d)[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,}|xox[abprs]-[A-Za-z0-9-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY'
patron+='|(password|passwd|secret|token|api_?key)["'"'"']?[[:space:]]*[=:][[:space:]]*["'"'"']?[A-Za-z0-9+/_-]{16,}'

if grep -rnIiE "$patron" "${@:-.}" --exclude-dir=.git --exclude=buscar-secretos.sh | cut -d: -f1,2 | grep .; then
    echo "Posibles secretos en las líneas de arriba." >&2
    exit 1
fi
echo "Sin secretos detectados."
