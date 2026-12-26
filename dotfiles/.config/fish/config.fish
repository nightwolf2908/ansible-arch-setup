abbr -a c 'clear'
abbr -a d 'sudo pacman -S'
abbr -a .. 'cd ..'
abbr -a sus 'systemctl suspend'
abbr -a e 'exit'
abbr -a a 'sudo pacman -Syu'
abbr -a p 'poweroff'
abbr -a s 'sudo'
abbr -a h 'history'
abbr -a reflector 'sudo reflector --latest 10 --protocol https --sort rate --save /etc/pacman.d/mirrorlist'
abbr -a ghcr 'gh repo create <nombre-del-repo> --public --source=. --remote=origin --push'
abbr -a gs 'git status'
abbr -a hg 'history | grep'
abbr -a hb 'systemctl hibernate'
abbr -a kali 'distrobox enter --root kali'
abbr -a sk 'distrobox stop --root kali'
abbr -a yt 'xdg-open https://www.youtube.com'
abbr -a aria2c 'aria2c -x 16 -s 16 ""'
abbr -a dp 'deepseek'
abbr -a ws 'cotorra'
abbr -a code 'rscode'

function clean --description "Limpieza segura del sistema (pacman, caché, tmp, yay, npm)"
    echo "🧹 Iniciando limpieza del sistema..."
    echo

    # Pregunta única de confirmación
    echo "⚠️  Se realizarán las siguientes acciones:"
    echo "   - Limpiar caché de npm (si existe)"
    echo "   - Limpiar caché de pacman (-Sc)"
    echo "   - Limpiar ~/.cache"
    echo "   - Limpiar /tmp (preservando sockets X11/Wayland)"
    echo "   - Limpiar caché de yay (-Scc)"
    echo "   - Eliminar dependencias huérfanas (yay -Yc)"
    echo
    read -l -P "¿Continuar con toda la limpieza? [s/N] " resp
    if not test "$resp" = "s" -o "$resp" = "S"
        echo "⏭️  Limpieza cancelada."
        return
    end
    echo

    # 1. Caché de npm (si existe)
    echo "▶ [1/6] Caché de npm..."
    if command -v npm >/dev/null
        npm cache clean --force
        echo "   ✅ Caché de npm limpiado."
    else
        echo "   ⏭️  npm no está instalado, se omite."
    end
    echo

    # 2. Caché de pacman
    echo "▶ [2/6] Limpiando caché de pacman (-Sc)..."
    sudo pacman -Sc --noconfirm
    echo

    # 3. Caché de usuario
    echo "▶ [3/6] Caché de usuario (~/.cache)..."
    if test -d ~/.cache
        set -l cache_size (du -sh ~/.cache 2>/dev/null | string replace -r '\s.*' '')
        echo "   Tamaño actual: $cache_size"
        find ~/.cache -mindepth 1 -delete 2>/dev/null
        echo "   ✅ Caché de usuario limpiado."
    else
        echo "   ⚠️  ~/.cache no existe, se omite."
    end
    echo

    # 4. /tmp (respetando sockets de X11/Wayland)
    echo "▶ [4/6] Archivos temporales (/tmp)..."
    echo "   ⚠️  Se preservan sockets de X11/Wayland para no romper la sesión gráfica."
    sudo find /tmp -mindepth 1 \
        ! -path '/tmp/.X11-unix*' \
        ! -path '/tmp/.XIM-unix*' \
        ! -path '/tmp/.ICE-unix*' \
        ! -name 'wayland-*' \
        -delete 2>/dev/null
    echo "   ✅ /tmp limpiado (sockets preservados)."
    echo

    # 5. Caché de yay
    echo "▶ [5/6] Limpiando caché de yay (-Scc)..."
    if command -v yay >/dev/null
        yay -Scc --noconfirm
    else
        echo "   ⏭️  yay no está instalado, se omite."
    end
    echo

    # 6. Dependencias huérfanas
    echo "▶ [6/6] Eliminando dependencias huérfanas (yay -Yc)..."
    if command -v yay >/dev/null
        yay -Yc --noconfirm
    else
        echo "   ⏭️  yay no está instalado, se omite."
    end
    echo

    echo "✅ Limpieza completada."
end

set PATH $PATH @HOME@/.local/bin
set -gx LIBVIRT_DEFAULT_URI 'qemu:///system'

if type -q direnv
    direnv hook fish | source
end

# Added by Antigravity CLI installer
set -gx PATH "@HOME@/.local/bin" $PATH

set -gx EDITOR vim
set -gx VISUAL vim
