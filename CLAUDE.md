# Vids

Reproductor de vídeo mínimo y nativo para Mac con Apple Silicon, escrito desde cero en Swift y AppKit, sin código de terceros. Reproduce con AVFoundation y AVKit, el motor de QuickTime Player, así que solo abre los formatos que macOS trae de serie. Una ventana por vídeo, con la barra de título escondida en la imagen y los controles flotantes de QuickTime. Se cierra al cerrar su última ventana. Lo que hace y lo que no hace está en `README.md`.

## Compilar, probar e instalar

Hacen falta Xcode 26 o posterior y XcodeGen (`brew install xcodegen`). El proyecto de Xcode no está en el repositorio: cada script lo genera con `xcodegen generate` a partir de `project.yml`. Hay un solo esquema, `Vids`, con los destinos `Vids` y `VidsTests`.

- `./scripts/test.sh`: genera el proyecto y lanza las pruebas unitarias sobre una compilación Debug (datos derivados en `build/Test`). El registro entero queda en `build/Test/test.log` y, si algo falla, se ve qué prueba y por qué (también en la CI). Admite opciones de `xcodebuild`: `./scripts/test.sh -only-testing:VidsTests/WindowTests`.
- `./scripts/install.sh`: compila en Release en `build/DD`, firma, cierra el Vids que esté abierto, sustituye `/Applications/Vids.app`, la registra con `lsregister` y la abre con `--make-default` para pedir a macOS que sea la app predeterminada de MP4, MOV, M4V, AVI, TS, MPEG y 3GP. macOS pide confirmar cada formato en su propio diálogo. Con `--no-default` se salta ese último paso.
- `./scripts/package.sh`: la misma compilación y firma, comprueba la firma y deja `dist/Vids-<versión>.zip` para llevarlo a otro Mac.
- `./scripts/benchmark.sh /ruta/al/vídeo [--compare]`: compila una copia Release en `build/Bench`, reproduce el vídeo con ella y da memoria, CPU, impacto energético, despertares e hilos. Con `--compare` mide también IINA si está instalado. Antes de medir cierra cualquier Vids que esté abierto.
- `./scripts/bump-version.sh major|minor|patch`: sube la versión en `project.yml` y abre una entrada con la fecha en `CHANGELOG.md`, que hay que rellenar.
- `swift scripts/make-icon.swift`: redibuja el icono y escribe todos sus tamaños en el catálogo de recursos.

Firma: `project.yml` deja la firma del proyecto en ad hoc (`CODE_SIGN_IDENTITY: "-"`) con Hardened Runtime. `install.sh` y `package.sh` vuelven a firmar la app con la identidad de la variable `VIDS_SIGN_IDENTITY` o, si no está definida, con la primera identidad de firma de código del llavero (`security find-identity -v -p codesigning`). Si no hay ninguna, se queda la firma ad hoc.

La CI (`.github/workflows/ci.yml`) corre en cada pull request y en cada push a `main`, con Xcode 26.6: `./scripts/test.sh` y una compilación Release que falla si aparece un solo aviso.

Los scripts que compilan cargan `scripts/private-temp.sh` (el mismo fichero en todos los proyectos Swift de Iván): los temporales del compilador, XcodeGen y Xcode van a una carpeta propia de la tanda, que se borra al salir, y las copias de `build/` no quedan en «Abrir con» de Finder. Por eso nunca se lanza `xcodegen` ni `xcodebuild` a mano: siempre el script. Un script nuevo que compile lo carga también, y si tiene su propio `trap … EXIT` llama desde él a `private_temp_clean`.

## Estructura

- `project.yml`: definición del proyecto para XcodeGen (destinos, esquema, versión, firma y ajustes de compilación).
- `App/Sources/PlayerWindowController.swift`: una ventana con un vídeo: teclas, volumen, tamaño y sitio de la ventana.
- `App/Sources/PlayerView.swift`: el vídeo y sus controles flotantes (`AVPlayerView`).
- `App/Sources/VideoInfo.swift`: lo que hay que saber del fichero antes de mostrarlo: si macOS puede reproducirlo, el tamaño de la imagen y las pistas de audio y subtítulos.
- `App/Sources/WindowSizing.swift`: las cuentas del tamaño de ventana, separadas de AppKit para poder probarlas.
- `App/Sources/WindowChrome.swift`: esconde la barra de título y el puntero mientras el ratón está quieto.
- `App/Sources/DefaultPlayer.swift`: pide a macOS ser la app predeterminada.
- `App/Sources/MainMenu.swift`: los menús, hechos en código.
- `App/Resources/`: `Info.plist` y el icono.
- `Tests/`: pruebas XCTest. `Fixtures.swift` escribe vídeos pequeños con `AVAssetWriter`, así que el repositorio no contiene ningún vídeo.
- `scripts/`: los scripts de arriba.
- `CHANGELOG.md`: una entrada por versión.
- `build/`, `dist/` y `Vids.xcodeproj`: se generan y git los ignora.

## Convenciones de este proyecto

- Identificador de bundle: `com.ivanjlm.vids` (el de las pruebas, `com.ivanjlm.vids.tests`).
- La versión vive en `project.yml`: `MARKETING_VERSION` (1.2.0) y `CURRENT_PROJECT_VERSION` (3, sube de uno en uno). `Info.plist` las toma de ahí. Se cambian con `bump-version.sh`, nunca a mano. No hay etiquetas de git.
- La interfaz, los comentarios del código, el `README.md`, el `CHANGELOG.md` y los mensajes de commit están en inglés. El commit de una versión se titula «Vids 1.2.0».
- En el historial cada cambio entra por una rama y un pull request fusionado con commit de fusión.
- Solo Apple Silicon (`arm64`), macOS 15 o posterior, Swift en modo 5. AppKit a mano, sin nib ni dependencias externas.
- Los tipos que abre están en `Info.plist`, todos como visor: MPEG-4, QuickTime, M4V, AVI, MPEG, MPEG-2 (vídeo y TS), 3GP, 3G2 y DV. No declara el tipo genérico de película, así que MKV, WebM y WMV siguen abriéndose en la app que ya tuvieran. El README descarta incluir FFmpeg para reproducirlos.
- No pide ningún permiso de macOS: no tiene sandbox, ni fichero de entitlements, ni descripciones de uso en `Info.plist`.
- No guarda datos propios. Sus preferencias están en el dominio `com.ivanjlm.vids`: `AskedToBecomeDefault` (ya ofreció ser la app predeterminada), `Volume` y `WindowFrame` (sitio y tamaño de la última ventana). No tiene ventana de ajustes.
- Las pruebas se ejecutan dentro de la propia app: `AppDelegate` lo detecta por `XCTestConfigurationFilePath`. Usan ajustes propios (`Fixtures.emptySettings`), para no leer ni cambiar el volumen ni la ventana de la persona. Esos ajustes van en un fichero dentro de la carpeta de la propia prueba, que se borra al acabar: una suite de `UserDefaults` con un nombre a secas (`UserDefaults(suiteName: "algo.tests")`) deja un `.plist` en `~/Library/Preferences` que nadie quita, así que en las pruebas la suite se nombra siempre con una ruta.
- Una prueba que compruebe que algo de AppKit se libera (`testClosingAWindowFreesIt`) no puede ser `async` y mete cada caso en su `autoreleasepool`: AppKit deja la ventana que ya se ha dibujado en el pool del evento en curso y la suelta con el evento siguiente. En la app eso es un clic después; en una prueba `async` el pool es el de toda la prueba y la ventana sobrevive a cualquier espera. La prueba antigua pasaba solo cuando la ventana se cerraba antes de dibujarse, y en la CI de GitHub, más lenta, fallaba la mitad de las veces (diciembre de 2026).

## Trampas

- AVKit sigue redibujando la barra de tiempo aunque los controles estén ocultos. Por eso, desde la 1.1.0, los controles se quitan del todo mientras el vídeo se reproduce sin tocarlo y vuelven al mover el ratón o al pausar: con 4K HEVC la CPU pasó del 13 % al 3,5 %.
- La terminación automática está quitada desde la 1.1.0: con ella macOS podía cerrar Vids a mitad de un vídeo con la ventana oculta, minimizada o en otro espacio.
- `benchmark.sh` pasa `AskedToBecomeDefault` como argumento de arranque y no lo escribe en las preferencias: escrito allí, silenciaba la oferta de ser el reproductor predeterminado en un Mac que aún no la había visto (commit `3c8ed0f`).
- `benchmark.sh` deja fuera a QuickTime Player porque abre los vídeos en pausa y arrancarlo pide un permiso de automatización.
- Cambiar la app predeterminada exige siempre la confirmación de la persona en los diálogos de macOS: `--make-default` no sirve sin nadie delante. Vids pide solo los formatos que aún se abren en otra app, de uno en uno (`DefaultPlayer.swift`).
