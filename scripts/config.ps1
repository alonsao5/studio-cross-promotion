# Configuración común del catálogo. Los juegos usan EXACTAMENTE estas mismas reglas y URL.
$Owner = "alonsao5"
$RepoName = "studio-cross-promotion"
$Branch = "main"
$RepoUrl = "https://github.com/$Owner/$RepoName"
$RawBase = "https://raw.githubusercontent.com/$Owner/$RepoName/$Branch"
$CatalogUrl = "$RawBase/catalog.json"
$SchemaVersion = 1
$MaxImageBytes = 1048576   # 1 MB por imagen

# Dominios permitidos (cualquier otro se rechaza)
$ImageDomains = @("raw.githubusercontent.com", "github.io")
$SocialDomains = [ordered]@{
	instagram = @("instagram.com")
	tiktok    = @("tiktok.com")
	youtube   = @("youtube.com", "youtu.be")
}
$StoreDomains = @{
	google_play = @("play.google.com")
	app_store   = @("apps.apple.com")
}
