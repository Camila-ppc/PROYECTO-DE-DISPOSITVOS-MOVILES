# Probar con dos celulares (base compartida en Supabase)

## Volver a ver los reportes existentes

Usá el **mismo proyecto de Supabase del equipo**. Para reconectar una app ya configurada, omití la creación de la base y la ejecución de SQL. Una base nueva aparecería vacía.

1. Recuperá el archivo privado `env.json` de la versión que funcionaba y ponelo junto a `pubspec.yaml`. Si no lo tenés, copiá `env.example.json` como `env.json` y completá `SUPABASE_URL` y `SUPABASE_KEY` con la URL y la clave pública **publishable** o **anon** del proyecto original. Omití las variables de IA si no se usan. No incluyas claves administrativas ni compartas este archivo.
2. En PowerShell, desde la raíz del proyecto, ejecutá `.\compilar_con_nube.ps1 -SoloVerificar`. Consulta el recuento de reportes visibles mediante una petición de lectura. No muestra los reportes ni las claves. Si el total es cero, revisá el proyecto y el acceso de lectura con el equipo.
3. Usá `.\compilar_con_nube.ps1` para verificar y generar el APK en `build/app/outputs/flutter-apk/app-debug.apk`. Para un archivo externo se puede indicar `-Archivo "ruta\env.json"`. El script está pensado para las URL estándar de Supabase. También podés compilar directamente con `flutter build apk --debug --dart-define-from-file=env.json` o ejecutar con `flutter run --dart-define-from-file=env.json`.
4. Conservá la instalación y sus datos locales al actualizar. Al abrir la app, esperá la primera consulta. En Perfil, «Datos compartidos» indica que se completó la sincronización. «Solo en este teléfono» indica que el APK se compiló sin la configuración. Si falla la descarga, la app vuelve a intentarlo cada cinco segundos.

Flutter lee estas variables al compilar. Agregar el archivo después de instalar el APK requiere compilar otra vez. El ZIP del código incluye únicamente la plantilla.

Sin claves de nube la app funciona como siempre (todo en cada teléfono).
Con claves, los reportes y las fotos se comparten entre todos los celulares.

## 1. Crear el proyecto (5 min)
1. Entra a https://supabase.com, crea una cuenta y un proyecto nuevo.
2. Abre **SQL Editor**, pega el contenido de `supabase/setup.sql` y pulsa **Run**.
3. Ve a **Project Settings → API** y copia:
   - **Project URL** (`https://xxxx.supabase.co`)
   - la clave pública (**anon** o **publishable**). NO uses la `service_role`.

## 2. Guardar las claves sin subirlas a GitHub
Copia `env.example.json` como `env.json`, completa los valores y agrega
`env.json` al `.gitignore`.

## 3. Correr en cada celular
```
flutter run --dart-define-from-file=env.json
```
Conecta un celular, corre el comando; luego conecta el otro y corre el mismo
comando (`flutter devices` muestra los ids; usa `-d ID`).

## 4. La prueba
1. Celular A: publica **"Lo perdí"** (ej. termo azul).
2. Celular B: publica **"Lo encontré"** (ej. termo azul con sticker).
3. La IA de B cruza ambos reportes y muestra la coincidencia.
4. A los pocos segundos, el celular A recibe el **aviso** (campanita) y ve la
   coincidencia en la pestaña Coincidencias.
5. A abre el objeto, pulsa **Es mío**, responde la pregunta y queda reclamado;
   B lo ve actualizado.

En **Perfil** debe decir "Datos compartidos" una vez terminada la sincronización.

## Límites (decirlos en la defensa)
- Configuración de demo: sin login, cualquiera con la clave puede leer y
  escribir. Para producción: login con correo @ucb.edu.bo y reglas por usuario.
- La respuesta de verificación viaja en el reporte; en producción debe
  comprobarse en el servidor.
- La sincronización consulta cada 5 segundos (no es tiempo real ni push).
- Los avisos siguen siendo dentro de la app, no notificaciones del sistema.
