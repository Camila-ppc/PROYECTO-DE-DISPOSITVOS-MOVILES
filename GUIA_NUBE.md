# Probar con dos celulares (base compartida en Supabase)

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

En **Perfil** debe decir "Datos compartidos". Si dice "Solo en este teléfono",
las claves no llegaron.

## Límites (decirlos en la defensa)
- Configuración de demo: sin login, cualquiera con la clave puede leer y
  escribir. Para producción: login con correo @ucb.edu.bo y reglas por usuario.
- La respuesta de verificación viaja en el reporte; en producción debe
  comprobarse en el servidor.
- La sincronización consulta cada 5 segundos (no es tiempo real ni push).
- Los avisos siguen siendo dentro de la app, no notificaciones del sistema.
