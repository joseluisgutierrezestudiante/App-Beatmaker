# AGENTS.md

## Verificación
- Tras tocar `pubspec.yaml`: `flutter pub get` → `flutter analyze` → `flutter test`, en ese orden. `flutter analyze` debe terminar en `No issues found` (los `info` también cuentan).
- Un solo test: `flutter test test/widget_test.dart`. Hay un workflow opcional en `.github/workflows/ci.yml` (sin seguimiento en Git); la verificación local sigue siendo manual.
- Tests con `shared_preferences` requieren `SharedPreferences.setMockInitialValues({})` en `setUp`; los de WAV requieren `TestWidgetsFlutterBinding.ensureInitialized()` y los assets de `assets/sounds/`.

## Arquitectura real
- `lib/main.dart` construye las dependencias a mano y monta `AuthGate`; no hay router ni paquete de estado externo.
- Estado con `ChangeNotifier` + `AnimatedBuilder` (`StudioController`, `ReminderController`). `BeatmakerScreen` los crea y se inyectan por constructor; no introducir Provider/Riverpod/Bloc sin necesidad.
- `lib/auth/` concentra red y sesión y no importa audio. `AuthUser.hasRole/hasPermission` solo gating de UI: los permisos reales se validan en el backend.
- `JwtHelper` usa `Jwt.parseJwt` de `jwt_decode 0.3.1` (no existe `JwtDecoder`). Token en `flutter_secure_storage`, clave `beatmaker.auth.token.v1`; un 401 dispara `AuthController.expireSession()` y limpia token y sesión.
- `lib/config/api_config.dart` centraliza base URL y timeout; `lib/services/api_service.dart` expone GET/POST/PUT/PATCH/DELETE con headers JSON, `jsonEncode/jsonDecode`, timeout de 15s y excepciones tipadas para 200/201/400/401/404/500. El token se inyecta con `TokenReader`; nunca quemar credenciales.
- `ApiController` es un `ChangeNotifier` con estados `idle/loading/ready/error`; `ApiStatusCard` se muestra en la pestaña “Más”. `main.dart` inyecta el mismo `http.Client` a `ApiClient` y `ApiService`, y ambos 401 cierran la sesión.
- Base URL configurable con `--dart-define=API_BASE_URL=https://...` (por defecto `http://10.0.2.2:8080`). El manifest de release no habilita cleartext; `src/debug/AndroidManifest.xml` sí permite HTTP local. `http` se declara `^1.2.1` y `pubspec.lock` resuelve 1.6.0 (el caret incluye versiones posteriores de 1.x; no es un downgrade).
- `AuthGate` envuelve el estudio en `ValueKey('session-<sub>')`: logout/401 desmonta el estudio y dispone el temporizador del secuenciador y las notificaciones.

## Límites y convenciones
- No tocar `audio/`, `sequencer/`, `models/` ni los tests salvo petición explícita: el WAV exportado incrusta la sesión en el chunk `MONO` y las claves de test (`step-0-0`, `live-mode-tool`, `undo-tool`) son estables. Los modelos REST (`api_message.dart`, `server_status.dart`) se crearon por petición explícita.
- UI y `debugPrint` en español; operaciones asíncranas fire-and-forget con `unawaited(...)`.
- `README.md` menciona grabación con `record` y uso de `path_provider`; ya hay imports en `lib/services/audio_recorder_service.dart`, `imported_audio_service.dart` y `recordings_store.dart`.
- En esta máquina un `flutter run` suele retener el lock de Flutter: si aparece `Waiting for another flutter command...`, anteponer `$env:FLUTTER_ALREADY_LOCKED='true'` en PowerShell para pub/analyze/test.
- Windows: `flutter pub add` avisó que los plugins requieren Developer Mode para symlinks; activarlo si falla la compilación de plugins.
