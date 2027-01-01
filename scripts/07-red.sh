#!/usr/bin/env bash
# 07-red - WiFi de casa (una sola red fija, sin roaming).
#
# Las niñas no van a elegir entre redes: se conectan siempre a la misma,
# la de casa. Por eso no se instala NetworkManager ni ningún applet de
# selección de redes -- sería peso muerto para un problema que no existe
# aquí. Se usa wpa_supplicant + ifupdown, que ya forman parte de un
# sistema Debian base y es justo lo que el propio instalador usa cuando
# eliges WiFi durante la instalación.
#
# Si algún día hace falta moverse entre redes (llevar el portátil a otro
# sitio con WiFi distinta), esa es la señal de añadir un módulo de
# NetworkManager aparte, no de complicar este.
#
# Se ejecuta después de 05-sistema (que instala el firmware de la tarjeta)
# y antes de 10-paquetes (que necesita red para el apt-get update/install).

# Guardián: este módulo no es autónomo. Se carga con `source` desde
# install.sh, que antes ha cargado lib/comun.sh (RAIZ, taller.conf,
# ejecuta/info/...). Ejecutarlo suelto arranca un proceso nuevo sin nada de
# eso, y cada línea falla con "orden no encontrada".
if ! declare -F ejecuta >/dev/null || [ -z "${RAIZ:-}" ]; then
  echo "Este módulo no se ejecuta solo. Usa: sudo ./install.sh $(basename "${BASH_SOURCE[0]%.sh}")" >&2
  exit 1
fi

if [ -z "${SSID_WIFI:-}" ]; then
  salta "SSID_WIFI vacío en taller.conf: se omite (¿va por cable?)"
  return 0 2>/dev/null || exit 0
fi

: "${CLAVE_WIFI:?Falta CLAVE_WIFI en config/taller.conf}"

# wpasupplicant e ifupdown suelen venir ya puestos si se instaló por WiFi,
# pero no se asume: instala_lista no toca nada si ya están.
instala_lista <(printf 'wpasupplicant\nifupdown\n')

# Interfaz: la fijada en taller.conf o, si no, la primera interfaz WiFi por
# nombre predecible (wlp*, wlan*, wlx*). No se usa el paquete `iw` solo
# para esto: /sys/class/net ya lo dice sin añadir una dependencia más.
if [ -n "${INTERFAZ_WIFI:-}" ]; then
  IFAZ="$INTERFAZ_WIFI"
else
  # El "|| true" es necesario: si grep no encuentra ninguna interfaz (normal
  # en una máquina sin WiFi, como una VM), pipefail propaga ese fallo a toda
  # la tubería y, al ser una asignación simple, set -e mataría el script
  # aquí mismo sin imprimir nada -- antes de poder avisar más abajo.
  IFAZ="$(ls /sys/class/net 2>/dev/null | grep -E '^(wlp|wlan|wlx)' | head -n1 || true)"
fi
if [ -z "$IFAZ" ]; then
  avisa "No se encuentra ninguna interfaz WiFi (¿firmware de 05-sistema, o es"
  avisa "una máquina sin tarjeta WiFi, como una VM de pruebas?). Se omite el"
  avisa "resto del módulo: revisa INTERFAZ_WIFI en taller.conf si la tarjeta"
  avisa "sí existe pero con un nombre que no empieza por wlp/wlan/wlx."
  return 0 2>/dev/null || exit 0
fi

CONF_WPA="/etc/wpa_supplicant/wpa_supplicant-${IFAZ}.conf"

# wpa_passphrase calcula el PSK (el hash), así la clave en claro de
# taller.conf no acaba volcada tal cual en un fichero del sistema.
TMP_WPA="$(mktemp)"
{
  printf 'ctrl_interface=/run/wpa_supplicant\nupdate_config=1\ncountry=ES\n\n'
  wpa_passphrase "$SSID_WIFI" "$CLAVE_WIFI" | grep -v '^[[:space:]]*#psk='
} > "$TMP_WPA"
copia_si_distinto "$TMP_WPA" "$CONF_WPA" 0600
rm -f "$TMP_WPA"

# /etc/network/interfaces: la estrofa que hace que ifupdown levante la
# interfaz al arrancar y la apunte al wpa_supplicant.conf de arriba.
if grep -qF "wpa-conf $CONF_WPA" /etc/network/interfaces 2>/dev/null; then
  salta "$IFAZ ya está en /etc/network/interfaces"
else
  info "Añadiendo $IFAZ a /etc/network/interfaces"
  ejecuta bash -c 'printf "\nauto %s\niface %s inet dhcp\n    wpa-conf %s\n" "$1" "$1" "$2" >> /etc/network/interfaces' _ "$IFAZ" "$CONF_WPA"
fi

ok "WiFi de casa configurada ($SSID_WIFI en $IFAZ)"
