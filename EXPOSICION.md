# Guía de exposición — MONOLITO BEATS

## Guion oral sugerido (4–6 minutos)

### Inicio

> Buenos días. Presento MONOLITO BEATS, una aplicación móvil para crear y editar ritmos. La desarrollé con Flutter y Dart como proyecto del módulo de Desarrollo de Aplicaciones Móviles. La idea es reunir en una sola herramienta pads de sonido, secuenciador, mezcla y edición de muestras.

### Necesidad y propuesta

> Producir una base rítmica suele requerir varias herramientas separadas. MONOLITO BEATS reúne las funciones principales en una interfaz organizada en cinco secciones: PADS, MIXER, EDITOR, LOOP y MORE. El usuario puede crear un ritmo, ajustar sus sonidos y guardar su trabajo desde la aplicación.

### Diseño y usabilidad

> Organicé la interfaz alrededor del flujo de trabajo musical. Los pads permiten disparar sonidos rápidamente; el mixer agrupa los controles de volumen, mute y solo; y el editor permite seleccionar una parte de una muestra. Las secciones están separadas para que cada tarea tenga controles claros.

### Funcionalidad y utilidad

> La aplicación reproduce muestras, permite crear patrones por pasos, controlar el tempo y editar rangos WAV sin sobrescribir el archivo original. También incluye persistencia local, autenticación de demostración, estado de conectividad y una cola para cambios que se intentan sincronizar cuando hay conexión.

### Factor diferenciador

> El valor diferencial es combinar un flujo de creación tipo MPC con edición WAV no destructiva, bancos de pads y herramientas para trabajar con conectividad intermitente. No es solamente una pantalla de pads: integra audio, persistencia, autenticación y servicios.

### Cierre

> Para desarrollar el proyecto apliqué componentes reutilizables, separación por responsabilidades y pruebas automatizadas. Como siguiente etapa, convertiría el backend de práctica en un servicio de producción con base de datos, contraseñas con hash dedicado y despliegue HTTPS. Gracias.

## Criterios de evaluación

| Criterio | Qué mostrar o explicar |
|---|---|
| Diseño | Interfaz del estudio y organización visual de las cinco secciones. |
| Usabilidad | Qué tan rápido se dispara un pad, se cambia de vista y se ajusta un patrón. |
| Funcionalidad | Reproducción, secuenciador, mixer, recorte WAV, guardado y login. |
| Utilidad | Cómo ayuda a crear y modificar una base rítmica en un dispositivo móvil. |
| Factor diferente | Edición no destructiva, bancos de pads y combinación de herramientas musicales. |
| Presentación | Seguir el recorrido preparado, explicar decisiones y reconocer límites con claridad. |

## Presentación breve

MONOLITO BEATS es una aplicación móvil de creación musical desarrollada con Flutter y Dart. Permite reproducir pads, mezclar canales, editar muestras WAV, crear patrones por pasos, grabar audio y trabajar con una arquitectura que incluye autenticación, persistencia local y conectividad.

## Objetivo del proyecto

El objetivo fue aplicar los fundamentos del módulo de Desarrollo de Aplicaciones Móviles en un proyecto completo:

- Diseño de interfaz con Flutter.
- Gestión de estado con `ChangeNotifier`.
- Consumo de API REST.
- Autenticación JWT y biometría.
- Persistencia local.
- Manejo de conexión online/offline.
- Audio, grabación y generación de archivos WAV.
- Pruebas automatizadas y calidad de código.

## Tecnologías utilizadas

- Flutter y Dart.
- API REST mediante el paquete `http`.
- JWT para autenticación.
- `flutter_secure_storage` para el token.
- `local_auth` para biometría.
- `shared_preferences` y `sqflite`.
- `connectivity_plus`.
- `audioplayers` y plugins de grabación.
- Backend de práctica desarrollado con Dart.

## Preparación de la demostración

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

### URL de la API

La aplicación lee la base URL desde `API_BASE_URL`. Si no se especifica, el valor predeterminado es:

- Emulador Android: `http://10.0.2.2:8080`
- Escritorio y otras plataformas: `http://localhost:8080`

Ejemplo para Android:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

En Windows, `localhost` apunta al mismo equipo. En un teléfono físico, usa la IP local del computador y asegúrate de que ambos estén en la misma red.

Si una petición falla, durante debug la consola muestra el método y la URL, el tipo de error (por ejemplo, `SocketException` o timeout) o el estado HTTP recibido. En web, un error de `XMLHttpRequest` puede indicar un bloqueo CORS. No se registran el token ni el cuerpo de la petición.

## Ruta recomendada de demostración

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

## Lista rápida antes de exponer

- [ ] Abrir la app y comprobar que la pantalla inicial carga.
- [ ] Iniciar el backend y verificar que responde en `/health`.
- [ ] Probar el login con las credenciales de demostración.
- [ ] Tener al menos un pad y una muestra listos para mostrar.
- [ ] Probar audio, navegación y volumen en el dispositivo de presentación.
- [ ] Mantener cargado el dispositivo y cerrar aplicaciones que puedan reproducir sonido.
- [ ] Si falla la red, explicar el modo local de debug y mostrar el mensaje de diagnóstico; no presentar el backend de práctica como un servicio de producción.

## Arquitectura explicada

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

## Calidad del proyecto

El proyecto cuenta con pruebas unitarias y de widgets. Antes de entregar se deben ejecutar:

```powershell
flutter pub get
flutter analyze
flutter test
```

El análisis debe finalizar sin advertencias ni errores. Las pruebas cubren autenticación, API, secuenciador, persistencia, mezcla, WAV y interfaz.

## Posibles preguntas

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
