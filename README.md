# Studio Cross Promotion (prueba de conflicto remoto)

Catálogo **centralizado y público** de promoción cruzada del estudio: qué juegos se anuncian
dentro de los demás juegos (pantalla «Más juegos») y qué redes sociales aparecen en
«Ajustes → Nuestro estudio». Todos los juegos (Godot o Unity) leen **el mismo archivo**:

- **URL pública del catálogo:** https://raw.githubusercontent.com/alonsao5/studio-cross-promotion/main/catalog.json
- **Repositorio público:** https://github.com/alonsao5/studio-cross-promotion
- **Carpeta local:** `%USERPROFILE%\OneDrive\Desktop\Studio Cross Promotion (tu Escritorio)`

> Este repositorio es público: aquí solo va información promocional, imágenes públicas y el
> catálogo. Nunca código de los juegos, claves, contraseñas ni datos de jugadores.

Los juegos comprueban el catálogo al arrancar por primera vez y después cada 24 horas, en segundo
plano. Si no hay internet o el catálogo publicado tiene errores, siguen usando la última versión
válida: los cambios llegan **sin actualizar ninguna APK**.

## Botones (doble clic)

| Archivo | Qué hace |
|---|---|
| `EDITAR_CATALOGO.bat` | Abre `catalog.json` en VS Code (o Notepad++ / Bloc de notas). |
| `VALIDAR_CATALOGO.bat` | Comprueba el catálogo y los enlaces **sin publicar nada**. |
| `PUBLICAR_CAMBIOS.bat` | Valida, comprueba cambios en GitHub, sube la versión (`catalog_version` + 1), guarda una copia en `backups\`, hace commit, sube a GitHub y confirma que el catálogo online ya tiene la versión nueva. Si hay un error o un conflicto **no publica nada** y explica por qué. |
| `ABRIR_REPOSITORIO.bat` | Abre el repositorio público en el navegador. |
| `ABRIR_CATALOGO_ONLINE.bat` | Abre el catálogo publicado (lo que descargan los juegos). |

Flujo normal: **EDITAR → guardar → PUBLICAR**. No hace falta tocar `catalog_version`: se sube sola.
GitHub tarda unos minutos en servir la versión nueva; los juegos la recogen en su siguiente
comprobación (como máximo 24 h).

## Cómo editar el catálogo

Reglas de escritura (si te equivocas, VALIDAR/PUBLICAR te dirá qué línea revisar):
- Los textos van entre comillas: `"name": "Mi juego"`.
- `true` / `false` y los números van **sin** comillas.
- Separa los campos con comas, pero **sin coma después del último** de cada bloque.
- Todas las URL empiezan por `https://`.

Significado de cada campo: ver `CROSS_PROMOTION_CATALOG_SCHEMA.md` en el repositorio del juego o
el resumen de abajo.

### Cambiar el nombre y el logotipo del estudio
1. Copia el logotipo (PNG o JPG, máx. 1 MB, ideal 256×256) en `assets\studio\`, p. ej. `assets\studio\logo.png`.
2. En `catalog.json`:
   ```json
   "name": "Nombre del estudio",
   "logo_url": "https://raw.githubusercontent.com/alonsao5/studio-cross-promotion/main/assets/studio/logo.png",
   ```
3. PUBLICAR_CAMBIOS.bat.

### Configurar Instagram, TikTok y YouTube
En `studio.socials`, pon la URL **oficial** del perfil y `"enabled": true`:
```json
"instagram": { "enabled": true, "url": "https://www.instagram.com/tu_estudio" },
"tiktok":    { "enabled": true, "url": "https://www.tiktok.com/@tu_estudio" },
"youtube":   { "enabled": true, "url": "https://www.youtube.com/@tu_estudio" }
```
Solo se aceptan los dominios oficiales (instagram.com, tiktok.com, youtube.com / youtu.be).
Para ocultar una red: `"enabled": false`. Si no hay ninguna red activa ni ningún juego que
mostrar, la sección «Nuestro estudio» no aparece en los juegos.

### Publicar / mostrar un juego
Un juego aparece en «Más juegos» de **los demás** juegos cuando cumple todo esto:
`"enabled": true`, `"published": true` y un `google_play_url` válido (ficha oficial:
`https://play.google.com/store/apps/details?id=PAQUETE`). Nunca aparece en su propio juego.
Pon también el icono oficial (`icon_url`, PNG 512×512 en `assets\games\<id>\`) y, si quieres,
una imagen promocional (`banner_url`, p. ej. el gráfico de 1024×500 de Google Play).

### Añadir un juego nuevo
1. Crea `assets\games\<id>\` y copia su icono oficial (y banner opcional).
2. Añade un bloque nuevo dentro de `"games": [ ... ]` (copia uno existente) con un `id` nuevo en
   minúsculas y `_` (p. ej. `"id": "mi_juego_nuevo"`). **El id no se cambia nunca después**:
   los juegos y las analíticas lo usan.
3. Mientras no esté en Google Play deja `"published": false`.
4. PUBLICAR_CAMBIOS.bat. Los juegos ya publicados lo mostrarán solos, sin actualizar sus APK.

### Destacar un lanzamiento
- `"new_release": true` → etiqueta «¡NUEVO!» y primero de la lista.
- `"featured": true` → etiqueta «DESTACADO» y por delante del resto.
- Orden final: nuevos lanzamientos → destacados → `sort_order` (menor primero).
Quita la marca (`false`) cuando termine la campaña.

### Ocultar un juego
`"enabled": false` (lo oculta en todos los juegos al momento de su próxima comprobación).
`published` indica si existe en la tienda; `enabled` es el interruptor manual.

## Recuperar una copia de seguridad
Cada publicación guarda en `backups\` la versión anterior (`..._antes.json`) y la publicada
(`..._vN.json`). Para volver atrás: copia la que quieras encima de `catalog.json` y ejecuta
PUBLICAR_CAMBIOS.bat (la versión se sube sola: los juegos nunca aceptan un número de versión
menor que el que ya tienen). El historial completo también está en GitHub (pestaña *Commits*).
`backups\` no se sube a GitHub.

## Conectar futuros videojuegos
Todos los juegos usan la **misma URL**, los **mismos ids** y el **mismo esquema**:
1. Añade el juego al catálogo (ver arriba) con su `id` definitivo.
2. En el juego, copia la integración (Godot: `scripts/promo/` + UI del repositorio de Disaster
   Master; Unity: ver `CROSS_PROMOTION_GUIDE.md`) y configura:
   - URL del catálogo (la de arriba),
   - el `id` propio del juego (para no anunciarse a sí mismo),
   - una copia inicial de `catalog.json` dentro del juego (funciona sin conexión desde la primera vez).
3. Android: permiso `INTERNET`. Ningún otro permiso.
No crees otro repositorio de promoción: este es el único.

## Estructura
```
Studio Cross Promotion/
├── catalog.json              ← el catálogo (lo que editas)
├── assets/studio/            ← logotipo del estudio
├── assets/games/<id>/        ← icono y banner oficiales de cada juego
├── scripts/                  ← validación y publicación (PowerShell, sin dependencias)
├── backups/                  ← copias locales automáticas (no se suben)
├── *.bat                     ← botones de doble clic
├── README.md / CLAUDE.md
```

## Requisitos del PC
Git para Windows (ya instalado) con la sesión de GitHub iniciada (Git Credential Manager), y
PowerShell 5.1 (incluido en Windows). GitHub CLI (`gh`) solo se usó para crear el repositorio.
