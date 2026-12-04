# Multiverse

Aplicación móvil desarrollada en **Flutter & Dart** para la resolución del reto técnico de **MADD SYSTEMS S.A. DE C.V.**

---

## Descripción del Proyecto

**Multiverse** permite a los investigadores consultar información de personajes de la API de Rick and Morty, realizar búsquedas ágiles con filtros, conservar personajes en su registro de misión para consulta offline y operar en dispositivos compartidos manteniendo sus registros totalmente aislados mediante su número de celular.

---

## Tecnologías y Librerías Utilizadas

* **Framework:** Flutter 3.47+ / Dart 3.13+
* **Gestión de Estado & DI:** `flutter_riverpod` (v3)
* **Persistencia Segura (Sesión & Auth):** `flutter_secure_storage` (Cifrado Keystore/Keychain)
* **Base de Datos Local:** `sqflite` + `path` + `sqflite_common_ffi` (para testing)
* **Consumo de API:** `dio`
* **Caché de Imágenes:** `cached_network_image`
* **Ubicación, Mapas, Evidencia y Permisos (Fase 2):** `geolocator`, `flutter_map`, `latlong2`, `image_picker`, `permission_handler`, `path_provider`
* **Detección de Conectividad:** `connectivity_plus`
* **Notificaciones Flotantes:** `top_snackbar_flutter` (Píldoras adaptativas estilo Apple)
* **Criptografía:** `crypto` (sha256 para tokens de sesión)

---

## Arquitectura

El proyecto sigue los principios de **Clean Architecture básica**:

```
lib/
├── core/
│   ├── constants/        # Endpoints y constantes de la API
│   ├── network/          # Cliente Dio y detector de conectividad
│   ├── storage/          # Helper de SQLite y servicio de Secure Storage
│   ├── theme/            # Paleta de colores y estilos visuales
│   └── widgets/          # Componentes reutilizables (AppSnackBar)
├── features/
│   ├── auth/             # Módulo de identificación por celular
│   │   ├── data/         # Repositorio con Secure Storage y cifrado de token
│   │   ├── domain/       # Entidad Researcher y contratos
│   │   └── presentation/ # Riverpod notifier y pantalla de acceso
│   ├── characters/       # Módulo de personajes y misiones
│   │   ├── data/         # DataSources (API pública + SQLite local) y modelos
│   │   ├── domain/       # Entidades y contratos de repositorio
│   │   └── presentation/ # Notifiers, pantallas (Explorar, Detalle, Misiones) y widgets
│   └── findings/         # Módulo Fase 2: Hallazgos en campo
│       ├── data/         # SQLite (field_findings), ubicación, cámara/galería y almacenamiento de fotos
│       ├── domain/       # Entidad FieldFinding y contrato FindingRepository
│       └── presentation/ # Notifier reactivo y pantallas de registro, listado y detalle
└── main.dart             # Punto de entrada y orquestador de sesión
```

---

## Características Principales

1. **Identificación por Celular (Multi-usuario):**
   * Flujo en dos pasos: ingreso de número celular y pantalla dedicada **Verificar Código** con 4 cajas OTP, contador de reenvío (`40s`) y overlay de carga al reenviar.
   * El token y número en sesión se guardan de forma encriptada en `flutter_secure_storage`.
   * Permite cerrar sesión y cambiar de investigador sin mezclar misiones, personajes guardados ni hallazgos.
2. **Aislamiento en Base de Datos Local SQLite:**
   * Las misiones se almacenan en SQLite con la clave de partición `user_phone`.
   * Cuando el investigador A guarda un personaje con notas, el investigador B no lo ve en su sesión.
3. **Exploración Ágil con Debounce y Filtros:**
   * Barra de búsqueda con retardo de 400ms para evitar peticiones redundantes a la red.
   * Filtro rápido por estado (*Todos, Vivos, Muertos, Desconocido*).
   * Paginación dinámica (scroll infinito).
4. **Modo Expedición (Offline):**
   * Detección activa de red mediante `connectivity_plus`.
   * Banner de advertencia cuando se pierde la conexión.
   * Consulta completa de personajes guardados para misiones y notas sin internet.
   * Respuestas descriptivas en búsquedas vacías o fallos de red con opción de reintentar.
5. **Centro de Notificaciones:**
   * Centro de eventos del multiverso accesible desde la barra superior con badge de avisos no leídos.
6. **Feedback Visual Estilo Apple (Píldoras Flotantes):**
   * Alertas contextuales tipo cápsula (`AppSnackBar`) adaptadas dinámicamente al tema claro y oscuro para confirmar acciones o reportar errores.
7. **Perfil de Investigador & Tema Dinámico:**
   * Credencial editable (nombre, rango, dimensión y notas) guardada en SQLite.
   * Conmutador dinámico de Tema Claro / Tema Oscuro.
8. **Registro de Hallazgos en Campo (Fase 2):**
   * Captura de ubicación real del dispositivo (latitud, longitud y precisión) al documentar un hallazgo vinculado a un personaje.
   * Selector compacto **Coord | Mapa** con visualización interactiva en **OpenStreetMap** (`flutter_map`) tanto al registrar como en el detalle del hallazgo, manteniendo el marcador y coordenadas en modo offline.
   * Evidencia fotográfica tomada desde cámara o seleccionada de la galería, copiada al almacenamiento interno de la app para sobrevivir a reinicios sin internet.
   * Manejo integral de contingencias: permisos denegados temporal o permanentemente, ubicación del dispositivo apagada, cambios de permisos en Ajustes al volver a la app y cancelaciones de cámara/galería sin cierres inesperados.
   * Historial de hallazgos en pestaña dedicada **Hallazgos** aislado por número celular del investigador, con selector en tarjetas con imagen, buscador y límite de 10 resultados visibles (`CharacterPickerSheet`).
9. **Pruebas Automatizadas Rigurosas:**
   * Suite de 39 pruebas unitarias y de widget que validan serialización, fallback offline, aislamiento multi-inquilino en SQLite (`sqflite_common_ffi`), servicios de ubicación/cámara, flujo de login OTP y flujo completo de hallazgos bajo contingencias.

---

## Cómo Probar la Funcionalidad de Fase 2

1. **Registro normal (con permisos concedidos) y Mapa OpenStreetMap:**
   * Inicia sesión con un número celular (ej. `5511111111`), verifica el código OTP (`1234`) en las 4 cajas (puedes probar esperar el contador de reenvío).
   * Abre cualquier personaje y pulsa **REGISTRAR HALLAZGO EN CAMPO** (o entra a la pestaña **Hallazgos**, toca **Nuevo hallazgo** y busca en el selector de tarjetas).
   * Concede el permiso de ubicación al solicitarlo y alterna entre **Coord** y **Mapa** para visualizar el pin en OpenStreetMap.
   * Adjunta una fotografía con **Tomar foto** o **Galería**, agrega observaciones y guarda; al abrir el registro verás en orden: tarjeta del personaje, GPS capturado (`Coord | Mapa`), Evidencia y Observaciones de Campo.
2. **Permisos denegados y cambio en Ajustes:**
   * Rechaza el permiso de ubicación o cámara; verifica que la app informa el estado sin cerrarse, ofrece reintentar y permite guardar bajo contingencia.
   * Si el permiso queda bloqueado permanentemente, pulsa **Abrir Ajustes**, habilita el permiso en Android y vuelve a la app: el estado se actualizará automáticamente.
3. **Ubicación desactivada y cancelaciones:**
   * Desactiva la ubicación del dispositivo y entra a registrar un hallazgo -> verás el aviso con botón **Activar ubicación** y podrás guardar sin coordenadas.
   * Abre cámara o galería y cancela con Atrás -> la app conserva cualquier imagen previa sin errores.
4. **Persistencia offline y aislamiento multi-investigador:**
   * Activa Modo Avión, cierra la app por completo y vuelve a abrirla -> en **Hallazgos** seguirán visibles tus reportes con coordenadas, fecha, notas y fotografía local.
   * Desde **Perfil**, cierra sesión e ingresa con otro número celular (ej. `5522222222`): los hallazgos del primer investigador no serán visibles ni modificables.

---

## Instrucciones para Ejecutar el Proyecto

### Prerrequisitos
* Flutter SDK (3.x o superior) instalado y en el PATH.
* Android Studio / Dispositivo físico Android conectado con depuración USB habilitada.

### Pasos
1. Clonar el repositorio:
   ```bash
   git clone (https://github.com/JosueAlejandro13/prub.git)
   cd multiverse_explorers
   ```
2. Instalar dependencias:
   ```bash
   flutter pub get
   ```
3. Verificar análisis estático:
   ```bash
   flutter analyze
   ```
4. Ejecutar suite de pruebas unitarias:
   ```bash
   flutter test
   ```
5. Ejecutar la aplicación en emulador o dispositivo conectado:
   ```bash
   flutter run
   ```

### Generación de APK Release
Para generar el archivo instalable Android:
```bash
flutter build apk --release
```
El archivo generado se ubicará en:  
`build/app/outputs/flutter-apk/app-release.apk`
