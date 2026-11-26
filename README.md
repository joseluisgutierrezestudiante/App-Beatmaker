# MONOLITO BEATS

Caja de ritmos de 16 pasos hecha en Flutter como proyecto académico del módulo de Desarrollo de Aplicaciones Móviles.

**Estudiante:** Joseluis Gutierrez Machado  
**Programa:** Técnico laboral en competencias de desarrollo de software  
**Herramientas:** Flutter · Dart · Android Studio  
**Enfoque:** Aprender Haciendo

---

## De qué trata

MONOLITO BEATS es una drum machine para Android con la que se puede armar un beat usando pads y un secuenciador de 16 pasos, guardar varios patrones, encadenarlos en modo canción y exportar el resultado como archivo WAV.

La idea del proyecto fue reunir en una sola aplicación varios temas del curso: reproducción de audio, estado reactivo, persistencia local, manejo de archivos, permisos del dispositivo, notificaciones, autenticación con token y pruebas automatizadas. La app también incluye un backend pequeño de práctica, hecho en Dart, para el inicio de sesión y la consulta del estado del servidor.

---

## Funcionalidades

### Estudio y pads
- 6 pistas fijas: Kick, Snare, Hi-Hat, Clap, Tom y Shaker.
- 8 bancos de pads (A–H) con 16 sonidos cada uno.
- Los bancos reutilizan las 6 muestras WAV incluidas en `assets/sounds/`; no se cargan samples externos en los pads.
- Reproducción de pads con grupos de choke para que algunos sonidos se corten entre sí.

### Secuenciador
- 16 pasos por patrón, en compás de 4/4.
- Tempo ajustable entre 60 y 200 BPM.
- Reproducir, pausar y detener.
- Toque para activar un paso y pulsación larga para acentuarlo.
- Mute y solo por pista.
- Indicador visual del paso que está sonando.
- Deshacer y rehacer (hasta 50 cambios).
- Botones para cargar un patrón de demostración o borrar el actual.

### Patrones y modo canción
- Se pueden crear, renombrar y borrar patrones.
- Cada patrón guarda su propia matriz de pasos y acentos.
- En modo canción los patrones se encadenan automáticamente al terminar cada vuelta.
- El último patrón no se puede borrar.

### Persistencia local
- Los patrones, nombres, BPM y modo canción se guardan con `shared_preferences`.
- El guardado se hace con un pequeño retardo después de cada edición para no escribir en cada toque.
- Al abrir la app se restaura la última sesión guardada.

### Exportar e importar audio
- Exporta el patrón actual a un WAV PCM mono de 44.1 kHz y 16 bits.
- El WAV incluye una pasada completa del patrón más la cola natural de los sonidos.
- Se comparte con el menú del sistema mediante `share_plus`.
- El archivo exportado lleva la sesión (patrones, BPM, nombres) dentro de un chunk propio llamado `MONO`.
- Al importar un WAV generado por la app se recupera el patrón desde ese chunk.
- Un WAV que no tenga el chunk `MONO` se rechaza como sesión, aunque sea un WAV válido.

### Grabación de muestras
- Grabación desde el micrófono con una duración máxima de 60 segundos.
- Las grabaciones se guardan como WAV en la carpeta de documentos de la app.
- Se pueden reproducir, compartir y borrar desde la hoja de grabación.
- Las grabaciones no se asignan todavía a los pads ni se suben a ningún servidor.

### Recordatorios
- Recordatorio diario a la hora que elija el usuario.
- Recordatorio rápido para dentro de 10 minutos.
- Usa `flutter_local_notifications`, `timezone` y `flutter_timezone`.
- En Android las notificaciones programadas son inexactas, así que el aviso puede llegar con algunos minutos de diferencia.

### Autenticación
- Pantalla de login con correo y contraseña.
- El backend devuelve un JWT que se guarda en `flutter_secure_storage`.
- Al iniciar, la app intenta restaurar la sesión desde el token guardado.
- Si el token expiró o el backend responde 401, se cierra la sesión y se limpia el token.
- Desbloqueo con biometría usando `local_auth` y el token ya guardado.
- Botón **Entrar en modo local** para usar el estudio sin backend ni JWT, pensado para demostraciones. El modo local se recuerda entre aperturas; para volver al login se cierra la sesión desde el estudio.
- Los roles y permisos del JWT solo se usan para mostrar u ocultar opciones en la interfaz; la validación real debe hacerla el backend.

### Backend y conectividad
- Tarjeta de estado del servidor en la pestaña “MORE”, con caché local de 5 minutos.
- Tarjeta de conectividad con el estado de la red y los cambios pendientes.
- Cola de cambios offline con `sqflite` y botón manual de sincronización.
- La cola está implementada y probada, pero por ahora ninguna operación del estudio la usa automáticamente: los patrones viven solo en el dispositivo.

### Interfaz
- Tema oscuro de estudio con una paleta propia.
- Pantalla de login adaptable a móvil y escritorio.
- Navegación inferior con cinco pestañas: PAD, SAMPLE, SEQ, LOOP y MORE.
- Mensajes y textos de la interfaz en español.

---

## Arquitectura

La app no usa router ni un paquete externo de gestión de estado. Las dependencias se construyen a mano en `lib/main.dart` y el estado se maneja con `ChangeNotifier` + `AnimatedBuilder`.

El flujo principal es:

```text
main.dart
  -> AuthGate
     -> LoginScreen (sin sesión)
     -> BeatmakerScreen (con sesión)
        -> StudioController
        -> ReminderController
        -> ApiController
        -> StudioShell con las cinco pestañas
```

`AuthGate` envuelve el estudio con una clave basada en la sesión. Cuando se cierra la sesión, el estudio se desmonta y con él se liberan el temporizador del secuenciador y los controladores.

### Estructura del proyecto

```text
lib/
├── audio/           # Reproducción de samples, renderizado WAV y chunk MONO
├── auth/            # Login, JWT, almacenamiento seguro, biometría y AuthGate
├── config/          # URL base y timeout de la API
├── controllers/     # Estudio, grabación, recordatorios, API, red y sincronización
├── models/          # Patrones, bancos de pads y modelos REST
├── sequencer/       # Motor del secuenciador de 16 pasos
├── services/        # Cliente REST, grabadora, caché y cola offline
├── storage/         # Persistencia de patrones y reexportación de la cola
├── ui/              # Pantallas, vistas, widgets y tema
└── main.dart        # Punto de entrada y construcción de dependencias

backend/
├── bin/server.dart  # Servidor local de práctica
└── pubspec.yaml

test/                # Pruebas unitarias y de widgets
assets/sounds/       # Seis muestras WAV de batería
```

---

## Requisitos

- Flutter estable con Dart 3.13.7 o superior.
- Android Studio o VS Code con los plugins de Flutter y Dart.
- Emulador de Android o dispositivo físico con depuración USB.
- Para el backend, el SDK de Dart que viene con Flutter.
- Para compilar plugins en Windows puede hacer falta activar el Modo Desarrollador (symlinks).

La plataforma principal es Android. El proyecto también tiene carpetas para iOS, web y Windows, pero algunas funciones nativas dependen de plugins que no se comportan igual en todas las plataformas.

---

## Cómo ejecutarlo

### 1. Instalar dependencias

```bash
flutter pub get
```

### 2. Levantar el backend (opcional si usas el modo local)

El login con correo y contraseña necesita el backend local. En otra terminal:

```bash
cd backend
dart pub get
dart run bin/server.dart
```

El servidor escucha en `http://localhost:8080` y ofrece:

- `GET /` y `GET /health`: estado del servicio.
- `POST /login`: inicio de sesión de práctica.

El login de desarrollo acepta cualquier correo con `@` y cualquier contraseña no vacía. Por ejemplo:

```text
Correo: estudiante@correo.com
Contraseña: 1234
```

No hay base de datos de usuarios. El servidor firma un JWT de 12 horas con una clave de desarrollo incluida en el código, así que no debe usarse tal cual en producción.

Si no quieres levantar el backend, en la pantalla de acceso pulsa **Entrar en modo local**. Ese modo abre el estudio directamente, recuerda la elección para las próximas aperturas y sirve para presentar la app, pero no crea una sesión JWT ni valida credenciales. Para volver a la pantalla de login, usa el botón de cerrar sesión del estudio.

### 3. Ejecutar la app

Emulador de Android:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

Windows o simulador de iOS:

```bash
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

Dispositivo físico:

```bash
flutter run --dart-define=API_BASE_URL=http://IP_DE_TU_PC:8080
```

En ese caso el teléfono y la computadora deben estar en la misma red, y el firewall tiene que permitir el puerto 8080.

Si no se pasa `API_BASE_URL`, la app usa `http://10.0.2.2:8080` en Android y `http://localhost:8080` en las demás plataformas. El manifest de depuración permite HTTP sin cifrar para trabajar con el backend local; una compilación de release debe apuntar a un backend con HTTPS.

### 4. Verificar el proyecto

```bash
flutter analyze
flutter test
```

`flutter analyze` debe terminar sin errores, advertencias ni avisos. Las pruebas se pueden ejecutar completas o una sola:

```bash
flutter test
flutter test test/widget_test.dart
```

Al momento de esta entrega hay 69 pruebas y todas pasan.

Las pruebas cubren, entre otras cosas:

- Lógica de patrones, acentos y JSON.
- Persistencia de patrones con `shared_preferences`.
- Motor del secuenciador, mute, solo y límites de BPM.
- Renderizado WAV y lectura del chunk `MONO`.
- Cliente REST, errores tipados y manejo del 401.
- Autenticación, restauración de sesión y biometría.
- Configuración de la API, caché y cola offline.
- Pantalla de login y flujo principal del beatmaker.

---

## Problemas comunes

**El login falla o no conecta.** Verifica que el backend esté corriendo. En el emulador de Android la computadora se ve como `10.0.2.2`, no como `localhost`. En un teléfono físico usa la IP de la computadora y revisa el firewall. Si solo necesitas mostrar el estudio, usa **Entrar en modo local**.

**Aparece “Waiting for another flutter command...”.** Suele haber un `flutter run` anterior reteniendo el bloqueo. Cierra esa ejecución o define `FLUTTER_ALREADY_LOCKED=true` antes de ejecutar `flutter pub get`, `flutter analyze` o `flutter test`.

**Fallan los plugins en Windows.** Activa el Modo Desarrollador de Windows para permitir la creación de symlinks.

**No llegan las notificaciones.** Revisa que la app tenga permiso de notificaciones y que el ahorro de energía del sistema no esté bloqueando las alarmas. En Android los recordatorios son inexactos por diseño.

**La importación de un WAV no recupera el patrón.** Solo los WAV exportados por MONOLITO BEATS contienen el chunk `MONO` con la sesión.

---

## Limitaciones conocidas

- El backend es un servidor de práctica, sin usuarios reales ni base de datos.
- El modo local no valida credenciales ni usa JWT; es solo una entrada de demostración.
- Los patrones no se suben a la nube; solo se guardan en el dispositivo.
- La cola offline está lista y probada, pero todavía no se conecta a operaciones del estudio.
- Las grabaciones de micrófono no se pueden asignar a los pads.
- Los ocho bancos reutilizan las seis muestras incluidas.
- Las notificaciones programadas pueden llegar con retraso en Android.
- La app está pensada y probada principalmente en Android; en web y escritorio algunas funciones nativas pueden no estar disponibles.
- No hay capturas incluidas en el repositorio.

---

## Lo que aprendí

- A organizar una app Flutter por capas y a construir las dependencias a mano para entender qué depende de qué.
- A usar `ChangeNotifier` y `AnimatedBuilder` para mantener la interfaz sincronizada con el estado sin paquetes externos.
- A trabajar con audio real: precarga de samples, temporización del secuenciador, renderizado de un WAV y lectura de chunks binarios.
- A guardar datos localmente y a manejar permisos de micrófono, notificaciones y biometría.
- A implementar un login con JWT, almacenamiento seguro y expiración de sesión.
- A probar lógica de audio, persistencia, servicios REST y widgets con pruebas automatizadas.

---

## Posibles mejoras

- Backend con registro de usuarios, base de datos y validación real de permisos.
- Sincronización de patrones entre dispositivos.
- Asignar grabaciones y samples externos a los pads.
- Más pistas, pasos y patrones por canción.
- Exportación de varios compases o de la canción completa.
- Integración continua y capturas en el README.

---

## Autor

Proyecto académico desarrollado por **Joseluis Gutierrez Machado** para el módulo de Desarrollo de Aplicaciones Móviles.
