# Diagrama del proyecto

## Arquitectura general

```mermaid
flowchart TB
    subgraph APP["Aplicacion Flutter"]
        UI["Pantallas y widgets"]
        AUTH["Autenticacion y biometria"]
        STATE["ChangeNotifier y controladores"]
        AUDIO["Audio, secuenciador y render WAV"]
        LOCAL["SQLite y SharedPreferences"]
        NET["Cliente HTTP y cola offline"]
    end

    subgraph API["Backend local"]
        SERVER["Servidor HTTP en Dart"]
        USERS["users.json"]
        JWT["Emision y validacion JWT"]
    end

    DEVICE["Emulador o dispositivo Android"]
    STORAGE["Almacenamiento local"]

    DEVICE --> UI
    UI --> STATE
    STATE --> AUTH
    STATE --> AUDIO
    STATE --> LOCAL
    STATE --> NET
    AUTH --> NET
    NET --> SERVER
    SERVER --> USERS
    SERVER --> JWT
    LOCAL --> STORAGE
    AUDIO --> STORAGE
```

## Construccion de dependencias

```mermaid
flowchart LR
    MAIN["lib/main.dart"] --> GATE["AuthGate"]
    GATE --> LOGIN["LoginScreen"]
    GATE --> STUDIO["BeatmakerScreen"]
    STUDIO --> CTRL["StudioController"]
    STUDIO --> REM["ReminderController"]
    STUDIO --> API["ApiController"]
    STUDIO --> CON["ConnectivityController"]
    STUDIO --> SYNC["OfflineSyncController"]
    STUDIO --> SHELL["StudioShell"]
    SHELL --> PADS["Pads"]
    SHELL --> MIXER["Mixer"]
    SHELL --> EDITOR["Editor"]
    SHELL --> LOOP["Loop"]
    SHELL --> MORE["Mas"]
```

## Flujo de autenticacion

```mermaid
sequenceDiagram
    participant Usuario
    participant App
    participant Backend
    participant SecureStorage

    Usuario->>App: Ingresar correo y contraseña
    App->>Backend: POST /login
    Backend->>Backend: Verificar usuario y contraseña
    Backend-->>App: JWT y datos del usuario
    App->>SecureStorage: Guardar token
    App->>App: Restaurar AuthController
    Usuario->>App: Usar el estudio
    App->>Backend: GET /me con Bearer
    Backend-->>App: 200 o 401
```

## Flujo offline

```mermaid
flowchart TD
    CHANGE["Cambio del usuario"] --> CHECK{"Hay conexion?"}
    CHECK -->|Si| SEND["Enviar al servidor"]
    CHECK -->|No| QUEUE["Guardar en cola SQLite"]
    QUEUE --> WAIT["Esperar sincronizacion manual"]
    WAIT --> CHECK
    SEND --> RESULT{"Respuesta valida?"}
    RESULT -->|Si| DONE["Actualizar estado"]
    RESULT -->|No| QUEUE
```
