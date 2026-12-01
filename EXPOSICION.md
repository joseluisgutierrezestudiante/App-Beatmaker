# Guia de exposicion — MONOLITO BEATS

## 1. Presentacion breve

MONOLITO BEATS es una aplicación móvil de creación musical desarrollada con Flutter y Dart. Permite reproducir pads, mezclar canales, editar muestras WAV, crear patrones por pasos, grabar audio y trabajar con una arquitectura que incluye autenticación, persistencia local y conectividad.

## 2. Objetivo del proyecto

El objetivo fue aplicar los fundamentos del módulo de Desarrollo de Aplicaciones Móviles en un proyecto completo:

- Diseño de interfaz con Flutter.
- Gestión de estado con `ChangeNotifier`.
- Consumo de API REST.
- Autenticación JWT y biometría.
- Persistencia local.
- Manejo de conexión online/offline.
- Audio, grabación y generación de archivos WAV.
- Pruebas automatizadas y calidad de código.

## 3. Tecnologias utilizadas

- Flutter y Dart.
- API REST mediante el paquete `http`.
- JWT para autenticación.
- `flutter_secure_storage` para el token.
- `local_auth` para biometría.
- `shared_preferences` y `sqflite`.
- `connectivity_plus`.
- `audioplayers` y plugins de grabación.
- Backend de práctica desarrollado con Dart.

## 4. Preparacion de la demostracion

1. Ejecutar el backend:

```powershell
cd backend
dart pub get
dart run bin/server.dart
```

2. Ejecutar la aplicación:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

3. Usar las credenciales:

```text
Correo: demo@correo.com
Contraseña: 123456
```

## 5. Ruta recomendada de demostracion

### Apertura

Mostrar la pantalla de inicio de sesión y explicar que el backend es parte del proyecto, no solo una interfaz simulada.

### Inicio de sesion

Iniciar sesión con las credenciales de demostración. Explicar que el backend valida el usuario y devuelve un JWT firmado con HMAC-SHA256.

### PADS

Reproducir un pad y cambiar de banco. Mostrar que el secuenciador permite activar pasos y ajustar BPM.

### MIXER

Modificar volumen, mute y solo. Explicar que la mezcla no cambia permanentemente el volumen original de la pista.

### EDITOR

Seleccionar una muestra, ajustar el rango y mostrar el corte de audio. Explicar el uso del formato WAV y la exportación independiente.

### LOOP

Iniciar y detener el transporte, observar los pasos activos y modificar el tempo.

### MAS

Mostrar el estado del servidor, la conectividad y las opciones de recordatorio. Explicar que la aplicación conserva datos y separa las sesiones por usuario.

### Cierre

Cerrar sesión y explicar que el estudio se desmonta y libera sus recursos. Si el token expira o el servidor devuelve `401`, la sesión también se cierra.

## 6. Arquitectura explicada

`lib/main.dart` construye las dependencias manualmente y monta `AuthGate`. La aplicación usa `ChangeNotifier` y `AnimatedBuilder`, sin depender de un paquete externo de gestión de estado.

Las responsabilidades se dividen en:

- `lib/audio/`: reproducción y procesamiento WAV.
- `lib/auth/`: sesión, JWT y biometría.
- `lib/controllers/`: estado de pantallas y sincronización.
- `lib/models/`: datos del patrón y respuestas REST.
- `lib/sequencer/`: lógica del secuenciador.
- `lib/services/`: API, audio, caché y conectividad.
- `lib/storage/`: preferencias y SQLite.
- `lib/ui/`: pantallas, vistas y widgets.

## 7. Calidad del proyecto

El proyecto cuenta con pruebas unitarias y de widgets. Antes de entregar se deben ejecutar:

```powershell
flutter pub get
flutter analyze
flutter test
```

El análisis debe finalizar sin advertencias ni errores. Las pruebas cubren autenticación, API, secuenciador, persistencia, mezcla, WAV y interfaz.

## 8. Posibles preguntas

**¿Por qué no usó Provider o Riverpod?**  
El proyecto utiliza `ChangeNotifier` y `AnimatedBuilder`, que permiten gestionar el estado sin agregar una dependencia externa.

**¿El modo local usa autenticacion real?**  
No. Es una opción de demostración disponible solo en debug. El login normal usa el backend y requiere un JWT válido.

**¿Los permisos del usuario se validan en Flutter?**  
El frontend usa los permisos para controlar la interfaz. La autorización real debe completarse en el backend.

**¿Qué ocurre sin Internet?**  
La aplicación muestra el estado offline y conserva cambios en una cola SQLite, con sincronización manual disponible.

**¿El backend está listo para producción?**  
No. Es un backend local de práctica. Para producción se necesita una base de datos real, contraseñas con un algoritmo moderno, HTTPS y gestión segura de claves.

**¿En qué plataforma fue probado principalmente?**  
Android es la plataforma principal. Algunas funciones dependen del soporte del dispositivo y del plugin utilizado.
