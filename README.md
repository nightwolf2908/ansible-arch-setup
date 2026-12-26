# ansible-arch-setup

Suite de automatización (Ansible + dotfiles) para dejar un Arch Linux recién instalado igual que mi máquina: paquetes, AUR, binarios de `~/.local/bin`, Claude Code, configuración de GNOME y servicios.

Es idempotente: se puede ejecutar las veces que haga falta.

## Replicar una máquina

**1. En la máquina actual**, actualiza el repo y exporta lo privado:

```bash
scripts/capturar.sh            # paquetes, dotfiles y GNOME -> repo
git diff                       # revisa, haz commit y push
scripts/secretos.sh exportar   # crea ~/arch-secretos-FECHA.tar.gpg (pide una contraseña)
```

Copia el `.tar.gpg` a un USB. **No lo subas al repo.**

**2. En la máquina nueva**, con Arch ya instalado, red y un usuario con `sudo`:

```bash
sudo pacman -Syu --needed git
git clone https://github.com/nightwolf2908/ansible-arch-setup.git
cd ansible-arch-setup
./bootstrap.sh --secretos /ruta/arch-secretos-FECHA.tar.gpg
```

`--secretos` es opcional. Al terminar, reinicia y comprueba el resultado con `scripts/verificar.sh`.

**3. A mano**, lo que no se puede o no conviene automatizar:

- `claude`: iniciar sesión.
- `cotorra`: vincular WhatsApp con el código QR (la sesión no se copia).
- Chrome: iniciar sesión para sincronizar.
- Kali: `distrobox create --root --name kali --image docker.io/kalilinux/kali-rolling`.
- `linux-zen`: con GRUB el menú se regenera solo. Con systemd-boot, comprueba que tenga su entrada en `/boot/loader/entries`.

## Qué hace cada rol

| Rol / etiqueta | Contenido |
| --- | --- |
| `sistema` | `pacman.conf`, idioma, teclado, zona horaria, zram |
| `packages` | Actualiza e instala `packages/pacman.txt` y `extra.txt`; `intel.txt` sólo con CPU Intel |
| `usuario` | fish como shell, grupos, identidad de git, Rust, nix-direnv |
| `aur` | yay y los paquetes de `packages/aur.txt` |
| `binarios` | Compila cotorra, deepseek, pass y yt2mp3; instala qshare, rscode y linuxdeploy |
| `claude` | Claude Code con el instalador oficial |
| `dotfiles` | Archivos de `dotfiles/`; guarda copia de lo que sobrescribe |
| `gnome` | Atajos, tema, favoritos y energía (`dconf/gnome.ini`) |
| `servicios` | Servicios de systemd, arreglo de `eno1` y respaldo con rclone |

Para aplicar sólo una parte:

```bash
./bootstrap.sh --tags dotfiles,gnome
./bootstrap.sh --tags binarios -e actualizar_binarios=true   # actualiza también rscode y linuxdeploy
```

## Otra máquina por SSH

Pon su IP y usuario en `inventory.ini` y ejecuta:

```bash
ansible-playbook site.yml --ask-become-pass
```

Los secretos no se envían por esta vía: usa `scripts/secretos.sh restaurar` en el destino.

## Personalizar

- **Paquetes:** instálalos con pacman o yay y ejecuta `scripts/capturar.sh`. Las listas `extra.txt` e `intel.txt` son manuales.
- **Dotfiles:** añade la ruta a `dotfiles.txt` y captura. `@HOME@` se cambia por el home real al desplegar.
- **Binarios, servicios, idioma:** `group_vars/all.yml`.
- **Datos personales** (nombre y correo de git, respaldo): `~/.config/ansible-arch/local.yml`, según `local.example.yml`.

## Secretos

El repo es público. Claves SSH y GPG, tokens, `rclone.conf` y el almacén de `pass` sólo viajan en el archivo cifrado de `scripts/secretos.sh`. `capturar.sh` y el CI buscan patrones de claves y fallan si encuentran alguno, pero no sustituyen revisar `git diff`.
