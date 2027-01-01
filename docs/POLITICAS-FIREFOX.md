# Políticas de Firefox del taller

Firefox (`firefox-esr`) admite un fichero de políticas empresariales que
bloquea opciones de configuración a nivel de sistema, fuera del alcance de
cualquier cuenta que lo use. El taller lo usa para que Firefox respete los
mismos principios que el resto de la máquina: sin telemetría, sin cuentas en
la nube, fricción cero al abrir, y para darle a una niña de 7-8 años un
navegador donde hay menos cosas con las que se pueda hacer daño sin querer.

El fichero vive en [`skel-etc/firefox-esr/policies/policies.json`](../skel-etc/firefox-esr/policies/policies.json)
y lo despliega `30-escritorio.sh` a `/etc/firefox-esr/policies/policies.json`
junto con el resto de `skel-etc/` — no hace falta ningún paso manual ni
módulo aparte. Al ser un fichero de sistema, aplica a las tres cuentas
(las niñas y la compartida) por igual, y sobrevive a crear cuentas nuevas.

## Qué configura y por qué

| Política | Qué hace | Por qué |
|---|---|---|
| `DisableTelemetry`, `DisableFirefoxStudies` | Apaga la telemetría y los "estudios" (Normandy/Shield) de Mozilla | Mismo principio que el resto del taller: sin recogida de datos |
| `DisableFirefoxAccounts` | Quita la opción de iniciar sesión / Sync | Sin cuentas en la nube — el trabajo vive en la máquina, no en un servidor de Mozilla |
| `DisablePocket` | Quita las recomendaciones patrocinadas de la pestaña nueva | Son contenido externo, no elegido por el taller, con su propia telemetría |
| `DisableAppUpdate` | Firefox no se autoactualiza por su cuenta | La actualiza `apt` vía `05-sistema.sh`. Si Firefox se actualizara por su lado, el repositorio dejaría de ser la fuente de verdad sobre qué versión hay instalada (mismo razonamiento que la instalación de Debian, ver `INSTALACION-DEBIAN.md`) |
| `DisablePrivateBrowsing` | Quita la navegación privada | En cuentas compartidas y con contraseña trivial, la navegación privada no protege nada y solo añade una opción confusa en el menú |
| `OfferToSaveLogins` | No ofrece guardar contraseñas | Las cuentas son compartidas/triviales (PIN de cuatro dígitos); guardar contraseñas de terceros ahí no tiene sentido y puede acabar filtrando credenciales de un niño a otro |
| `BlockAboutConfig` | Bloquea la página `about:config` | Evita que un cambio de configuración interna, hecho sin querer, rompa el navegador a media sesión de 30 minutos |
| `DisableSecurityBypass` | No se puede saltar un aviso de certificado inválido ni de sitio malicioso con un clic | A los 7-8 años no hay criterio para decidir si "continuar de todos modos" es seguro; aquí no se les da la opción |
| `DNSOverHTTPS: false` | Firefox resuelve nombres de dominio con el DNS del router de casa, no con un proveedor en la nube (Cloudflare por defecto) | Evita desviar tráfico a un tercero sin que nadie lo haya decidido, y mantiene la resolución de nombres consistente con el resto del sistema |
| `ExtensionSettings` (`installation_mode: blocked`) | No se pueden instalar extensiones | Menos superficie para que algo se rompa o se cuele algo no revisado |
| `SearchEngines` | Fuerza un único motor de búsqueda, con `safe=active` añadido a la URL de Google, y bloquea añadir otros | Aproximación de "búsqueda segura" — Firefox no tiene una política de SafeSearch genérica como Chrome, así que se consigue incrustando el parámetro en la plantilla de búsqueda |
| `NoDefaultBookmarks` | Quita los marcadores de fábrica de Mozilla (Getting Started, etc.) | Limpia el sitio para los marcadores propios del taller |
| `Homepage` (`about:home`, bloqueada) | Fija la página de inicio y evita que se pueda cambiar desde el menú | Fricción cero: no hay que decidir ni configurar nada al abrir |
| `OverrideFirstRunPage`, `OverridePostUpdatePage` | Vacía las páginas de bienvenida / "qué hay de nuevo" | Son las que más roban los primeros 90 segundos de una sesión de 30 minutos — la misma lógica de fricción cero que ya aplica el resto de `30-escritorio.sh` al escritorio XFCE |
| `PopupBlocking` (bloqueada a `true`) | Bloquea ventanas emergentes | Reduce la superficie de distracción y de anuncios inesperados |

**Deliberadamente fuera de esta lista:**

- **Las herramientas de desarrollador (F12)** no se desactivan. A los 7-8 años
  no pintan nada, pero el itinerario del taller apunta a que, con los años,
  lleguen a escribir sus propios programas — y podrían hacer falta en un
  tramo posterior. Desactivarlas ahora sería una decisión difícil de
  deshacer sin que alguien se acuerde de por qué estaba puesta.
- **Un filtro de contenido o lista de dominios bloqueados** (`WebsiteFilter`).
  El taller no lo usa: para esta edad, con sesiones acompañadas, un filtro
  a nivel de DNS o de red se rompe con portales cautivos y es un punto más
  de fallo justo en los 30 minutos de sesión. Kiwix (ver
  `INSTALACION-DEBIAN.md`, apartado 7) cubre la consulta sin conexión y sin
  problema de filtrado; Firefox queda para cuando haga falta internet de
  verdad, con supervisión al lado.

## Recursos del colegio: añadir marcadores

El fichero no trae marcadores a páginas del colegio porque el repositorio no
sabe cuáles son. Para añadirlos, edita
`skel-etc/firefox-esr/policies/policies.json` y mete una clave
`ManagedBookmarks` dentro de `"policies"`:

```json
"ManagedBookmarks": [
  {
    "toplevel_name": "Recursos del colegio"
  },
  {
    "name": "Nombre del recurso",
    "url": "https://www.colegio.ejemplo/recurso"
  }
]
```

Los marcadores gestionados (`ManagedBookmarks`) salen en su propia carpeta
de la barra de marcadores y las niñas no pueden editarlos ni borrarlos —
evita el "se me ha perdido el enlace" y el "lo he borrado sin querer".

Tras editar el fichero, relanza el módulo de escritorio para que se
despliegue:

```bash
sudo ./install.sh 30-escritorio
```

(`copia_si_distinto` solo copia si el contenido ha cambiado, así que
relanzar el módulo entero es seguro y no toca nada más.)

## Verificarlo en la máquina

Abre `about:policies` en Firefox. Esa página dice si `policies.json` se
leyó correctamente y lista las políticas activas; si hay un error de
sintaxis o de ruta, lo indica ahí en vez de aplicar el fichero a medias.

Si no aparece nada, comprueba que el fichero está en
`/etc/firefox-esr/policies/policies.json`. El empaquetado de Debian para
`firefox-esr` usa esa ruta; si en algún momento cambia o se prueba con el
paquete `firefox` (no ESR) en vez de `firefox-esr`, la ruta equivalente es
`/etc/firefox/policies/policies.json`.

## Si hace falta cambiar algo

La configuración vive en datos (`skel-etc/firefox-esr/policies/policies.json`),
no en un script — mismo principio que `config/taller.conf` y
`config/paquetes-*.txt`. Para cambiar una política, edita el JSON y relanza
`sudo ./install.sh 30-escritorio`; no hace falta tocar bash. La lista
completa de políticas disponibles está en
<https://mozilla.github.io/policy-templates/>.
