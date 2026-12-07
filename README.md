# MONOLITO BEATS

Sampler de producción musical hecho en Flutter como proyecto académico del módulo de Desarrollo de Aplicaciones Móviles.

**Estudiante:** Joseluis Gutierrez Machado  
**Programa:** Técnico laboral en competencias de desarrollo de software  
**Herramientas:** Flutter · Dart · Android Studio  
**Enfoque:** Aprender Haciendo

---

## Descripción

MONOLITO BEATS es un estudio móvil para disparar pads, grabar muestras con el micrófono, recortar chops sin modificar el original y mezclarlos desde una consola. La interfaz se organiza en cinco pestañas: **PADS**, **MIXER**, **EDITOR**, **LOOP** y **MORE**.

El proyecto integra los fundamentos del módulo: arquitectura Flutter por capas, consumo de API REST, autenticación JWT, biometría, persistencia local, conectividad offline/online y notificaciones locales.

---

## Funcionalidades

### Estudio y pads
- Banco hip-hop inicial de 16 pads: KICK, SNARE, CLAP, CLOSED HH, OPEN HH, RIM, SUB BASS, PERC y CHOP 1–8; tempo inicial de 90 BPM.
- CLOSED HH y OPEN HH comparten grupo de choke; los ocho chops también se cortan entre sí.
- 8 bancos de pads (A–H) con 16 sonidos cada uno.
- Modos por pad: one-shot con voces superpuestas, loop y retrigger.
- La consola aplica mute, solo, volumen por canal y master sin alterar el volumen guardado.
- Las muestras base están en `assets/sounds/`; el editor también admite importar audio.

### Editor de samples y loops
- Recorte `startMs`/`endMs` y pitch preescuchados sin sobrescribir el WAV original.
- Pitch entre 0.5x y 2x.
- `WavSlicer` exporta un WAV PCM independiente del rango seleccionado.
- El importador admite MP3, M4A, WAV y otros formatos decodificables; en navegador conserva las muestras solo durante la sesión actual.
- La pestaña LOOP incluye transporte (reproducir/detener), indicador de paso y control de BPM (60–200).

### Grabación
- Grabación desde micrófono con duración máxima de 60 segundos.
- En Android y escritorio, las tomas se guardan como WAV en la carpeta de documentos de la app; en navegador permanecen en memoria hasta recargar o cerrar la página.
- Se pueden preescuchar, compartir, borrar o asignar al pad seleccionado.

### Persistencia local y offline
- Proyectos guardados en SQLite mediante `sqflite`.
- Ajustes de consola, recortes y modos de pad en `shared_preferences`.
- Caché local con TTL para respuestas del servidor.
- Cola de cambios offline en `sync_queue` (SQLite) con sincronización manual.
- Los datos se separan por sesión/usuario mediante un namespace; al cerrar sesión no se mezclan cuentas.

### Autenticación y seguridad
- Login con correo y contraseña contra backend local de práctica.
- El backend devuelve un JWT; el token se guarda en `flutter_secure_storage`.
- La app restaura la sesión al iniciar si el token es válido.
- Si el token expira o el backend responde `401`, se cierra la sesión y se limpia el token.
- Desbloqueo biométrico con `local_auth`, verificando disponibilidad del dispositivo y manejando cancelación/errores.
- Los roles/permisos del JWT solo se usan para gating de UI; la validación real corresponde al backend.
- **Modo local (solo debug):** permite abrir el estudio sin backend/JWT para demostración. No aparece en release.

### API REST y conectividad
- Cliente REST con `http` (`GET/POST/PUT/PATCH/DELETE`), headers JSON, `jsonEncode/jsonDecode`, timeout de 15 s y manejo tipado de errores para `200/201/400/401/404/500`.
- Estado del servidor visible en la pestaña MORE, con caché local.
- Detección de red con `connectivity_plus` y tarjeta de estado online/offline.
- Base URL configurable con `--dart-define=API_BASE_URL=...`.

### Notificaciones
- Recordatorio diario a hora elegida y recordatorio rápido a 10 minutos.
- Implementado con `flutter_local_notifications`, `timezone` y `flutter_timezone`.
- En Android las notificaciones programadas pueden ser inexactas por restricciones del sistema.

---

## Arquitectura

La app no usa router ni un paquete externo de gestión de estado. Las dependencias se construyen manualmente en `lib/main.dart` y el estado se maneja con `ChangeNotifier` + `AnimatedBuilder`.

```text
main.dart
  -> AuthGate
     -> LoginScreen (sin sesión)
     -> BeatmakerScreen (con sesión)
        -> StudioController
        -> ReminderController
        -> ApiController / ConnectivityController / OfflineSyncController
        -> StudioShell: PADS / MIXER / EDITOR / LOOP / MORE
```

`AuthGate` envuelve el estudio con una clave basada en la sesión. Al cerrar sesión o expirar el token, el estudio se desmonta y se liberan recursos (audio, secuenciador, notificaciones).

Materiales de presentación:

- [Diagrama del proyecto](docs/diagrama-proyecto.md)
- [Guion de exposición](EXPOSICION.md)

### Estructura del proyecto

```text
lib/
├── audio/           # Motor de audio, render WAV y recorte no destructivo
├── auth/            # Login, JWT, almacenamiento seguro, biometría y AuthGate
├── config/          # Configuración de API
├── controllers/     # Estado de estudio, grabación, recordatorios, API, red y sync
├── models/          # Patrones, pads y modelos REST
├── sequencer/       # Motor de secuenciador por pasos
├── services/        # REST, grabadora, caché, conectividad y cola offline
├── storage/         # Persistencia local (SQLite/preferences/stores)
├── ui/              # Pantallas, vistas, widgets y tema
└── main.dart        # Punto de entrada y construcción de dependencias

backend/
├── bin/server.dart  # Servidor local de práctica (login/health)
└── pubspec.yaml

test/                # Pruebas unitarias y de widgets
assets/sounds/       # Muestras WAV incluidas
```

---

## Requisitos

- Flutter estable con Dart 3.13.7 o superior.
- Android Studio o VS Code con plugins de Flutter y Dart.
- Emulador Android o dispositivo físico con depuración USB.
- SDK de Dart (incluido con Flutter) para el backend de práctica.
- En Windows, puede ser necesario activar el Modo Desarrollador para symlinks de plugins.

La plataforma principal es **Android**. Android declara `RECORD_AUDIO` e `INTERNET`; iOS declara `NSMicrophoneUsageDescription`. Web y Windows existen en el repo, pero algunas funciones nativas dependen del soporte del plugin.

---

## Ejecución

### 1. Instalar dependencias

```bash
flutter pub get
```

### 2. Levantar el backend de práctica (opcional en debug)

```bash
cd backend
dart pub get
dart run bin/server.dart
```

El servidor escucha en `http://localhost:8080`:

- `GET /` y `GET /health`: estado del servicio.
- `POST /login`: login de práctica.
- `GET /me`: datos del usuario autenticado.

Credenciales de demostración configuradas en `backend/data/users.json`:

```text
Correo: demo@correo.com
Contraseña: 123456
```

Credenciales configurables en ejecución:

```powershell
$env:PORT='8080'
$env:JWT_SECRET='una-clave-larga-y-secreta'
$env:JWT_TTL_HOURS='12'
$env:USERS_FILE='C:\ruta\a\users.json'
dart run bin/server.dart
```

> `backend/data/users.json` es un archivo de demostración. La contraseña se verifica mediante hash SHA-256 con sal. Para uso real se requiere cifrado de contraseñas robusto, base de datos y HTTPS.

### 3. Ejecutar la app

Emulador Android:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

Windows / simulador iOS:

```bash
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

Dispositivo físico (misma red, puerto 8080 permitido en firewall):

```bash
flutter run --dart-define=API_BASE_URL=http://IP_DE_TU_PC:8080
```

Si no se pasa `API_BASE_URL`, la app usa `http://10.0.2.2:8080` en Android y `http://localhost:8080` en otras plataformas. El manifest de debug permite HTTP local; **release exige HTTPS**.

### 4. Compilar release

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://api.tudominio.com
```

Para release se requiere firma propia (`android/key.properties`, ignorado por git) y una URL HTTPS. El `applicationId` actual es `com.monolitobeats.app`.

### 5. Verificar calidad

```bash
flutter analyze
flutter test
flutter test test/widget_test.dart
```

`flutter analyze` debe terminar sin errores, advertencias ni infos. La suite actual tiene **73 pruebas** y todas pasan.

Las pruebas cubren, entre otros:
- Patrones, acentos, JSON y persistencia.
- Motor del secuenciador, mute/solo y límites de BPM.
- Renderizado WAV y chunk `MONO`.
- Cliente REST, errores tipados y manejo de `401`.
- Autenticación, restauración de sesión y biometría.
- Configuración de API, caché y cola offline.
- Pantalla de login y flujo principal del beatmaker.

---

## Mapa de fundamentos del módulo

| Fundamento | Implementación en el proyecto |
|---|---|
| Flutter / estructura / ciclo de vida | `main.dart` construye dependencias; `StatefulWidget`/`dispose` liberan recursos; UI por widgets y vistas. |
| Consumo API REST | `ApiService`: GET/POST/PUT/PATCH/DELETE, JSON, timeout, códigos 200/201/400/401/404/500 y excepciones tipadas. |
| JWT y biometría | Login JWT, `Authorization: Bearer`, `flutter_secure_storage`, expiración/401, `local_auth` con disponibilidad/cancelación/error. |
| Persistencia y conectividad | `shared_preferences`, `sqflite`, caché con TTL, cola offline, `connectivity_plus` para estado online/offline. |
| Notificaciones | `flutter_local_notifications` con recordatorio diario y rápido; canales/configuración Android según plataforma. |

---

## Problemas comunes

- **El login falla o no conecta:** verifica que el backend esté corriendo. En emulador Android usa `10.0.2.2`; en dispositivo físico usa la IP de tu PC y revisa el firewall. En debug puedes usar **Entrar en modo local**.
- **“Waiting for another flutter command...”**: cierra el `flutter run` previo o usa `$env:FLUTTER_ALREADY_LOCKED='true'` en PowerShell antes de `pub get/analyze/test`.
- **Fallan plugins en Windows:** activa el Modo Desarrollador para symlinks.
- **No llegan notificaciones:** revisa permisos y ahorro de energía; en Android pueden llegar con retraso.
- **Un WAV importado no recupera patrón:** solo los WAV exportados por MONOLITO BEATS incluyen el chunk `MONO`.

---

## Limitaciones conocidas

- Backend de práctica sin usuarios reales ni base de datos.
- El modo local no valida credenciales ni usa JWT; solo es para demostración/debug.
- La cola offline está implementada, pero no todas las operaciones del estudio la usan automáticamente.
- Los bancos reutilizan las muestras WAV incluidas.
- Las notificaciones programadas pueden retrasarse en Android.
- La app está probada principalmente en Android; funciones nativas pueden variar en web/escritorio.
- En navegador, la grabación requiere permiso de micrófono y un contexto seguro (HTTPS o `localhost`); grabaciones y audios importados no persisten al recargar la página.

---

## Posibles mejoras

- Backend real con usuarios, base de datos y validación de permisos.
- Sincronización real de patrones/proyectos con la cola offline.
- Unificar la capa HTTP (`ApiClient`/`ApiService`) y reducir el tamaño de `StudioController`.
- Más muestras originales por banco y automatización por canal.
- FCM como plus para notificaciones push.
- Capturas y ficha de demostración en el README.

---

## Autor

Proyecto académico desarrollado por **Joseluis Gutierrez Machado** para el módulo de Desarrollo de Aplicaciones Móviles.
