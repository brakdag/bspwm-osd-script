#!/bin/bash
# OSD estilo TV CRT de los 90 para bspwm.
#   sin argumentos: daemon que muestra el canal al cambiar de escritorio
#   con argumento:  una acción (la llama sxhkd)

source "${BASH_SOURCE[0]%/*}/osd.conf"

# osd ETIQUETA TEXTO [URGENCIA]
# La etiqueta hace que cada OSD se reemplace solo a sí mismo, sin usar IDs
# que podrían pertenecer a notificaciones de otras aplicaciones.
# El estilo se define en dunstrc, en la regla [tv_osd].
osd() {
    dunstify -a tv-osd -h "string:x-dunst-stack-tag:tv-osd-$1" \
        -h int:transient:1 -u "${3:-normal}" -t "$DURATION_MS" -- "$2"
}

# bar VALOR MÁXIMO -> deja la barra en $BAR
bar() {
    local i blocks=$(( $1 * BAR_LENGTH / $2 ))
    BAR=""
    for ((i = 0; i < BAR_LENGTH; i++)); do
        if ((i < blocks)); then BAR+="▰"; else BAR+="▱"; fi
    done
}

# --- Volumen ---

# Deja el volumen actual (en %) en $VOL
read_volume() {
    VOL=$(LC_ALL=C pactl get-sink-volume @DEFAULT_SINK@) || return
    [[ $VOL =~ ([0-9]+)% ]] && VOL=${BASH_REMATCH[1]}
}

show_volume() {
    local text
    bar "$VOL" "$MAX_VOLUME"
    printf -v text '󰖀 %s %3d%%' "$BAR" "$VOL"
    osd volume "$text"
}

change_volume() {
    pactl set-sink-mute @DEFAULT_SINK@ 0 &
    if ! pactl set-sink-volume @DEFAULT_SINK@ "$1" || ! read_volume; then
        osd volume "Error en volumen" critical
        return 1
    fi
    if ((VOL > MAX_VOLUME)); then
        pactl set-sink-volume @DEFAULT_SINK@ "$MAX_VOLUME%"
        VOL=$MAX_VOLUME
    fi
    wait
    show_volume
}

toggle_mute() {
    pactl set-sink-mute @DEFAULT_SINK@ toggle
    if [[ $(LC_ALL=C pactl get-sink-mute @DEFAULT_SINK@) == *yes ]]; then
        osd volume "🔇 MUTE" critical
    else
        read_volume && show_volume
    fi
}

# --- Brillo ---

# change_brightness +1|-1. Llega a 0 a propósito: sirve para apagar la luz.
change_brightness() {
    local dir=/sys/class/backlight/$BACKLIGHT cur max new step text
    read -r cur < "$dir/brightness" && read -r max < "$dir/max_brightness" || {
        osd brightness "Error en brillo" critical
        return 1
    }

    step=$BRIGHTNESS_STEP
    ((cur * 100 / max <= FINE_PERCENT)) && step=$((max / 100))
    new=$((cur + $1 * step))
    ((new < 0)) && new=0
    ((new > max)) && new=$max

    # logind permite cambiar el brillo al usuario de la sesión, sin sudo
    if ! busctl call org.freedesktop.login1 \
        /org/freedesktop/login1/session/auto org.freedesktop.login1.Session \
        SetBrightness ssu backlight "$BACKLIGHT" "$new"; then
        osd brightness "Error en brillo" critical
        return 1
    fi

    read_battery
    bar "$new" "$max"
    printf -v text '%s☀️ %s %3d%%' "$BATTERY" "$BAR" $((new * 100 / max))
    osd brightness "$text"
}

# Deja "icono NN% " en $BATTERY (vacío si no hay batería)
read_battery() {
    local cap status icons=(󰁺 󰁻 󰁼 󰁽 󰁾 󰁿 󰂀 󰂁 󰂂 󰁹)
    BATTERY=""
    read -r cap 2>/dev/null < "$BATTERY_PATH/capacity" || return
    read -r status < "$BATTERY_PATH/status"
    local i=$(( cap > 0 ? (cap - 1) / 10 : 0 ))
    BATTERY="${icons[i]} $cap%"
    [[ $status == Charging ]] && BATTERY+="⚡"
    BATTERY+=" "
}

# --- Red ---

show_network() {
    local name
    name=$(nmcli -t -f TYPE,NAME con show --active | grep -vm1 '^loopback:')
    if [[ $name ]]; then
        osd network " ${name#*:}"
    else
        osd network "📵 SIN SEÑAL"
    fi
}

# --- Canales ---

run_daemon() {
    local id name glyphs=("" ➊ ➋ ➌ ➍ ➎ ➏ ➐ ➑ ➒ ❿)
    local -A names

    # Una sola instancia. La espera cubre el reinicio de bspwm, cuando el
    # daemon anterior todavía puede estar cerrándose.
    exec 9> "${XDG_RUNTIME_DIR:-/tmp}/bspwm_osd.lock"
    flock -w 2 9 || exit 0

    while read -r _ _ id; do
        # El nombre de cada escritorio se consulta una sola vez
        [[ ${names[$id]} ]] || names[$id]=$(bspc query -D -d "$id" --names)
        name=${names[$id]}
        [[ $name =~ ^([1-9]|10)$ ]] && name=${glyphs[name]}
        osd desktop "$name"
    done < <(exec bspc subscribe desktop_focus 9>&-)
}

case "${1:-daemon}" in
    volume-up)       change_volume "+$VOLUME_STEP%" ;;
    volume-down)     change_volume "-$VOLUME_STEP%" ;;
    mute)            toggle_mute ;;
    brightness-up)   change_brightness 1 ;;
    brightness-down) change_brightness -1 ;;
    network)         show_network ;;
    daemon)          run_daemon ;;
    *) echo "Uso: ${0##*/} [volume-up|volume-down|mute|brightness-up|brightness-down|network|daemon]" >&2
       exit 2 ;;
esac
