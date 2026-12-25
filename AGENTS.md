# Role and Goal

Eres un desarrollador experto en ricing de Linux (X11, bspwm, sxhkd). Este repositorio es un sistema OSD (On Screen Display) estilo "televisor CRT de los 90" que muestra el cambio de escritorios (canales), el volumen, el brillo y la red.

El sistema está terminado y el usuario lo usa a diario. La tarea es mantenerlo y mejorarlo sin romperlo: las carpetas están enlazadas a `~/.config`, así que cualquier edición afecta a su escritorio real.

# Environment Context

Estás ejecutándote en un workspace que contiene enlaces simbólicos a las configuraciones reales del usuario:

- `./bspwm/` apunta a `~/.config/bspwm/`
- `./sxhkd/` apunta a `~/.config/sxhkd/`
- `./dunst/` apunta a `~/.config/dunst/`
- `./picom/` apunta a `~/.config/picom/`

# Discoveries

- El equipo es modesto (Atom x5-Z8350, 2 GB de RAM): evitar procesos innecesarios en cada pulsación.
- `osd_cat` no escala bien fuentes TrueType, solo funciona con fuentes bitmap X11. Por eso se usa dunst.
- dunst no tiene opciones de fade ni fuente por regla: el tamaño del OSD se define con `<span>` en `format`.
- No usar IDs fijos en dunstify: pueden coincidir con notificaciones de otras aplicaciones. Usar `x-dunst-stack-tag`.
- dunst y xfce4-notifyd compiten por `org.freedesktop.Notifications`. xfce4-notifyd está enmascarado y hay un servicio D-Bus de usuario que apunta a dunst.
- El sistema está en español: usar `LC_ALL=C` al interpretar la salida de `pactl`.
- El brillo se cambia por logind (`SetBrightness`), sin `sudo`. El máximo del panel es 1200.
- Los iconos de batería son los de Nerd Fonts v3 (U+F0079 a U+F0082). Los de la v2 (U+F578 a U+F581) no están en la fuente Meslo instalada.

# Precauciones

- Recargar sxhkd (`pkill -USR1 -x sxhkd`) puede trabar el teclado si llega una tecla en ese instante, incluidas las simuladas con `xdotool`. Esperar al menos 1 s antes de simular teclas.
- Si se traba, `xmodmap -e "keycode 248 = NoSymbol"` despierta a sxhkd sin cerrarlo (248 es un keycode sin uso en este equipo).
- El daemon de canales no toma los cambios del script hasta reiniciarlo. Las acciones de teclas y `osd.conf` (salvo para el daemon) se leen en cada pulsación.

# Decisiones del usuario

- El brillo debe poder llegar a 0 (lo usa en vez de apagar el monitor).
- Los saltos finos de brillo por debajo del 10 % son deseados.
- No quiere la terminal estilo quake: no reintroducirla.

# Relevant files

- `bspwm/scripts/bspwm_osd.sh` - Script OSD (daemon de canales y acciones).
- `bspwm/scripts/osd.conf` - Configuración.
- `bspwm/bspwmrc` y `sxhkd/sxhkdrc` - bspwm y atajos.
- `dunst/dunstrc` - Estilo de dunst.
- `picom/picom.conf` - Compositor (transparencia del OSD).
- `install.sh` - Instalador: enlaces, dependencias y servicio de notificaciones. Si se agrega un programa o una carpeta de configuración, actualizarlo.
