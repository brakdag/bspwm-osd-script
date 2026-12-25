#!/bin/bash
# Instala el OSD: enlaza las configuraciones de este repo en ~/.config.
# No usa sudo ni borra nada: lo que ya exista se renombra a *.bak-FECHA.
# Se puede ejecutar varias veces.

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P) || exit 1
CONFIG=$HOME/.config    # bspwmrc y sxhkdrc usan esta ruta
STAMP=$(date +%Y%m%d-%H%M%S)
warnings=0

ok()   { printf '  \e[32m✔\e[0m %s\n' "$1"; }
warn() { printf '  \e[33m!\e[0m %s\n' "$1"; warnings=$((warnings + 1)); }
die()  { printf '  \e[31m✘\e[0m %s\n' "$1" >&2; exit 1; }

((EUID == 0)) && die "Ejecutalo con tu usuario, sin sudo."

echo "Dependencias"
missing=()
while read -r cmd pkg; do
    command -v "$cmd" >/dev/null || missing+=("$pkg")
done <<'LIST'
bspwm bspwm
sxhkd sxhkd
dunstify dunst
pactl pulseaudio-utils
busctl systemd
nmcli network-manager
flock util-linux
picom picom
feh feh
rofi rofi
alacritty alacritty
dmenu_run suckless-tools
scrot scrot
fc-list fontconfig
LIST
if ((${#missing[@]})); then
    warn "Faltan programas. En Debian: sudo apt install ${missing[*]}"
else
    ok "Todos los programas están instalados"
fi
if [[ $(fc-list ":family=MesloLGM Nerd Font Mono" family 2>/dev/null) ]]; then
    ok "Fuente MesloLGM Nerd Font Mono"
else
    warn "Falta la fuente MesloLGM Nerd Font Mono (Meslo, en nerdfonts.com)"
fi

echo "Enlaces"
mkdir -p "$CONFIG" || die "No se pudo crear $CONFIG"
for name in bspwm sxhkd dunst picom; do
    src=$REPO/$name dst=$CONFIG/$name
    if [[ $(readlink -f "$dst") == "$src" ]]; then
        ok "$dst ya apunta al repo"
        continue
    fi
    if [[ -e $dst || -L $dst ]]; then
        mv -T "$dst" "$dst.bak-$STAMP" || die "No se pudo respaldar $dst"
        ok "Respaldo: $dst.bak-$STAMP"
    fi
    ln -s "$src" "$dst" || die "No se pudo enlazar $dst"
    ok "$dst -> $src"
done

echo "Notificaciones"
# Si hay varios programas de notificaciones, D-Bus podría elegir otro.
# El archivo del usuario tiene prioridad sobre los del sistema.
system_service=/usr/share/dbus-1/services/org.knopwob.dunst.service
user_service=$HOME/.local/share/dbus-1/services/org.freedesktop.Notifications.service
if [[ -e $user_service ]]; then
    if grep -q '^Exec=.*dunst' "$user_service"; then
        ok "dunst ya es el servicio de notificaciones"
    else
        warn "$user_service apunta a otro programa; no se modificó"
    fi
elif [[ -e $system_service ]]; then
    mkdir -p "${user_service%/*}" && cp "$system_service" "$user_service" &&
        ok "dunst es el servicio de notificaciones" ||
        warn "No se pudo crear $user_service"
else
    warn "No se encontró $system_service (¿dunst instalado?)"
fi
if [[ -e /usr/lib/systemd/user/xfce4-notifyd.service ]]; then
    systemctl --user mask xfce4-notifyd.service >/dev/null 2>&1 &&
        ok "xfce4-notifyd bloqueado para tu usuario" ||
        warn "No se pudo bloquear xfce4-notifyd"
fi

echo "Este equipo"
source "$REPO/bspwm/scripts/osd.conf"
if [[ -e /sys/class/backlight/$BACKLIGHT ]]; then
    read -r max < "/sys/class/backlight/$BACKLIGHT/max_brightness"
    ok "Brillo: $BACKLIGHT (máximo $max, salto $BRIGHTNESS_STEP)"
    ((BRIGHTNESS_STEP * 100 / max >= 1 && BRIGHTNESS_STEP * 100 / max <= 20)) ||
        warn "Ajustá BRIGHTNESS_STEP en osd.conf (sugerido: $((max / 20 > 0 ? max / 20 : 1)))"
else
    warn "No existe el panel $BACKLIGHT. Poné en BACKLIGHT (osd.conf) uno de: $(ls /sys/class/backlight 2>/dev/null | xargs)"
fi
if [[ -e $BATTERY_PATH/capacity ]]; then
    ok "Batería: $BATTERY_PATH"
else
    warn "No existe $BATTERY_PATH: el brillo se mostrará sin batería. Ver BATTERY_PATH en osd.conf"
fi
wallpaper=$(sed -n "s/^feh .*'\(.*\)'.*/\1/p" "$REPO/bspwm/bspwmrc")
[[ -z $wallpaper || -e $wallpaper ]] ||
    warn "No existe el fondo de pantalla de bspwmrc: $wallpaper"

# dunst se puede recargar en caliente. sxhkd no: si llega una tecla durante la
# recarga, puede dejar el teclado trabado.
pgrep -u "$EUID" -x dunst >/dev/null && dunstctl reload

echo
if ((warnings)); then echo "Instalado, con $warnings aviso(s) para revisar (!)."
else echo "Instalado."; fi
echo "Para aplicarlo todo, cerrá la sesión y entrá eligiendo bspwm."
