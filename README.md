# TV OSD - Sistema de On-Screen Display estilo CRT de los 90

OSD ligero para bspwm que imita los menús en pantalla de los televisores CRT de los 90: canal (escritorio), volumen, mute, brillo con batería y red.

## Cómo funciona

- `bspwmrc` inicia `bspwm_osd.sh` sin argumentos: queda escuchando a bspwm y muestra el canal al cambiar de escritorio. Solo puede haber una instancia.
- `sxhkd` llama a `bspwm_osd.sh <acción>` con cada tecla.
- dunst dibuja el OSD. El script se identifica como `tv-osd`, y la regla `[tv_osd]` de `dunstrc` le da la letra grande sin fondo. Las demás notificaciones usan letra normal.

## Dependencias

`bspwm`, `sxhkd`, `dunst` (con `dunstify`), `pactl`, `busctl` (systemd), `nmcli`, `flock`, un compositor (`picom`) para la transparencia y una fuente Nerd Font (Meslo).

## Teclas del OSD

| Tecla | Acción |
|---|---|
| Volumen +/- | Sube o baja 5 %, con tope en 150 % |
| Mute | Silencia o restaura |
| F9 / F10 | Baja o sube el brillo |
| super + n | Red conectada |

El brillo baja en saltos normales hasta el 10 % y desde ahí en saltos de 1 %. Llega a 0 a propósito, para dejar la pantalla a oscuras sin apagar el monitor.

El brillo se cambia a través de logind, que se lo permite al usuario de la sesión activa: no hace falta `sudo`, `brightnessctl` ni reglas udev.

## Archivos

- `bspwm/scripts/bspwm_osd.sh` - Script OSD.
- `bspwm/scripts/osd.conf` - Saltos, límites, duración y rutas del hardware.
- `bspwm/bspwmrc` - Configuración de bspwm.
- `sxhkd/sxhkdrc` - Atajos de teclado.
- `~/.config/dunst/dunstrc` - Estilo (fuera del repo).

## Instalación

```bash
ln -s ~/tv_osd_workspace/bspwm ~/.config/bspwm
ln -s ~/tv_osd_workspace/sxhkd ~/.config/sxhkd
```

Agregar al final de `~/.config/dunst/dunstrc`:

```ini
[tv_osd]
    appname = "tv-osd"
    background = "#00000000"
    format = "<span font_desc='MesloLGM Nerd Font Mono Bold 40'>%s</span>"
```

Si también está instalado `xfce4-notifyd`, dejar a dunst como único servicio de notificaciones:

```bash
mkdir -p ~/.local/share/dbus-1/services
cp /usr/share/dbus-1/services/org.knopwob.dunst.service ~/.local/share/dbus-1/services/org.freedesktop.Notifications.service
systemctl --user mask xfce4-notifyd.service
```

## Solución de problemas

- **Reiniciar el daemon de canales:** `pkill -f bspwm_osd.sh; ~/.config/bspwm/scripts/bspwm_osd.sh & disown`
- **Recargar atajos:** `pkill -USR1 -x sxhkd`
- **Recargar dunst:** `dunstctl reload`
- **Ver qué programa muestra las notificaciones:** `busctl --user status org.freedesktop.Notifications`
