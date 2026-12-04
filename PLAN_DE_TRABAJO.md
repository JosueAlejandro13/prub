# Plan de Trabajo y Bitácora Técnica

**Proyecto:** Multiverse (Exploradores del Multiverso)  
**Organización Evaluadora:** MADD SYSTEMS S.A. DE C.V.  
**Candidato:** Desarrollador de Aplicaciones Móviles  
**Tecnología:** Flutter & Dart  

---

## 1. Plan Inicial

### 1.1 Problemas Identificados en el Reto
1. **Espacio de trabajo compartido y no aislado:** Los dispositivos móviles pasan de un investigador a otro. Los registros y selecciones de personajes no deben mezclarse entre colegas.
2. **Pérdida de información en expediciones sin internet:** Las fallas de conectividad impiden a los investigadores consultar los personajes previamente seleccionados para sus misiones.
3. **Dificultad de localización rápida:** Explorar más de 800 personajes en la API pública de Rick and Morty requiere un mecanismo ágil de búsqueda y filtrado.
4. **Retroalimentación deficiente:** Ausencia de retroalimentación clara cuando falla la red o cuando una búsqueda no arroja coincidencias.

### 1.2 Matriz de Tareas, Prioridad y Estimación

| Tarea | Prioridad | Estimación |
| :--- | :---: | :---: |
| **Configuración de Arquitectura Clean y Dependencias** (Riverpod, SQLite, Dio, Secure Storage) | Alta | 1.5 h |
| **Identificación Segura por Celular y Gestión de Sesión** (flutter_secure_storage) | Alta | 1.5 h |
| **Diseño y Persistencia en SQLite Multi-inquilino** (aislamiento por número celular) | Alta | 2.0 h |
| **Consumo de API con Dio, Paginación y Búsqueda con Debounce** | Alta | 2.5 h |
| **Manejo Offline y Estados de Red** (connectivity_plus, banner y fallback local) | Media | 1.5 h |
| **Detalle de Personaje y Registro de Notas de Misión** | Media | 1.0 h |
| **Verificación, Generación de Documentos y Empaquetado APK** | Alta | 1.0 h |
| **Total Estimado** | | **11.0 h** |

---

## 2. Bitácora de Desarrollo

### 2.1 Tareas Realizadas y Orden Cronológico
1. **Inicialización y Limpieza de Proyecto:** Creación del proyecto Flutter bajo la estructura modular Clean Architecture básica (`core`, `features/auth`, `features/characters`).
2. **Capa Core e Infraestructura:**
   - Creación de cliente HTTP con `dio` (`ApiClient`).
   - Implementación de `SecureStorageService` usando `flutter_secure_storage` para proteger el token y el teléfono en sesión.
   - Creación de `DatabaseHelper` con tablas `saved_characters` (con clave foránea compuesta por `user_phone`) y `cached_characters`.
   - Tema oscuro inspirado en la estética interdimensional de Rick and Morty (`AppTheme`).
3. **Módulo de Autenticación (`features/auth`):**
   - Entidad `Researcher` y repositorio `AuthRepositoryImpl`.
   - Simulación de token criptográfico basado en `sha256` y guardado en almacenamiento seguro.
   - Pantalla `LoginScreen` con validación de celular y código de 4 dígitos.
4. **Módulo de Personajes (`features/characters`):**
   - Modelos y mapeos bidireccionales JSON y SQLite.
   - Fuentes de datos: `CharacterRemoteDataSource` (API pública) y `CharacterLocalDataSource` (SQLite).
   - Coordinador `CharacterRepositoryImpl` que realiza caching automático al consumir red y fallback a SQLite cuando no hay conexión.
   - Notificadores Riverpod (`CharacterListNotifier` y `SavedCharactersNotifier`).
5. **Interfaz de Usuario y Experiencia Offline:**
   - Barra de búsqueda con temporizador `debounce` de 400ms para evitar saturación de red.
   - Filtros por estado (*Todos, Vivos, Muertos, Desconocido*).
   - Detección activa de red con banner de "Modo Expedición".
   - Pantalla de detalle con notas personalizadas para misiones.
   - Pantalla dedicada "Mis Misiones" exclusiva para el investigador activo.
6. **Suite de Pruebas Automatizadas y Calidad:**
   - Pruebas unitarias de serialización y modelos (`CharacterModel`).
   - Pruebas de aislamiento multi-inquilino en SQLite demostrando no colisión entre investigadores (`sqflite_common_ffi`).
   - Pruebas del repositorio con fallback offline y consumo de red.
   - Pruebas de autenticación con token seguro y cierre de sesión.
7. **Refinamiento de UX, Notificaciones y Feedback Visual:**
   - Implementación de notificaciones tipo píldora flotante estilo Apple con `top_snackbar_flutter` y adaptación dinámica a tema claro/oscuro.
   - Creación del Centro de Notificaciones con 10 eventos multiversales y badge reactivo.
   - Simplificación del campo de código a formato OTP visible con reenvío de SMS simulado.
   - Rediseño de la pantalla de Perfil con métricas de misión y credencial dimensional.

### 2.2 Decisiones Técnicas Clave
* **Uso exclusivo de Riverpod 3.x:** Se descartó combinar Provider y Riverpod simultáneamente para evitar duplicidad conceptual y mantener consistencia estricta en el árbol de dependencias.
* **Almacenamiento Seguro sobre SharedPreferences:** La sesión y el celular del investigador se gestionan mediante `flutter_secure_storage` para aprovechar el cifrado Keystore en Android.
* **Estrategia Offline Bajo Demanda vs Carga Masiva:** En lugar de saturar la red descargando las 42 páginas de la API en el login, se implementó almacenamiento bajo demanda: la búsqueda y navegación cachea lo consultado, mientras que los personajes marcados para misión se guardan íntegros con notas en SQLite asociados al número celular del investigador.
* **Aislamiento Multi-usuario en Base de Datos:** La tabla SQLite `saved_characters` utiliza `(id, user_phone)` como clave primaria. Esto permite que el dispositivo pase de un investigador a otro sin que los registros de uno sean visibles para el otro.

### 2.3 Dificultades y Soluciones
* **Dificultad:** La API de Rick and Morty responde con código HTTP 404 cuando una búsqueda no arroja coincidencias en lugar de una lista vacía.
  * **Solución:** En `CharacterRemoteDataSource`, se capturó `DioException` evaluando si el status code es 404, retornando una lista vacía para permitir que la capa de presentación muestre un mensaje explicativo al usuario en lugar de un error de conexión genérico.
* **Dificultad:** Dispositivos compartidos que cambian de manos.
  * **Solución:** Se agregó un botón visible para "Cambiar de Investigador" en la barra superior que limpia la sesión en el almacenamiento seguro y recarga el estado de Riverpod sin eliminar los datos locales de cada investigador en SQLite.

### 2.4 Pendientes y Mejoras Futuras (Fase 1)
* **Descarga offline de imágenes en disco:** Resuelto para evidencias de campo en Fase 2 mediante copia interna con `path_provider`.
* **Sincronización remota bidireccional:** Añadir sincronización contra un backend propio cuando se habilite infraestructura de servidor.

---

## 3. Plan de la Fase 2 · Registro de Hallazgos en Campo

### 3.1 Problemas Identificados en la Fase 2
1. **Ausencia de georreferencia y evidencia fotográfica por hallazgo:** Los investigadores podían guardar personajes con notas generales, pero no documentar dónde ni cuándo ocurrió cada encuentro en campo con fotografía real.
2. **Restricciones y estados cambiantes del dispositivo:** El acceso a ubicación o cámara puede ser denegado temporal o permanentemente, los servicios GPS pueden estar apagados o cambiar mientras la app está en segundo plano, y el usuario puede cancelar cámara o galería en cualquier momento.
3. **Volatilidad de archivos temporales y desconexión prolongada:** Las fotos capturadas o seleccionadas desde caché temporal pueden eliminarse al reiniciar; además, en expediciones sin red los hallazgos deben seguir disponibles y estrictamente aislados por investigador en dispositivos compartidos.

### 3.2 Matriz de Tareas, Prioridad y Estimación (Fase 2)

| Tarea | Prioridad | Estimación |
| :--- | :---: | :---: |
| **Dependencias y permisos mínimos Android/iOS** (`geolocator`, `flutter_map`, `latlong2`, `image_picker`, `permission_handler`, `path_provider`) | Alta | 0.75 h |
| **Migración SQLite v4 (`field_findings`) y copia persistente de fotografías** | Alta | 1.50 h |
| **Servicios de ubicación, cámara/galería y motor de contingencias** | Alta | 1.50 h |
| **UI de registro, historial y detalle de hallazgos + observador de ciclo de vida** | Alta | 1.75 h |
| **Pruebas automatizadas (unitarias + widget), documentación y APK release** | Alta | 1.50 h |
| **Total Estimado Fase 2** | | **7.00 h** |

---

## 4. Bitácora de Desarrollo (Fase 2)

### 4.1 Tareas Realizadas
1. **Configuración de paquetes y permisos mínimos:** Se agregaron `geolocator`, `flutter_map`, `latlong2`, `image_picker`, `permission_handler` y `path_provider` en `pubspec.yaml`. En `AndroidManifest.xml` se declararon únicamente `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` y `CAMERA` (con `required="false"`), evitando permisos de ubicación en segundo plano o almacenamiento amplio innecesario.
2. **Persistencia multi-inquilino en SQLite (v4) y almacenamiento de fotos:**
   - Se creó la tabla `field_findings` en `DatabaseHelper` con índice `idx_field_findings_user_created` y partición estricta por `user_phone`.
   - Se implementó `FindingPhotoStorageService` para copiar cada foto capturada o elegida hacia `ApplicationDocumentsDirectory/findings/<user_phone>/`, evitando pérdida al reiniciar o al limpiarse la caché del sistema operativo.
3. **Servicios desacoplados con contingencias:**
   - `LocationService` (`LocationPlatformAdapter`): verifica GPS activo antes de pedir permiso, distingue `denied` vs `permanentlyDenied`, aplica `timeout` de 12 s con respaldo a `getLastKnownPosition()` y expone accesos a Ajustes.
   - `MediaService` (`MediaPlatformAdapter`): solicita permiso de cámara solo al presionar **Tomar foto**, usa el selector nativo del sistema para **Galería** y maneja cancelaciones (`null`) y `PlatformException` sin cierres inesperados.
4. **Interfaz de campo, mapa OpenStreetMap, login OTP y ciclo de vida:**
   - `CreateFindingScreen`: captura inicial al entrar, botones de contingencia ("Activar ubicación", "Abrir Ajustes", "Reintentar GPS"), botones verdes de **Tomar foto** y **Galería**, guardado permitido aun bajo contingencias (registrando `location_status` y `photo_status`), y `WidgetsBindingObserver` para re-evaluar permisos automáticamente al regresar de Ajustes (`AppLifecycleState.resumed`).
   - `FindingLocationPreview`: selector compacto tipo píldora verde **Coord | Mapa** que alterna entre coordenadas textuales y un mapa interactivo **OpenStreetMap** (`FlutterMap`) con marcador, botón de re-centrado y aviso no bloqueante cuando no hay conexión.
   - `FindingsScreen` y `CharacterPickerSheet`: nueva pestaña **Hallazgos** en `HomeScreen` con selector modal en tarjetas con imagen, buscador superior derecho y límite de 10 resultados visibles (alimentado offline desde misiones guardadas y caché local).
   - `FindingDetailScreen`: presenta en orden la tarjeta del personaje, el bloque de GPS capturado (`Coord | Mapa`), la tarjeta **Evidencia** (`Image.file`) y **Observaciones de Campo**, más eliminación restringida al investigador activo.
   - `LoginScreen` (paso 2): rediseñado como vista **Verificar Código** con logo centrado, 4 cajas OTP individuales, contador de reenvío (`40s`) con overlay de carga y retorno con el botón atrás del sistema (`PopScope`).
   - Integración directa en `CharacterDetailScreen` mediante el botón **REGISTRAR HALLAZGO EN CAMPO**.

### 4.2 Decisiones Técnicas Clave
* **Snapshot del personaje en `field_findings`:** Guardar `character_name`, `character_status`, `character_species` y `character_image` junto al hallazgo garantiza que el reporte se muestre íntegro tras reiniciar sin internet, incluso si la caché general cambia.
* **OpenStreetMap con `flutter_map` en lugar de SDK propietario:** Permite mostrar la ubicación en mapa directamente dentro de las tarjetas sin requerir llaves de API ni configuración nativa extra, conservando el marcador y las coordenadas visibles aun sin internet.
* **Degradación elegante sin bloqueo:** Si el GPS está desactivado o el permiso de cámara/ubicación fue rechazado, el investigador recibe orientación clara y puede seguir guardando el hallazgo registrando el motivo de contingencia.
* **Adaptadores inyectables en servicios:** Desacoplar `Geolocator` y `ImagePicker`/`Permission` detrás de interfaces permitió cubrir todos los escenarios de error, timeout y denegación mediante pruebas automatizadas reproducibles.

### 4.3 Dificultades y Soluciones
* **Dificultad:** `permission_handler_android 14.1.1` (incluido con `permission_handler ^13.0.2`) exigía compilar contra Android SDK 37 (`android-37`), generando fallo de compilación en entornos con SDK 34–36.
  * **Solución:** Se fijó `permission_handler: ^12.0.1` (`12.0.3` / `permission_handler_android 13.0.1`), logrando compatibilidad total y compilación limpia del APK release.
* **Dificultad:** Las rutas devueltas por cámara o selector de archivos pueden apuntar a directorios temporales de caché que el sistema operativo borra tras reinicios.
  * **Solución:** `FindingRepositoryImpl` delega en `FindingPhotoStorageService` para copiar la imagen al directorio privado de documentos de la aplicación antes de guardar la ruta en SQLite, y elimina el archivo cuando el investigador borra su hallazgo.
* **Dificultad:** Si el investigador habilita permisos o activa el GPS en Ajustes del sistema y regresa a la app, la pantalla anterior quedaba con el mensaje viejo.
  * **Solución:** `CreateFindingScreen` implementa `WidgetsBindingObserver` y al recibir `AppLifecycleState.resumed` re-verifica silenciosamente permisos y GPS, disparando la captura de coordenadas automáticamente si ya fueron habilitados.

### 4.4 Pendientes y Mejoras Futuras (Fase 2)
* **Sincronización remota de hallazgos y evidencias:** Subir hallazgos locales a un backend cuando exista conectividad y API de servidor.
* **Compresión/miniaturas dedicadas:** Generar thumbnails separados si el volumen de fotografías de campo crece considerablemente.

---

## 5. Pruebas Realizadas (Fase 2)

### 5.1 Suite Automatizada Ejecutada (`flutter test` y `flutter analyze`)
* **Análisis estático (`flutter analyze`):** Sin advertencias ni errores.
* **Persistencia y aislamiento SQLite (`test/unit/field_finding_repository_test.dart`):**
  * Serialización/reconstrucción de estados capturados y estados de contingencia (`service_disabled`, `cancelled`).
  * Copia persistente de fotografía en disco interno y verificación de disponibilidad tras eliminar el archivo temporal original.
  * Aislamiento multi-investigador: los hallazgos del investigador A no son visibles ni eliminables por el investigador B.
* **Contingencias de ubicación y cámara (`test/unit/findings_services_test.dart`):**
  * Captura exitosa con permiso concedido y GPS activo.
  * GPS desactivado (`serviceDisabled`) sin disparar solicitudes innecesarias.
  * Permiso denegado temporalmente (`denied`) y bloqueado permanentemente (`permanentlyDenied`).
  * `TimeoutException` con fallback a `getLastKnownPosition()` y estado `unavailable` sin caché.
  * Re-verificación de cambio de permiso al volver de Ajustes (`checkAccessState()`).
  * Cancelación en cámara y en galería (`MediaOutcome.cancelled`) y captura de `PlatformException` sin cierres inesperados.
* **Pruebas de flujo UI (`test/widget/findings_flow_test.dart` y `test/widget/login_flow_test.dart`):**
  * Guardado completo en `CreateFindingScreen` bajo GPS desactivado y cancelación de cámara.
  * Visualización de accesos a Ajustes ante permisos bloqueados permanentemente.
  * Aislamiento visual por investigador en `FindingsScreen`.
  * Selector `CharacterPickerSheet` con límite de 10 tarjetas y filtrado desde el buscador.
  * Alternancia **Coord | Mapa** en `FindingLocationPreview` renderizando `FlutterMap`.
  * Orden de secciones en `FindingDetailScreen` (personaje, GPS capturado, Evidencia y Observaciones de Campo).
  * Flujo de `LoginScreen` paso 2 (**Verificar Código**) con 4 cajas OTP, contador de reenvío y overlay de carga.
  * Total de suite automatizada: **39 pruebas pasando** (`flutter test`).

### 5.2 Matriz de Verificación en Dispositivo / Emulador Android
1. **Permisos aceptados:** Al abrir "Registrar hallazgo en campo" por primera vez, aceptar ubicación y luego pulsar "Tomar foto" aceptando cámara -> captura latitud/longitud real, precisión y fotografía persistida.
2. **Permiso denegado y cambio posterior en Ajustes:** Rechazar ubicación/cámara ("No permitir" dos veces en Android) -> aparece botón "Abrir Ajustes"; habilitar permiso en Ajustes del sistema y regresar a la app -> la app detecta el cambio en `resumed` y actualiza/captura sin reiniciar.
3. **Ubicación desactivada:** Apagar el interruptor de Ubicación del teléfono -> muestra "Sin GPS (ubicación apagada)" con botón "Activar ubicación" y permite guardar bajo contingencia sin crashear.
4. **Cancelaciones:** Abrir cámara o galería y presionar el botón Atrás/Cancelar -> conserva cualquier foto previa, informa la cancelación y permite continuar.
5. **Recuperación offline y multi-investigador:** Activar Modo Avión, cerrar por completo la app y volver a abrirla -> la sesión permanece activa, la pestaña **Hallazgos** muestra coordenadas, fecha, notas y foto local (`Image.file`); al cambiar de investigador en Perfil, se muestran únicamente los hallazgos del nuevo número celular.
