# UCB Perdidos con Riverpod

## Auditoría previa

Se revisaron los 39 archivos de lib y test, el árbol de plataformas, la configuración Flutter, Gradle, el manifiesto Android y el canal Kotlin. El directorio recibido carecía de historial Git. Se conservó el contenido original en `respaldo_original_ucb.zip` (169 archivos, sin compilaciones, cachés ni archivos de entorno).

Con Flutter estable 3.47.1 y Dart 3.13.1, `flutter analyze` terminó sin incidencias. En `flutter test` pasaron 31 de 34 pruebas. Fallaron las dos variantes de letra grande en `flujo_reportes_test.dart` (línea original 106, «Todas las categorías» fuera del área construida) y el avance del tutorial en `nube_service_test.dart` (línea 139, segunda página).

Había 53 llamadas a `setState` distribuidas entre Inicio (16), publicación (23), detalle (3), tutorial (1) y OCR (10). Un `ValueNotifier` global comunicaba Perfil con MaterialApp.

## Qué cambió y por qué

Antes, `_HomeScreenState` cargaba y modificaba dos listas. Guardaba los cambios, mantenía el temporizador y las firmas de Supabase, filtraba y abría otras pantallas con referencias a las listas y callbacks. Detalle cambiaba el mismo `Item` que Inicio y revertía el reclamo a mano si fallaba el disco. Publicación combinaba los controladores de texto con el OCR, la IA y la escritura de la foto. El lector independiente repetía la llamada nativa.

Una pantalla de detalle podía conservar una referencia vieja cuando una descarga sustituía el reporte. Además, calcular una escritura antes de terminar la anterior podía perder un cambio. Se eligió una sola fuente de datos, una cola que transforma la última versión y consultas por identificador que siguen los cambios.

```mermaid
flowchart TD
  H[HomeScreen con listas y temporizador] --> A[AlertasScreen]
  H --> C[CoincidenciasScreen]
  H --> D[DetalleScreen]
  H --> P[PublishScreen]
  P -->|onGuardar| H
  D -->|objeto mutable y onGuardar| H
  H --> S[StorageService]
  H --> N[NubeService]
  F[Perfil] --> T[ValueNotifier global]
  T --> M[MaterialApp]
```

Ahora `ProviderScope` aloja el estado de la sesión. Las pantallas observan los datos y envían acciones. Los providers coordinan las operaciones. Los servicios se ocupan del disco, red, texto y plataforma. Los modelos son inmutables. Los controladores de desplazamiento, edición, foco, página y animación permanecen con sus widgets. Se mantienen `Navigator`, `rutaSuave`, `MaterialPageRoute`, el tema, los recursos y las transiciones.

```mermaid
flowchart TD
  S[ProviderScope] --> A[PerdidosApp]
  A --> T[Tema y tutorial]
  A --> UI[Pantallas Consumer]
  UI --> P[Publicación]
  UI --> F[Filtros y lista filtrada]
  UI --> C[Coincidencias y búsquedas]
  UI --> R[Reclamos por ID]
  UI --> AV[Avisos y contador]
  UI --> N[Sincronización]
  P --> O[OCR por flujo]
  P --> D[Reportes y alertas]
  C --> N
  C --> D
  R --> D
  F --> D
  AV --> D
  N --> D
  D --> G[StorageService]
  N --> B[NubeService]
  O --> L[OcrService y ML Kit]
  P --> I[IaService]
  C --> X[MatchService]
  R --> V[VerificacionService]
  V --> I
  X --> I
```

Las flechas indican dependencias o llamadas. Un cambio en el estado observado hace que Riverpod vuelva a evaluar a sus consumidores. `Reportes` no importa el controlador de sincronización. Este observa la carga y las escrituras locales, y solicita la mezcla a través de la misma cola.

## Mapa de providers

Los once archivos de la tabla están en `lib/providers/`. Cada nombre de la primera columna termina en `_provider.dart`.

| Archivo | Providers y responsabilidades |
| --- | --- |
| reportes | `reportesProvider` expone `AsyncValue<DatosGuardados>`, carga, crea, actualiza, reclama y reintenta. `itemsProvider` proyecta los objetos, `porIdProvider` los indexa, `reporteProvider(id)` observa uno y `resumenProvider` calcula los contadores. `reclamoProvider(id)` verifica y bloquea intentos repetidos. |
| alertas | `alertasProvider` proyecta los avisos del mismo estado. `pendientesProvider` cuenta los pendientes y `marcarLeidasProvider` guarda la lectura al regresar. La función pura `agregarAvisos` evita repetir el mismo mensaje para el mismo reporte. |
| coincidencias | `busquedasProvider` registra los identificadores en proceso, solicita puntajes y guarda los vínculos recíprocos. `coincidenciasProvider` ordena pares activos y `relacionadasProvider(id)` alimenta las tarjetas y el detalle. |
| filtros | `filtrosProvider` administra texto, categoría, tipo y limpieza. `filtradosProvider` combina estos criterios con los reportes y llama a `BusquedaService`. |
| publicacion | `publicacionProvider` controla `Borrador`, pasos, validación, foto, sugerencias, errores, bloqueo y reintentos. `fotoPublicacionProvider` es un alias de la instancia OCR de este formulario. |
| ocr | `ocrProvider(flujo)` separa publicación y lector independiente. Conserva selección, lectura en curso, texto y mensajes. |
| tema | `temaProvider` carga y guarda el modo del sistema, claro u oscuro. `PerdidosApp` observa el resultado. |
| onboarding | `onboardingVistoProvider` consulta y actualiza la preferencia. `onboardingProvider` administra la página actual y evita finalizar dos veces. Volver desde Perfil crea otra sesión del tutorial. |
| navegacion | `navegacionProvider` guarda el índice de Inicio, Coincidencias o Perfil. |
| sincronizacion | `sincronizacionProvider` gestiona el temporizador, la operación compartida en curso, las firmas, las descargas y las subidas. Expone `EstadoNube` para distinguir modo local, conexión inicial, sincronización confirmada, error de descarga y cambios pendientes. |
| servicios | `cargarDatosProvider`, `guardarDatosProvider` y `guardarFotoProvider` exponen la persistencia. `buscarParesProvider` y `verificarRespuestaProvider` exponen los algoritmos. `nubeActivaProvider`, `traerProvider`, `subirProvider` y `autorProvider` conectan con Supabase. `iaActivaProvider`, `nombreIaProvider` y `describirFotoProvider` conectan con IA. `ocrDisponibleProvider`, `leerTextoProvider` y `elegirFotoProvider` conectan el lector y la cámara. |

## Cómo se publica

```mermaid
sequenceDiagram
  actor U as Estudiante
  participant P as PublishScreen
  participant B as Publicacion
  participant R as Reportes
  participant D as StorageService
  participant H as HomeScreen
  participant M as Busquedas
  U->>P: Elige tipo, foto y datos
  P->>B: editar y siguiente
  B->>B: Validar tipo, título y par pregunta/respuesta
  B->>D: Guardar foto si corresponde
  B->>B: Esperar OCR e identificar al autor
  B->>R: crear con el ID del borrador
  R->>D: Escribir objetos y alertas en orden
  alt Fallo
    R-->>B: false
    B-->>P: Conservar campos, ID y ruta para reintentar
  else Confirmado
    R-->>B: true
    P-->>H: Regresar con el ID
    H->>M: buscar por ID
    M->>M: Esperar sincronización y puntuar candidatos
    M->>R: Guardar vínculos y aviso si procede
    M-->>H: Mejor coincidencia para el diálogo
  end
```

Se permite publicar sin foto, descripción ni lugar. Para un objeto encontrado, pregunta y respuesta se completan juntas o quedan vacías. Se bloquea el doble envío mientras se guarda y después del éxito. El borrador se libera al salir, incluso si se cancela. Atrás dentro del formulario conserva los campos. La búsqueda no bloquea la confirmación local.

`MatchService` mantiene los criterios originales. Compara tipos opuestos y excluye reclamados. En local aporta hasta 70 puntos por palabras, 20 por categoría común distinta de Otros y 10 por lugar. El mínimo local es 45. La IA recibe hasta 12 candidatos y se conservan resultados desde 50. Si la IA falla se aplica el cálculo local. El aviso requiere al menos 70 puntos. Se vuelve a comprobar el estado del candidato al guardar, por si se reclamó durante la consulta.

## OCR e inteligencia artificial

```mermaid
flowchart LR
  P[Publicación] -->|automático en Android| A[OCR de publicación]
  R[Reconocer texto] -->|pulsar Leer| B[OCR independiente]
  A --> S[OcrService]
  B --> S
  S --> K[MethodChannel ucb_perdidos/ocr]
  K --> M[MainActivity.kt y ML Kit]
  M -->|resultado de la solicitud| S
  A --> I[IA y guardado esperan la misma lectura]
  B --> C[Texto seleccionable y copiar]
```

Cada flujo obtiene su propio estado mediante `family`. La publicación conserva el límite de diez segundos de lectura. Un fallo de OCR permite continuar. Se comprueba que la foto siga siendo la seleccionada y que el provider siga vivo al recibir las respuestas. Las sugerencias rellenan únicamente campos vacíos.

**Diferencia detectada en la auditoría.** El código de `IaService`, las pruebas y el README raíz utilizaban Gemini. El encargo y el README de `lib` mencionaban OpenAI. Se mantuvo Gemini y se habilitó la opción OpenAI mediante el cliente HTTP existente. Si hay dos configuraciones se usa Gemini. Con solo `OPENAI_API_KEY` se utiliza OpenAI para texto e imagen, con `OPENAI_MODEL` opcional y `gpt-4o-mini` como valor por defecto. El formato sigue la [guía de imágenes de OpenAI](https://developers.openai.com/api/docs/guides/images-vision). En ausencia de configuración de IA se puede publicar a mano y comparar localmente. El APK de comprobación se construye sin claves.

## Sincronización y persistencia

**Recuperación de reportes de una instalación anterior.** Este proyecto lee `SUPABASE_URL` y `SUPABASE_KEY` al compilar. El ZIP solo incluye una plantilla. Para acceder a los datos existentes hace falta el archivo de configuración privado del proyecto original. La [guía de reconexión](GUIA_NUBE.md) explica cómo verificar el acceso y compilar con las variables correctas. Se evita una segunda descarga al persistir la respuesta de la primera.

```mermaid
flowchart TD
  A[Inicio observa sincronizacionProvider] --> B{Nube configurada}
  B -->|No| C[Usar solo almacenamiento local]
  B -->|Sí| D[Carga, cambio local o intervalo de 5 segundos]
  D --> E{Hay una operación en curso}
  E -->|Sí| F[Esperar la misma operación]
  E -->|No| G[Leer autor y descargar]
  G -->|Sin red| H[Conservar pendientes para otro ciclo]
  G -->|Respuesta válida| I[Comparar JSON por ID y mezclar en la cola]
  I --> J[Persistir cambios y avisos]
  J --> K[Subir versiones diferentes]
  K -->|Éxito| L[Registrar firmas confirmadas]
  K -->|Fallo| H
  A -->|Al destruirse| Z[Cancelar temporizador]
```

- `DatosGuardados` reúne reportes y alertas. Las listas y las coincidencias se exponen como inmutables. Los indicadores `recuperado` y `errorGuardado` existen en memoria. El JSON mantiene las claves, fechas ISO, identificadores, datos del autor y campos opcionales.
- Se conserva la lectura de `ucb_perdidos_datos_v1` y `ucb_perdidos_datos_respaldo_v1`. Si falla la principal se señala la recuperación. Si fallan ambas se muestra el error y se evita sobrescribir el almacenamiento. El botón Reintentar permite otra carga.
- Una firma representa el JSON conocido de un objeto. Si la versión local coincide con la última confirmada se acepta el cambio remoto. Ante cambios en ambos lados se conserva el reclamo de cualquiera de ellos y se unen las coincidencias por ID. Los vínculos nuevos de reportes propios pueden generar avisos. Las firmas se reconstruyen en cada sesión.
- Los reportes y reclamos solo se confirman si la escritura local tiene éxito. Si falla la escritura de avisos, coincidencias o una mezcla, se mantienen en memoria con un aviso para reintentar. Cerrar la app antes de reintentar puede perder esos cambios pendientes.
- La foto puede ser una URL de Supabase, un archivo local o los datos codificados de la versión web. Si la subida de la foto falla se conserva la copia local según el servicio original. Una ruta privada del teléfono no permite ver la imagen desde otro dispositivo.
- No se cambió el servidor. La configuración, los límites de la demo sin login y el procedimiento con dos teléfonos se describen en [GUIA_NUBE.md](GUIA_NUBE.md).

## Reclamos

```mermaid
flowchart TD
  A[Detalle recibe un ID] --> B[Usuario confirma y responde si hay pregunta]
  B --> C[Reclamo.verificar]
  C -->|Respuesta incorrecta| D[Avisar y mantener disponible]
  C -->|Correcta o sin pregunta| E[Validar de nuevo el reporte en la cola]
  E --> F[Crear copia con reclamado en true]
  F --> G{Guardado local}
  G -->|Falla| H[Conservar versión anterior y mostrar error]
  G -->|Éxito| I[Actualizar detalle, resumen y pares activos]
```

La verificación conserva la normalización de mayúsculas y tildes y el uso opcional de IA para equivalencias. Se verifica que el objeto siga disponible y que la pregunta y respuesta no hayan cambiado mientras se esperaba.

## Fragmentos del proyecto

El índice observado por Detalle evita entregar toda la lista a la ruta. En `reportes_provider.dart` se selecciona únicamente el elemento solicitado.

```dart
final reporteProvider = Provider.autoDispose.family<Item?, String>(
  (ref, id) => ref.watch(porIdProvider.select((items) => items[id])),
);
```

El contador de la campana se deriva en `alertas_provider.dart`. Leer un aviso sustituye el objeto en la cola y el número se vuelve a calcular.

```dart
final pendientesProvider =
    Provider((ref) => ref.watch(alertasProvider).where((a) => !a.leida).length);
```

En `perfil_screen.dart`, la pantalla solicita la operación y muestra un mensaje si falla la preferencia.

```dart
final ok = await ref.read(temaProvider.notifier).cambiar(modo);
```

## Inventario contrastado con el respaldo

**Archivos creados**

- Los once archivos de `lib/providers/` son `reportes_provider.dart`, `alertas_provider.dart`, `coincidencias_provider.dart`, `filtros_provider.dart`, `publicacion_provider.dart`, `ocr_provider.dart`, `tema_provider.dart`, `onboarding_provider.dart`, `navegacion_provider.dart`, `sincronizacion_provider.dart` y `servicios_provider.dart`.
- Las pruebas nuevas están en `test/providers_test.dart` y `test/sincronizacion_provider_test.dart`.
- El script `compilar_con_nube.ps1` verifica la configuración y consulta cuántos reportes puede leer la app antes de compilar. Se comprobó que rechaza la falta de archivo y la plantilla sin configurar. La comprobación real de red sigue pendiente.
- La raíz contiene `MIGRACION_RIVERPOD.md`, [RIVERPOD_EXPLICADO.txt](RIVERPOD_EXPLICADO.txt) y `respaldo_original_ucb.zip`. El SHA-256 del respaldo es `D12B49236DB7F92A93573CC6DF910F35D9AF12AB90374543543638BBFF8D419F`. Para inspeccionarlo conviene extraerlo en otra carpeta y conservar aparte el directorio de trabajo.

**Archivos originales modificados (32)**

| Carpeta | Archivos | Cambio |
| --- | --- | --- |
| Raíz | `pubspec.yaml`, `pubspec.lock`, `README.md`, `GUIA_NUBE.md` | Dependencia, resolución, ejecución y reconexión |
| lib | `main.dart`, `README.md` | Ámbito raíz, tema y tutorial. Aclaración sobre la IA y persistencia |
| lib/models | `item.dart`, `alerta.dart` | Campos finales, listas de solo lectura y copias |
| lib/screens | `home_screen.dart`, `publish_screen.dart`, `detalle_screen.dart`, `alertas_screen.dart`, `coincidencias_screen.dart`, `perfil_screen.dart`, `onboarding_screen.dart`, `reconocer_texto_screen.dart` | Las ocho pantallas consumen providers |
| lib/theme | `app_theme.dart` | Se retira el ValueNotifier global |
| lib/services | `storage_service.dart`, `ocr_service.dart`, `ia_service.dart` | Estado inmutable, canal único y opción de IA |
| lib/services | `busqueda_service.dart`, `match_service.dart`, `nube_service.dart`, `preferencias_service.dart`, `texto_util.dart` | Formato y aclaración de comentario en MatchService, sin cambiar los algoritmos |
| test | `flujo_reportes_test.dart`, `ia_service_test.dart`, `nube_service_test.dart`, `reconocer_texto_test.dart`, `servicios_test.dart`, `widget_test.dart`, `persistencia_mejorada_test.dart` | Adaptación, ampliación de cobertura y formato. El último archivo solo cambió por formato |

`verificacion_service.dart`, los widgets visuales, la implementación Kotlin, el manifiesto Android y el SQL de Supabase permanecen intactos. Se excluyen del inventario de código las cachés y los archivos generados por Flutter y Gradle.

## Dependencias

La única dependencia directa agregada fue [flutter_riverpod](https://pub.dev/packages/flutter_riverpod/versions/3.5.0) con restricción `^3.5.0` y resolución 3.5.0. Pub incorporó como transitivas `riverpod 3.5.0`, `cupertino_ui 1.1.8`, `fixnum 1.1.1`, `flutter_localizations 0.0.0` del SDK, `intl 0.20.3`, `listen 1.0.1`, `material_ui 1.14.0`, `state_notifier 1.0.0` y `uuid 4.7.0`. No se importó la API legacy ni se utilizó generación de código. Se conservaron las versiones previamente resueltas de los demás paquetes.

## Resultados del 14 de diciembre de 2026

| Comprobación | Resultado observado |
| --- | --- |
| Conteo en lib y test | 53 llamadas a `setState` antes y 0 después. El único `ValueNotifier` global se eliminó |
| `flutter pub get` | Correcto. Pub informó de 15 versiones más recientes incompatibles con las restricciones actuales. Se mantuvieron las versiones del proyecto |
| `dart format lib test` | 51 archivos procesados en la pasada final |
| `flutter analyze` | Sin incidencias. Se corrigieron las observaciones de estilo y una aserción de nulidad redundante detectadas durante la migración |
| `flutter test --no-pub --reporter expanded` | 52 aprobadas, 0 fallidas. Las 34 originales se conservaron y se añadieron 18, incluidas las pruebas de descarga inicial y reconexión |
| `flutter build apk --debug` | Correcto. Gradle completó la última compilación en 29,9 s. Java advirtió sobre el acceso nativo de Gradle |
| `apksigner verify --verbose` | Firma v2 válida con un firmante. Se confirmó la presencia de los modelos ML Kit en el paquete |

APK local generado en `build/app/outputs/flutter-apk/app-debug.apk` (229 867 440 bytes). SHA-256 `ADC82A5227B3809DFF38864D03B54F2328DD0F49881EBBA2CC26BE9EDC3ED3CB`. La distribución del código fuente no incluye ese APK ni el respaldo original.

Las dos pruebas originales con letra grande ahora desplazan la lista hasta el control de categorías antes de comprobarlo. El tutorial inicia la animación con un primer cuadro, adelanta el tiempo y comprueba el resultado. Se conservaron las expectativas. En las pruebas aisladas de pantallas se instala `ProviderScope` y se prepara explícitamente la preferencia de primera ejecución.

Las pruebas nuevas cubren copias inmutables, serialización de escrituras, datos dañados, publicación de ambos tipos, filtros, bloqueo de duplicados, avisos, reclamos, respuestas tardías, reintento de IA, tema y tutorial. Se probaron el modo local, la mezcla de versiones y el intervalo de sincronización con dependencias sustituidas. También se comprobaron la solicitud de imagen y la de texto de OpenAI con un cliente HTTP de prueba.

## Validación pendiente con equipos reales

1. Instalar el APK en Android. Revisar el tutorial, la navegación con letra grande y ambos temas. Reiniciar y comprobar los datos, los avisos y el tema.
2. Probar cámara, galería, denegación de permiso y lectura de una etiqueta sin datos personales. Repetir sin conexión y copiar el resultado. Verificar la fotografía después de reiniciar.
3. En una compilación de prueba configurada por el equipo, validar las respuestas reales de Gemini y OpenAI por separado. Comprobar que una sugerencia tardía respeta los campos escritos a mano.
4. Usar dos dispositivos y un entorno de pruebas de Supabase ya configurado. Verificar fotos, autor, un solo aviso, reclamos, pérdida de conexión, reconexión y cambios simultáneos. Comprobar el comportamiento al pasar a segundo plano.

La migración del estado está implementada y validada en el entorno local. Las pruebas de HTTP y del canal nativo usan sustituciones. La compilación y la firma del APK no demuestran por sí solas el funcionamiento de servicios remotos ni de la cámara física.
