# UCB Perdidos
App móvil (Flutter) para reportar y encontrar objetos perdidos en la universidad, con IA.

El estado se gestiona con Riverpod. Ver [arquitectura y pruebas](MIGRACION_RIVERPOD.md) y [guía de defensa](RIVERPOD_EXPLICADO.txt).

**Para ver los reportes que ya existen en Supabase**, seguí la [guía de reconexión](GUIA_NUBE.md). El ZIP incluye `env.example.json` como plantilla. La configuración del proyecto del equipo se tiene que pasar a Flutter al compilar o ejecutar.

## Qué hace
- **Publicar** un objeto perdido o encontrado, con foto opcional de la cámara o la galería. El lugar se puede escribir en el reporte.
- **OCR local (ML Kit, Android):** al elegir la foto se lee el texto (marca, nombre en un carnet, serie). Funciona sin internet.
- **IA con Gemini (visión):** el botón "IA" manda la foto + el texto del OCR y rellena *qué es*, *descripción* y *categoría*.
- **Coincidencias con IA:** al publicar, Gemini compara el objeto con los del tipo contrario ("perdí" vs "encontré") y muestra un porcentaje y el motivo. Si no hay IA, usa un cálculo local por palabras.
- **Avisos dentro de la app** (campana) cuando hay una coincidencia fuerte (70% o más).
- **Reclamar un objeto** con una pregunta de verificación; la IA acepta respuestas equivalentes ("colorado" = "rojo").
- **Buscar y filtrar** por texto (incluye el texto leído por OCR) y por categoría.
- **Guardado en el teléfono:** las publicaciones y avisos no se pierden al cerrar la app.
- Modo claro/oscuro automático.

## Correr
1. `flutter pub get`
2. Crea una API key en https://aistudio.google.com/apikey
3. Corre pasando la clave (NO la pegues en el código ni la subas a GitHub):

```
flutter run --dart-define=GEMINI_API_KEY=tu-clave
```

Opcional: `--dart-define=GEMINI_MODEL=gemini-3.5-flash-lite` (es el modelo por defecto).

También se puede usar OpenAI configurando únicamente `OPENAI_API_KEY` para la IA y, si se desea, `OPENAI_MODEL`. Gemini tiene prioridad si se configuran ambas claves. Sin claves de IA se puede publicar manualmente y usar la comparación local.

> Una clave dentro de un APK se puede extraer. Para la demo está bien; en producción
> las llamadas a Gemini deben pasar por un backend.

## Límites actuales
- Sin configuración de Supabase, los datos viven en **cada teléfono**.
- Los avisos son **dentro de la app**, no notificaciones push del sistema (también requieren backend).
- El OCR con ML Kit solo funciona en Android.

## Nube compartida (opcional)

Con `SUPABASE_URL` y `SUPABASE_KEY` los reportes y fotos se comparten entre celulares
(se sincroniza cada 5 segundos). Pasos y SQL en `GUIA_NUBE.md`.

```
flutter run --dart-define-from-file=env.json
```

## Tests
`flutter test`

## Roadmap
- [x] Publicar objeto con foto
- [x] OCR local con ML Kit (Android) integrado al publicar
- [x] IA real (Gemini) para describir la foto y elegir categoría
- [x] Coincidencias perdido <-> encontrado con IA
- [x] Guardado local, avisos en la app, filtros por categoría
- [x] Base compartida opcional con Supabase
- [ ] Notificaciones push
- [ ] Login con correo universitario
