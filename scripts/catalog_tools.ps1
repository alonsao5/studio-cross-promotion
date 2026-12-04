# Herramientas del catálogo de promoción cruzada del estudio.
# Uso:  catalog_tools.ps1 -Action validate|publish|open-repo|open-online|edit
# Lo llaman los archivos .bat de la raíz (doble clic). Solo usa PowerShell 5.1 y Git (sin dependencias).
param([string]$Action = "validate")

$ErrorActionPreference = "Stop"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Root = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot "config.ps1")
$CatalogPath = Join-Path $Root "catalog.json"
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false

$script:Errors = New-Object System.Collections.ArrayList
$script:Warnings = New-Object System.Collections.ArrayList
function Add-Err([string]$m) { [void]$script:Errors.Add($m) }
function Add-Warn([string]$m) { [void]$script:Warnings.Add($m) }
function Say([string]$m, [string]$c = "Gray") { Write-Host $m -ForegroundColor $c }
function Has($o, [string]$k) { return ($null -ne $o) -and ($o -is [psobject]) -and ($o.PSObject.Properties.Name -contains $k) }
function Is-Int($v) { return ($v -is [int]) -or ($v -is [long]) }

# ---------------------------------------------------------------- URL rules (same as in the games)
function Get-Host([string]$url) {
	try { $u = [Uri]$url } catch { return $null }
	if (-not $u.IsAbsoluteUri -or $u.Scheme -ne "https") { return $null }
	return $u.Host.ToLower()
}
function Test-Domain([string]$url, [string[]]$allowed) {
	$h = Get-Host $url
	if ($null -eq $h) { return $false }
	foreach ($a in $allowed) {
		if ($h -eq $a -or $h.EndsWith("." + $a)) { return $true }
	}
	return $false
}

function Check-Url([string]$where, $value, [string[]]$allowed, [string]$kind) {
	if ($null -eq $value) { Add-Err "$where falta (puede ser texto vacío `"`")."; return }
	if (-not ($value -is [string])) { Add-Err "$where debe ser texto entre comillas."; return }
	if ($value -eq "") { return }
	if (-not $value.StartsWith("https://")) { Add-Err "$where debe empezar por https:// -> $value"; return }
	if (-not (Test-Domain $value $allowed)) { Add-Err "$where no es un dominio permitido para $kind ($($allowed -join ', ')) -> $value"; return }
}

# ---------------------------------------------------------------- structure
function Test-Catalog($c) {
	if (-not (Has $c "schema_version") -or -not (Is-Int $c.schema_version)) { Add-Err "Falta 'schema_version' (número)." }
	elseif ($c.schema_version -gt $SchemaVersion) { Add-Err "schema_version $($c.schema_version) es más nuevo que el soportado ($SchemaVersion)." }
	if (-not (Has $c "catalog_version") -or -not (Is-Int $c.catalog_version) -or $c.catalog_version -lt 1) { Add-Err "Falta 'catalog_version' (número entero >= 1)." }
	if (-not (Has $c "studio")) { Add-Err "Falta el bloque 'studio'." }
	else {
		$s = $c.studio
		if (-not (Has $s "name") -or -not ($s.name -is [string])) { Add-Err "studio.name debe ser texto (puede estar vacío)." }
		Check-Url "studio.logo_url" $s.logo_url $ImageDomains "imágenes"
		if (-not (Has $s "socials")) { Add-Err "Falta studio.socials." }
		else {
			foreach ($net in $SocialDomains.Keys) {
				if (-not (Has $s.socials $net)) { Add-Err "Falta studio.socials.$net ({ `"enabled`": false, `"url`": `"`" })."; continue }
				$n = $s.socials.$net
				if (-not ($n.enabled -is [bool])) { Add-Err "studio.socials.$net.enabled debe ser true o false (sin comillas)." }
				Check-Url "studio.socials.$net.url" $n.url $SocialDomains[$net] $net
				if ($n.enabled -eq $true -and $n.url -eq "") { Add-Err "studio.socials.$net está activado pero no tiene url." }
			}
			foreach ($p in $s.socials.PSObject.Properties.Name) {
				if (-not $SocialDomains.Contains($p)) { Add-Warn "studio.socials.$p no es una red soportada por los juegos (se ignorará)." }
			}
		}
	}
	if (-not (Has $c "games") -or -not ($c.games -is [array])) { Add-Err "Falta la lista 'games' [ ... ]."; return }
	$ids = @{}
	$i = 0
	foreach ($g in $c.games) {
		$i++
		$tag = "games[$i]"
		if (-not (Has $g "id") -or -not ($g.id -is [string]) -or -not ($g.id -match '^[a-z0-9_]{2,40}$')) { Add-Err "$tag.id debe ser texto en minúsculas, números o _ (p. ej. deep_space_miner)."; continue }
		$tag = "games[$i] ($($g.id))"
		if ($ids.ContainsKey($g.id)) { Add-Err "${tag}: el id está repetido." }
		$ids[$g.id] = $true
		if (-not ($g.name -is [string]) -or $g.name.Trim() -eq "") { Add-Err "$tag.name no puede estar vacío." }
		foreach ($b in @("enabled", "published", "featured", "new_release")) {
			if (-not (Has $g $b) -or -not ($g.$b -is [bool])) { Add-Err "$tag.$b debe ser true o false (sin comillas)." }
		}
		if (-not (Has $g "sort_order") -or -not (Is-Int $g.sort_order)) { Add-Err "$tag.sort_order debe ser un número entero." }
		Check-Url "$tag.icon_url" $g.icon_url $ImageDomains "imágenes"
		Check-Url "$tag.banner_url" $g.banner_url $ImageDomains "imágenes"
		foreach ($t in @("description", "genre")) {
			if (-not (Has $g $t)) { Add-Err "$tag.$t falta ({ `"es`": `"...`", `"en`": `"...`" })."; continue }
			if (-not ($g.$t.es -is [string]) -or $g.$t.es.Trim() -eq "") { Add-Err "$tag.$t.es no puede estar vacío." }
			if (-not ($g.$t.en -is [string]) -or $g.$t.en.Trim() -eq "") { Add-Warn "$tag.$t.en está vacío (en inglés se mostrará el texto en español)." }
			if (($g.$t.es -is [string]) -and $g.$t.es.Length -gt 160) { Add-Warn "$tag.$t.es es muy largo (más de 160 caracteres); se recortará en el juego." }
		}
		Check-Url "$tag.google_play_url" $g.google_play_url $StoreDomains.google_play "Google Play"
		if (($g.google_play_url -is [string]) -and $g.google_play_url -ne "" -and -not ($g.google_play_url -match '^https://play\.google\.com/store/apps/details\?id=[A-Za-z0-9_.]+')) {
			Add-Err "$tag.google_play_url debe tener la forma https://play.google.com/store/apps/details?id=com.estudio.juego"
		}
		Check-Url "$tag.app_store_url" $g.app_store_url $StoreDomains.app_store "App Store"
		$visible = ($g.enabled -eq $true) -and ($g.published -eq $true)
		if ($visible -and $g.google_play_url -eq "" -and $g.app_store_url -eq "") { Add-Warn "$tag está publicado pero sin enlace de tienda: no aparecerá en ningún juego." }
		if ($visible -and $g.icon_url -eq "") { Add-Warn "$tag está publicado pero sin icon_url: la ficha se verá sin icono oficial." }
	}
}

# ---------------------------------------------------------------- links
function Test-Link([string]$url) {
	try {
		$r = Invoke-WebRequest -Uri $url -Method Get -UseBasicParsing -TimeoutSec 12 -MaximumRedirection 5 -UserAgent "StudioCatalogValidator/1.0"
		return [int]$r.StatusCode
	} catch {
		if ($_.Exception.Response) { return [int]$_.Exception.Response.StatusCode }
		return 0
	}
}

function Check-Links($c) {
	$list = New-Object System.Collections.ArrayList
	if ($c.studio.logo_url) { [void]$list.Add(@("studio.logo_url", $c.studio.logo_url, $false)) }
	foreach ($net in $SocialDomains.Keys) {
		$n = $c.studio.socials.$net
		if ($n -and $n.enabled -and $n.url) { [void]$list.Add(@("studio.socials.$net", $n.url, $false)) }
	}
	foreach ($g in $c.games) {
		$vis = ($g.enabled -eq $true) -and ($g.published -eq $true)
		if ($g.icon_url) { [void]$list.Add(@("$($g.id).icon_url", $g.icon_url, $vis)) }
		if ($g.banner_url) { [void]$list.Add(@("$($g.id).banner_url", $g.banner_url, $vis)) }
		if ($g.google_play_url) { [void]$list.Add(@("$($g.id).google_play_url", $g.google_play_url, $vis)) }
		if ($g.app_store_url) { [void]$list.Add(@("$($g.id).app_store_url", $g.app_store_url, $vis)) }
	}
	foreach ($item in $list) {
		$name = $item[0]; $url = $item[1]; $strict = $item[2]
		# images of this repository: check the local file (it may not be uploaded yet)
		if ($url.StartsWith($RawBase + "/")) {
			$rel = $url.Substring($RawBase.Length + 1).Split("?")[0]
			$local = Join-Path $Root ($rel -replace "/", "\")
			if (Test-Path $local) {
				$size = (Get-Item $local).Length
				if ($size -gt $MaxImageBytes) { Add-Err "$name pesa $([int]($size/1024)) KB; el máximo es $([int]($MaxImageBytes/1024)) KB." }
				elseif (-not ($rel -match '\.(png|jpg|jpeg)$')) { Add-Err "$name debe ser .png o .jpg." }
				else { Say "  OK  $name (archivo local $rel)" "DarkGreen" }
			} else { Add-Err "$name apunta a '$rel', pero ese archivo no existe en la carpeta." }
			continue
		}
		$code = Test-Link $url
		if ($code -ge 200 -and $code -lt 400) { Say "  OK  $name ($code)" "DarkGreen" }
		elseif ($strict) { Add-Err "$name no responde (código $code): $url" }
		else { Add-Warn "$name no se pudo comprobar (código $code). Algunas redes bloquean comprobaciones automáticas; ábrelo en el navegador para confirmarlo: $url" }
	}
}

function Invoke-Validate([bool]$links = $true) {
	$script:Errors.Clear(); $script:Warnings.Clear()
	if (-not (Test-Path $CatalogPath)) { Add-Err "No se encuentra catalog.json en $Root"; return $null }
	$raw = [IO.File]::ReadAllText($CatalogPath, [Text.Encoding]::UTF8)
	try { $c = $raw | ConvertFrom-Json } catch {
		Add-Err ("catalog.json no es un JSON válido. Revisa comas, comillas y llaves cerca del último cambio.`n  Detalle: " + $_.Exception.Message)
		return $null
	}
	Test-Catalog $c
	if ($script:Errors.Count -eq 0 -and $links) {
		Say "Comprobando enlaces..." "Cyan"
		Check-Links $c
	}
	return $c
}

function Show-Report {
	foreach ($w in $script:Warnings) { Say "  AVISO: $w" "Yellow" }
	foreach ($e in $script:Errors) { Say "  ERROR: $e" "Red" }
	if ($script:Errors.Count -eq 0) { Say "`nCATÁLOGO CORRECTO ($($script:Warnings.Count) avisos)." "Green" }
	else { Say "`nEL CATÁLOGO TIENE $($script:Errors.Count) ERRORES. Corrígelos y vuelve a intentarlo." "Red" }
}

function Invoke-GitCmd([string[]]$a) {
	# git writes progress to stderr: never treat that as a PowerShell error
	$prev = $ErrorActionPreference
	$ErrorActionPreference = "Continue"
	$out = & git.exe -C $Root @a 2>&1 | ForEach-Object { "$_" }
	$script:GitCode = $LASTEXITCODE
	$ErrorActionPreference = $prev
	return ($out | Out-String).Trim()
}

function Invoke-Publish {
	Say "== PUBLICAR CAMBIOS DEL CATÁLOGO ==" "Cyan"
	$c = Invoke-Validate $true
	Show-Report
	if ($script:Errors.Count -gt 0) { Say "No se ha publicado nada." "Red"; return 1 }
	# remote changes first: never overwrite someone else's work
	Say "`nComprobando cambios en GitHub..." "Cyan"
	Invoke-GitCmd @("fetch", "origin", $Branch) | Out-Null
	if ($script:GitCode -ne 0) { Say "No se pudo conectar con GitHub (¿sin internet o sin sesión iniciada?). No se ha publicado nada." "Red"; return 1 }
	$behind = [int](Invoke-GitCmd @("rev-list", "--count", "HEAD..origin/$Branch"))
	if ($behind -gt 0) {
		Say "GitHub tiene $behind cambios que no están en este PC. Intentando traerlos sin tocar tus cambios..." "Yellow"
		$r = Invoke-GitCmd @("pull", "--ff-only", "origin", $Branch)
		if ($script:GitCode -ne 0) {
			Say "CONFLICTO: hay cambios en GitHub que chocan con los tuyos. No se ha sobrescrito nada ni se ha publicado." "Red"
			Say "Guarda una copia de tu catalog.json, y revisa el repositorio (ABRIR_REPOSITORIO.bat) antes de continuar." "Red"
			Say $r "DarkGray"
			return 1
		}
		$c = Invoke-Validate $false
		if ($script:Errors.Count -gt 0) { Show-Report; Say "Tras traer los cambios de GitHub el catálogo no es válido. No se ha publicado nada." "Red"; return 1 }
	}
	$status = Invoke-GitCmd @("status", "--porcelain")
	if ($status -eq "") { Say "`nNo hay cambios que publicar. El catálogo publicado ya es la versión $($c.catalog_version)." "Green"; return 0 }
	# backup of the previous published version, then bump catalog_version (text replace keeps your formatting)
	$stamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
	$prev = Invoke-GitCmd @("show", "HEAD:catalog.json")
	if ($script:GitCode -eq 0 -and $prev -ne "") {
		[IO.File]::WriteAllText((Join-Path $Root "backups\catalog_${stamp}_antes.json"), $prev, $Utf8NoBom)
	}
	$raw = [IO.File]::ReadAllText($CatalogPath, [Text.Encoding]::UTF8)
	$newVersion = [int]$c.catalog_version + 1
	$prevVersion = 0
	try { $prevVersion = [int](($prev | ConvertFrom-Json).catalog_version) } catch {}
	if ($newVersion -le $prevVersion) { $newVersion = $prevVersion + 1 }
	$raw = [regex]::Replace($raw, '("catalog_version"\s*:\s*)\d+', "`${1}$newVersion", 1)
	[IO.File]::WriteAllText($CatalogPath, $raw, $Utf8NoBom)
	Copy-Item $CatalogPath (Join-Path $Root "backups\catalog_${stamp}_v$newVersion.json")
	Say "Versión del catálogo: $newVersion (copia guardada en backups\)" "Cyan"
	Invoke-GitCmd @("add", "-A") | Out-Null
	Invoke-GitCmd @("commit", "-m", "Catálogo v$newVersion") | Out-Null
	if ($script:GitCode -ne 0) { Say "No se pudo crear el commit." "Red"; return 1 }
	$p = Invoke-GitCmd @("push", "origin", $Branch)
	if ($script:GitCode -ne 0) {
		Say "GitHub ha rechazado la subida (posible cambio remoto simultáneo). Tu cambio está guardado en este PC; vuelve a ejecutar PUBLICAR_CAMBIOS.bat." "Red"
		Say $p "DarkGray"
		return 1
	}
	Say "Subido a GitHub. Comprobando la versión publicada (puede tardar hasta 5 minutos en verse)..." "Cyan"
	for ($t = 0; $t -lt 20; $t++) {
		try {
			$r = Invoke-WebRequest -Uri ("$CatalogUrl" + "?nocache=" + [guid]::NewGuid().ToString("N")) -UseBasicParsing -TimeoutSec 15 -Headers @{ "Cache-Control" = "no-cache" }
			$online = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray()) | ConvertFrom-Json
			if ([int]$online.catalog_version -ge $newVersion) {
				Say "`nPUBLICADO. El catálogo online ya es la versión $($online.catalog_version):`n$CatalogUrl" "Green"
				Say "Los juegos lo descargarán en su próxima comprobación (como máximo cada 24 h)." "Green"
				return 0
			}
		} catch {}
		Start-Sleep -Seconds 15
	}
	Say "`nSubido correctamente, pero el servidor de GitHub aún muestra la versión anterior (su caché dura unos minutos). Ábrelo más tarde con ABRIR_CATALOGO_ONLINE.bat." "Yellow"
	return 0
}

switch ($Action) {
	"validate" {
		Say "== VALIDAR CATÁLOGO (no se publica nada) ==" "Cyan"
		Invoke-Validate $true | Out-Null
		Show-Report
		if ($script:Errors.Count -gt 0) { exit 1 } else { exit 0 }
	}
	"publish" { exit (Invoke-Publish) }
	"open-repo" { Start-Process $RepoUrl }
	"open-online" { Start-Process $CatalogUrl }
	"edit" {
		$code = Get-Command code -ErrorAction SilentlyContinue
		$vsc = Join-Path $env:LOCALAPPDATA "Programs\Microsoft VS Code\Code.exe"
		$npp = "C:\Program Files\Notepad++\notepad++.exe"
		if (Test-Path $vsc) { Start-Process $vsc -ArgumentList "`"$CatalogPath`"" }
		elseif (Test-Path $npp) { Start-Process $npp -ArgumentList "`"$CatalogPath`"" }
		else { Start-Process notepad.exe -ArgumentList "`"$CatalogPath`"" }
	}
	default { Say "Acción desconocida: $Action" "Red"; exit 2 }
}
