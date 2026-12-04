# RÍOVA – Guardianes del Río 💧

App móvil educativa para niños (Android, Flutter) sobre los ríos **Malacatos** y **Zamora** de Loja, Ecuador.
Los niños recorren los 13 sectores del río en un mapa real, escanean los tótems QR del recorrido, juegan
minijuegos, ganan gotitas y medallas, y personalizan a su avatar.

Proyecto de la asignatura **Plataformas Móviles – UTPL**. El contenido de los sectores (textos, testimonios y
fotos) proviene del periódico *«Todo lo que necesita conocer sobre los afluentes que recorren nuestra ciudad»*,
Taller de Proyectos Urbano Arquitectónicos II, Loja, enero 2026.

## Funcionalidades

- **Mapa real** (OpenStreetMap) con el trazado real de los ríos, los 13 sectores (A1–A4 Sur, B1–B3 Centro,
  C1–C6 Norte), filtros por río y zona, ubicación GPS y vista ilustrada de "Ruta de aventura".
- **Ficha de cada sector**: noticia, fotos reales, voces de vecinos, problemas del río, línea de tiempo,
  especies, deslizador antes/ahora, lectura en voz alta y pregunta de repaso.
- **Escaneo QR** de los tótems con la cámara (o código manual, p. ej. `T03`).
- **9 minijuegos**: Rescata el Río, ¿Cuánto sabes de Loja?, Detective de Inundaciones, Encuentra Palabras,
  El Camino del Agua, Guardianes Naturaleza, Mitos y Verdades, Recicla en la Orilla y Rompecabezas del Río.
  Los extra se desbloquean subiendo de nivel o escaneando tótems.
- **Progresión**: gotitas (XP), 8 niveles, 14 medallas (solo por nivel o por escanear QR), racha diaria y
  misión del día.
- **Tienda de sombreros** para el avatar (10 sombreros), pagados con gotitas disponibles sin bajar de nivel.
- **Semáforo fluvial** con lecturas de una API de sensores (hoy un simulador en Docker; lista para la API de la universidad).
- **Firebase**: contenido editable desde la consola, avance de cada explorador (sesión anónima) y contadores.

## Tecnologías

Flutter · Dart · Riverpod · go_router · flutter_map (OpenStreetMap) · Firebase (Auth anónima + Cloud Firestore)
· mobile_scanner · geolocator · flutter_tts · shared_preferences

## Cómo ejecutarlo

Requisitos: Flutter 3.47+ (Dart 3.13+) y un teléfono o emulador Android.

```bash
git clone https://github.com/RomeroG05/RIOVA.git
cd RIOVA
flutter pub get
flutter run                       # en un dispositivo conectado
```

APK optimizado:

```bash
flutter build apk --release --split-per-abi
# build/app/outputs/flutter-apk/app-arm64-v8a-release.apk  (la mayoría de teléfonos actuales)
```

> El APK de release está firmado con la clave de depuración: sirve para instalar y presentar, no para Play Store.

## Estructura

```text
lib/
├── core/            tema, animaciones, mascota "Río", widgets comunes, router
├── data/
│   ├── models/      modelos (Place, ExplorerProgress, RiverReading…)
│   ├── remote/      Firebase y API de sensores (HTTP)
│   └── repositories/ acceso a datos para los ViewModels
├── features/        pantallas (View): onboarding, inicio, mapa, sector, QR, juegos, perfil, tienda, biblioteca
└── viewmodels/      lógica y estado (Riverpod): explorador, juegos, sensores, lectura en voz alta
assets/              fuentes, fotos de los sectores, ícono
firestore.rules      reglas de seguridad de Firestore
tool/                exportar y subir el contenido a Firestore, generar el ícono
sensor-sim/          simulador de sensores (Docker)
test/                pruebas (lógica, juegos, pantallas angostas, tienda)
```

## Firebase (proyecto `appriova`)

| Colección | Contenido |
| --- | --- |
| `sectors`, `quizBank`, `games`, `medals`, `missions`, `meta` (y más) | Contenido de la app (lectura pública; se edita desde la consola) |
| `users/{uid}` (+ `visits`, `games`) | Avance de cada explorador; cada teléfono solo ve lo suyo |
| `sectorStats`, `gameStats` | Contadores anónimos |

- Lo que se edite en Firestore (por ejemplo, el titular de un sector) aparece en la app sin publicar otra versión.
- Para actualizar el contenido desde el código:
  `flutter test tool/export_content_test.dart` y luego `node tool/seed_firestore.mjs --key clave.json --prune`
  (la clave es de una cuenta de servicio del proyecto; ver el script).
- Publicar las reglas: `firebase deploy --only firestore:rules --project appriova`.

## Sensores (simulador)

La app lee los sensores de una API HTTP (`GET /readings`). Mientras llega la de la universidad, se usa el
simulador de `sensor-sim/`, desplegado en Cloud Run (proyecto `appriova`, región `us-east1`):

- https://riova-sensor-sim-325607436898.us-east1.run.app/readings — es la URL por defecto de la app:
  `flutter run` funciona sin la PC ni Docker.
- Volver a desplegarlo tras cambiar `sensor-sim/` (desde Cloud Shell, con el repo clonado):
  `gcloud run deploy riova-sensor-sim --source sensor-sim --region us-east1 --allow-unauthenticated --max-instances 1`

Para correrlo en la PC (sin internet o para cambiarlo y probar):

```bash
docker compose up -d --build                    # simulador local en :8080
flutter run --dart-define=SENSOR_API_URL=http://10.0.2.2:8080          # emulador
flutter run --dart-define=SENSOR_API_URL=http://<IP-LAN-de-la-PC>:8080 # teléfono por Wi-Fi
```

Cuando llegue la API de la universidad, solo se cambia `SensorApi.fetchReadings()` en
`lib/data/remote/sensor_api.dart` (y la URL con `--dart-define=SENSOR_API_URL=...`).

## Pruebas

```bash
flutter analyze
flutter test
```

## Créditos

- Fotos e información de los sectores: periódico del Taller de Proyectos Urbano Arquitectónicos II (UTPL, 2026).
  Algunas imágenes del periódico son de medios o del Municipio de Loja y se citan como allí se indica.
- Mapas © colaboradores de OpenStreetMap.
