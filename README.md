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
- `dunst/dunstrc` - Estilo del OSD y de las notificaciones.
- `picom/picom.conf` - Compositor, necesario para la transparencia del OSD.
- `install.sh` - Instalador.

## Instalación

```bash
git clone git@github.com:brakdag/bspwm-osd-script.git ~/tv_osd_workspace
cd ~/tv_osd_workspace
./install.sh
```

`install.sh` no usa `sudo` y se puede ejecutar varias veces:

1. Avisa qué programas o fuentes faltan y muestra el comando `apt` para instalarlos.
2. Enlaza `bspwm/`, `sxhkd/`, `dunst/` y `picom/` en `~/.config/`. Si ya existían, los renombra a `*.bak-FECHA`.
3. Deja a dunst como único servicio de notificaciones y bloquea `xfce4-notifyd` si está instalado.
4. Revisa el panel de brillo, la batería y el fondo de pantalla, y avisa qué ajustar en `osd.conf`.

No mover ni borrar la carpeta del repo después de instalar: las configuraciones son enlaces a ella. Si se mueve, volver a ejecutar `./install.sh`.

## Solución de problemas

- **Reiniciar el daemon de canales:** `pkill -f bspwm_osd.sh; ~/.config/bspwm/scripts/bspwm_osd.sh & disown`
- **Recargar atajos:** `pkill -USR1 -x sxhkd` (sin tocar el teclado mientras tanto: una tecla en ese instante puede dejarlo trabado)
- **Teclado trabado tras recargar atajos:** `xmodmap -e "keycode 248 = NoSymbol"` despierta a sxhkd. Sin teclado, reiniciar la sesión.
- **Recargar dunst:** `dunstctl reload`
- **Ver qué programa muestra las notificaciones:** `busctl --user status org.freedesktop.Notifications`
