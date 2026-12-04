# CLAUDE.md — Studio Cross Promotion

Proyecto **independiente** (no es un juego): catálogo público de promoción cruzada compartido por
todos los juegos del estudio. Léelo junto con `README.md`.

- Carpeta local: `%USERPROFILE%\OneDrive\Desktop\Studio Cross Promotion (tu Escritorio)`
- Repositorio PÚBLICO: https://github.com/alonsao5/studio-cross-promotion (rama `main`)
- URL del catálogo (la misma en todos los juegos): https://raw.githubusercontent.com/alonsao5/studio-cross-promotion/main/catalog.json
- Juegos iniciales: `disaster_master` (Disaster Master Destroy City, Godot, `com.disastermaster.prototype`)
  y `deep_space_miner` (Deep Space Miner, Godot). No añadir juegos que sean solo ideas.

## Reglas
- Repositorio público: **solo** catálogo, imágenes promocionales públicas y estas herramientas.
  Nunca código de los juegos, credenciales, claves, contraseñas ni datos de jugadores.
- **No inventar** enlaces oficiales, nombre del estudio, perfiles sociales ni ids de Google Play:
  los campos pendientes se dejan vacíos y desactivados hasta que el usuario los dé.
- Conservar siempre los datos existentes del catálogo; no reformatear `catalog.json` (la
  publicación cambia solo `catalog_version` con un reemplazo de texto).
- Ids de juego estables (`^[a-z0-9_]{2,40}$`): los usan los juegos y las analíticas.
- `schema_version` = 1. Un cambio incompatible exige subir el esquema y actualizar TODOS los juegos
  antes (los juegos rechazan esquemas más nuevos y conservan la última versión válida).
- Dominios permitidos (deben coincidir con los juegos): imágenes `raw.githubusercontent.com`,
  `github.io`; redes `instagram.com`, `tiktok.com`, `youtube.com`, `youtu.be`; tiendas
  `play.google.com`, `apps.apple.com`. Imágenes PNG/JPG ≤ 1 MB.
- Sin recompensas por seguir redes, sin ventanas obligatorias; independiente de cualquier red de anuncios.
- Herramientas: `scripts/catalog_tools.ps1` (PowerShell 5.1, sin dependencias) y `scripts/config.ps1`.
  Los `.bat` son CRLF y llaman a esos scripts; los `.ps1` van en UTF-8 **con BOM** (PowerShell 5.1).
- `backups/` es local (ignorado por git).

## Verificación tras cambios
`VALIDAR_CATALOGO.bat` → «CATÁLOGO CORRECTO». Para publicar: `PUBLICAR_CAMBIOS.bat` (confirma la
versión online). En el juego Disaster Master: `godot --headless --path . -- --promo` (incluye la
descarga real del catálogo público).

## Integración en los juegos
Godot (Disaster Master): `scripts/promo/` (PromoCatalog, PromoCatalogCache, RemoteCatalogService,
CrossPromoAnalytics, autoload StudioPromo) + `scripts/ui/` (StudioSection, SocialLinksController,
MoreGamesScreen, GamePromoCard). Guía de reutilización (Godot y Unity):
`CROSS_PROMOTION_GUIDE.md` del repositorio (privado) de Disaster Master.
