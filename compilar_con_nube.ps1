param(
    [string]$Archivo = (Join-Path $PSScriptRoot 'env.json'),
    [switch]$SoloVerificar
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Archivo -PathType Leaf)) {
    throw 'Falta env.json. Usa el archivo del proyecto Supabase original. Consulta GUIA_NUBE.md.'
}

try {
    $ruta = (Resolve-Path -LiteralPath $Archivo).Path
    $config = Get-Content -LiteralPath $ruta -Encoding UTF8 -Raw | ConvertFrom-Json
} catch {
    throw 'No se pudo leer la configuracion JSON.'
}

$url = ([string]$config.SUPABASE_URL).Trim().TrimEnd('/')
$clave = ([string]$config.SUPABASE_KEY).Trim()
if ($url -notmatch '^https://[a-z0-9-]+\.supabase\.co$') {
    throw 'Revisa SUPABASE_URL. Usa la URL HTTPS del proyecto de Supabase del equipo.'
}

# Para la app solo se admite una clave publica. Nunca mostrarla en la consola.
$cabeceras = @{ apikey = $clave; Prefer = 'count=exact' }
if ($clave -match '^eyJ[\w-]+\.([\w-]+)\.[\w-]+$') {
    try {
        $datos = $Matches[1].Replace('-', '+').Replace('_', '/')
        $datos += '=' * ((4 - $datos.Length % 4) % 4)
        $json = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($datos))
        $rol = ($json | ConvertFrom-Json).role
    } catch {
        throw 'No se pudo validar la clave publica anon.'
    }
    if ($rol -ne 'anon') { throw 'Solo se admite una clave publica anon o publishable.' }
    $cabeceras.Authorization = "Bearer $clave"
} elseif ($clave -notmatch '^sb_publishable_[A-Za-z0-9_-]{20,}$') {
    throw 'Falta una SUPABASE_KEY publica valida. La plantilla de ejemplo no conecta a la nube.'
}

# Consulta de solo lectura. Se pide un ID y se muestra unicamente el total.
try {
    $respuesta = Invoke-WebRequest -Method Get -UseBasicParsing -MaximumRedirection 0 -TimeoutSec 15 `
        -Uri "$url/rest/v1/items?select=id&limit=1" -Headers $cabeceras
} catch {
    $codigo = [int]$_.Exception.Response.StatusCode
    throw "No se pudo consultar items (HTTP $codigo). Revisa internet, URL, clave y permisos de lectura."
}
if ([string]$respuesta.Headers['Content-Range'] -match '/(\d+)$') {
    Write-Output "Reportes visibles en Supabase: $($Matches[1])"
    if ($Matches[1] -eq '0') {
        Write-Warning 'Si esperabas reportes, comprueba que sea el proyecto correcto y que permita leerlos.'
    }
} else {
    Write-Output 'Supabase respondio. No devolvio un recuento.'
}
if ($SoloVerificar) { return }

Push-Location -LiteralPath $PSScriptRoot
try {
    flutter build apk --debug "--dart-define-from-file=$ruta"
    if ($LASTEXITCODE -ne 0) { throw 'Fallo la compilacion del APK.' }
} finally {
    Pop-Location
}
