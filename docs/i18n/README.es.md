<p align="center">
  <a href="../../assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="100" height="100" alt="agentBar" /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <a href="../../README.md">简体中文</a> &nbsp;·&nbsp; <a href="README.zh-Hant.md">繁體中文</a> &nbsp;·&nbsp; <a href="../../README.en.md">English</a> &nbsp;·&nbsp; <a href="README.ja.md">日本語</a> &nbsp;·&nbsp; <a href="README.ko.md">한국어</a><br/>
  <strong>Español</strong> &nbsp;·&nbsp; <a href="README.fr.md">Français</a> &nbsp;·&nbsp; <a href="README.de.md">Deutsch</a> &nbsp;·&nbsp; <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp;·&nbsp; <a href="README.ru.md">Русский</a>
</p>

<p align="center">
  Consulta cuánto te queda de tus cuotas de programación con IA y cuándo se renuevan desde la barra de menús de macOS o la bandeja de Windows.
</p>

<p align="center">macOS 14+ · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.2">v0.4.2</a> &nbsp; · &nbsp; Windows 10/11 · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.3">v0.4.3</a> &nbsp; · &nbsp; MIT</p>

<!-- offline-link -->
<p align="center"><a href="https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-guides.zip">Descargar las guías sin conexión y todas las capturas · ZIP</a></p>
<!-- /offline-link -->

## Descarga e instalación

| Sistema | Descarga | Instalación |
| --- | --- | --- |
| Windows 10 / 11, versión portátil preliminar | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-arm64.zip) | Elige x64 para la mayoría de los equipos Intel o AMD y ARM64 para equipos con Arm. Descomprime el ZIP en una carpeta fija y ejecuta `agentBar.exe`. |
| macOS 14 o posterior con Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.zip) | Abre el DMG o descomprime el ZIP y arrastra `agentBar.app` a Aplicaciones. |

Verifica la descarga con [macOS SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/SHA256SUMS.txt) · [Windows SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/SHA256SUMS.txt). La aplicación de Windows se distribuye sin firma. La de macOS tiene una firma local y carece de certificación de Apple. Cierra la versión anterior antes de actualizar.

## Cambiar el idioma

Ambas aplicaciones se abren en chino simplificado la primera vez y recuerdan tu elección. Los enlaces de la parte superior solo cambian el idioma de la documentación.

- **Windows** — Haz clic en el icono de la bandeja y luego en el globo de la esquina inferior izquierda. Elige **Español**. [Ver el selector](../../assets/windows/languages-es.png)
- **macOS** — Abre el icono de la barra de menús, pulsa el engranaje y elige 平台管理 → 界面语言 → Español.

## Panel de Windows

Haz clic con cualquiera de los dos botones en el icono de la bandeja para consultar el porcentaje disponible y el tiempo hasta la renovación. Cuando queda un 10 % o menos, la cifra aparece en rojo. Pulsa un servicio para consultar la hora local exacta y las cuotas de otros modelos. El panel sigue el tema del sistema y se abre en una ventana independiente si la bandeja no está disponible.

La vista predeterminada **Dos columnas** muestra juntas las cuotas de corto plazo y semanales. Para ahorrar espacio, pulsa el engranaje de arriba a la derecha y elige **Ajustes → Diseño del panel → Lista compacta**. Volverás al resumen de inmediato y la opción se conservará al reiniciar. También puedes pulsar `F10` y elegir **Diseño del panel** en el menú de Windows.

<p align="center">
  <a href="../../assets/windows/tray-es.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-es.png" width="46%" alt="Dos columnas en modo claro" /></a>
  <a href="../../assets/windows/compact-dark-es.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/compact-dark-es.png" width="46%" alt="Lista compacta en modo oscuro" /></a>
</p>

[Ajustes de diseño](../../assets/windows/settings-es.png) · [Dos columnas en modo oscuro](../../assets/windows/tray-dark-es.png) · [Lista compacta en modo claro](../../assets/windows/compact-es.png)

Capturas de la aplicación de Windows con datos de ejemplo. [Detalles por modelo](../../assets/windows/detail-es.png)

Los datos se actualizan cada tres minutos. Usa el botón de actualización a la izquierda del engranaje o `F5` para volver a consultar. Si caduca la sesión, inicia sesión en la terminal y actualiza manualmente. Pulsa `Esc` para volver atrás.

| Servicio | Primeros pasos |
| --- | --- |
| Codex | Instala la CLI de Codex con soporte para `app-server` e inicia sesión en la terminal con tu cuenta de suscripción. |
| Claude Code | Recomendamos la versión 2.1.80 o posterior. Pulsa Claude Code, elige **Conectar cuotas de Claude Code** y reinicia Claude Code. Completa una conversación con una suscripción compatible para recibir las cuotas a través de `statusLine`. |
| Antigravity | Instala agy 1.5.28 o posterior con soporte para `agy login --status` y ejecuta `agy login`. Gemini y los grupos adicionales aparecen por separado. |

Incluye las herramientas en `PATH`. Si ya existe otro comando de barra de estado, la conexión de Claude se detiene y lo conserva. Mantén el EXE en su ubicación y desconecta la integración antes de eliminarlo. Esta versión para Windows admite los tres servicios indicados.

## Barra de menús de macOS

<p align="center">
  <a href="../../assets/macos/layouts-es.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/layouts-es.png" width="762" alt="Dos columnas y lista compacta con datos de ejemplo" /></a>
</p>

[Ajustes de diseño](../../assets/macos/settings-es.png) · [Tarjetas en modo oscuro](../../assets/macos/dual-dark-es.png) · [Lista en modo claro](../../assets/macos/compact-es.png)

Por defecto, **Dos columnas** muestra juntas las cuotas de corto plazo y semanales. Para ver más servicios a la vez, pulsa el engranaje y elige **Servicios → General → Diseño del panel → Lista compacta**. El cambio se aplica al instante y se conserva al reiniciar. Las capturas usan datos de ejemplo.

Un solo icono en la barra de menús, sin ocupar espacio en el Dock. Codex, Claude Code y Antigravity vienen activados. Arriba puedes alternar entre el uso y el porcentaje restante. La barra se vuelve roja si queda un 20 % o menos. Para salir, abre el menú agentBar arriba a la izquierda.

- Pulsa el nombre del servicio para consultar el origen, la hora de lectura y la última comprobación o para actualizar solo ese servicio. Ante un fallo, la lectura anterior aparece en gris y, una vez caducada, se espera una nueva.
- Si queda un 20 % o menos de alguna cuota adicional vigente, se destaca la de menor porcentaje disponible. Pulsa el aviso para ver los detalles. No se envían notificaciones adicionales del sistema.
- En los ajustes puedes ordenar y ocultar servicios y elegir entre tema claro, oscuro o del sistema. Añade la aplicación a los ítems de inicio de macOS para abrirla al iniciar sesión.
- Las alertas están desactivadas al principio. Si las activas, se envía como máximo una por período con fecha de renovación conocida. Se excluyen saldos monetarios y lecturas antiguas o sin verificar.

### Antigravity y otros servicios

<p align="center">
  <a href="../../assets/macos/antigravity-es.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/antigravity-es.png" alt="Ejemplo de Antigravity en macOS con modelos y aviso de inicio de sesión" /></a>
</p>

Instala la CLI con `brew install --cask antigravity-cli` o actualízala con `brew upgrade --cask antigravity-cli`. En macOS se usa `agy usage --json` de agy 1.5.22 o posterior. La tarjeta principal da prioridad a Gemini. Abre los detalles para ver los demás grupos. Ante errores de red se vuelve a intentar automáticamente. Si el servicio está en pausa, copia el comando de inicio de sesión, ejecútalo en la terminal y vuelve a intentarlo desde la tarjeta. La actualización general omite los servicios en pausa. Una clave de la API de Gemini no proporciona cuotas de suscripción.

| Servicio | Configuración para Mac |
| --- | --- |
| Codex | Inicia sesión en el equipo. Se consulta la cuenta primero y se pueden usar registros locales sin conexión. |
| Claude Code | Actívalo en los ajustes. Se guarda una copia de `statusLine` y se mantiene el comando anterior. La aplicación no envía mensajes por ti. |
| DeepSeek | Introduce tu clave de API, comprueba el saldo, guarda y activa el servicio. |
| Cursor / OpenCode | Configura una clave de administración y un presupuesto de referencia, o un comando que devuelva la cuota en JSON. |
| SiliconFlow, Kimi, OpenRouter y otros | Importa una plantilla, una API HTTP o un comando. Prueba la configuración antes de guardarla. |

### Consumo local de tokens

La vista de uso suma sesiones y archivos de Codex y registros de proyectos de Claude Code. Muestra los últimos siete días por defecto. También puedes elegir hoy o los últimos 30 días. Pulsa una barra para ver un día y vuelve a pulsarla para regresar. Expande el servicio para consultar los modelos. Los tokens en caché ya se incluyen en la entrada y se cuentan una sola vez. Pueden mezclarse cuentas locales y faltar otros dispositivos, por lo que los totales pueden diferir de la factura. Al desactivar el recuento se borra el índice en memoria y siguen las consultas de cuotas.

[Consumo](../../assets/usage-light.png)

## Diagnóstico y compilación

Estos comandos consultan los servicios activos. Retira los datos personales antes de compartir los resultados.

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

**macOS** requiere las herramientas de línea de comandos de Apple con Swift 6.

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar
./scripts/run-tests.sh
./scripts/build-app.sh
./scripts/package-release.sh
```

**Windows** requiere Go 1.23 o posterior. Usa PowerShell.

```powershell
git clone https://github.com/zhixiang-luo/agentBar.git
Set-Location agentBar/Windows
go generate .
go test ./...
go build -trimpath -buildvcs=false -ldflags="-H=windowsgui -s -w" -o agentBar.exe .
```

## Privacidad y licencia

macOS guarda la configuración y las claves de API en archivos JSON en `~/.config/agentbar/`. Windows guarda el idioma y el diseño en `%APPDATA%\agentBar` y las cuotas de Claude en `%LOCALAPPDATA%\agentBar`. Protege tus archivos y copias de seguridad. El recuento se realiza en el equipo. Las consultas se envían al proveedor o al destino configurado. Usa solo comandos de confianza.

[Licencia MIT](../../LICENSE) · [Guía de Windows](../../Windows/README.md) · [Servicios](../../docs/PROVIDER_GUIDE.md) · [Arquitectura](../../docs/ARCHITECTURE.md) · [Pruebas](../../docs/TESTING.md) · [Contribuir](../../CONTRIBUTING.md) · [Cambios](../../CHANGELOG.md)
