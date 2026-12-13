# Eski /yamalik/ adresleri için sayfa başına yönlendirme üretir.
#
# Site artık https://yakupakn.github.io/ kökünde yayınlanıyor. Eski proje
# deposu (YakupAkn/yamalik) hâlâ https://yakupakn.github.io/yamalik/...
# altında yayında olduğu için o depodaki her HTML sayfası, yeni kök
# adresteki karşılığına yönlendirilir:
#
#   /yamalik/oyun/mind-scanners/  ->  https://yakupakn.github.io/oyun/mind-scanners/
#   /yamalik/yamalar.html         ->  https://yakupakn.github.io/yamalar.html
#
# Yönlendirme sayfaları noindex'tir; arama motorları yeni adresi dizine ekler.
#
# Kullanım:
#   powershell -ExecutionPolicy Bypass -File araclar/eski-yol-yonlendirme.ps1 -Depo "C:\yol\yamalik-eski"           # rapor
#   powershell -ExecutionPolicy Bypass -File araclar/eski-yol-yonlendirme.ps1 -Depo "C:\yol\yamalik-eski" -Uygula # yaz

param(
    [Parameter(Mandatory = $true)][string]$Depo,
    [switch]$Uygula
)

$ErrorActionPreference = 'Stop'

$siteUrl = 'https://yakupakn.github.io'
$cssKatmanlari = @('temel.css', 'duzen.css', 'bilesenler.css', 'sayfalar.css')

# Yönlendirilmeyecek dosyalar: Google doğrulaması ve taslak/araç klasörleri.
$haricDosyalar = @('googledaf95a807b2cc74f.html')
$haricDizinler = @('.git', 'taslaklar', 'sablonlar', 'araclar', '__pycache__')

if (-not (Test-Path (Join-Path $Depo 'index.html'))) {
    throw "Depo bulunamadı veya index.html yok: $Depo"
}
$Depo = (Resolve-Path $Depo).Path

function Write-Utf8NoBom([string]$yol, [string]$metin) {
    $dizin = Split-Path -Parent $yol
    if (-not (Test-Path $dizin)) { New-Item -ItemType Directory -Path $dizin -Force | Out-Null }
    $enc = New-Object System.Text.UTF8Encoding($false)
    [IO.File]::WriteAllText($yol, $metin, $enc)
}

# Depodaki göreli yolu yeni sitedeki adrese çevirir.
function Get-YeniUrl([string]$goreli) {
    $yol = '/' + ($goreli -replace '\\', '/')
    if ($yol.EndsWith('/index.html')) {
        $yol = $yol.Substring(0, $yol.Length - 'index.html'.Length)
    } elseif ($yol -eq '/index.html') {
        $yol = '/'
    }
    return $siteUrl + $yol
}

$sayfalar = Get-ChildItem -Path $Depo -Recurse -File -Filter *.html | Where-Object {
    $goreli = $_.FullName.Substring($Depo.Length + 1)
    $parcalar = $goreli -split '[\\/]'
    $haric = $false
    foreach ($p in $parcalar) { if ($haricDizinler -contains $p) { $haric = $true } }
    (-not $haric) -and ($haricDosyalar -notcontains $_.Name)
}

if (-not $sayfalar) {
    Write-Host 'Yönlendirilecek HTML sayfası bulunamadı.'
    exit 0
}

$css = ($cssKatmanlari | ForEach-Object { '<link rel="stylesheet" href="/varliklar/' + $_ + '">' }) -join "`n"
$yazilan = 0

foreach ($dosya in ($sayfalar | Sort-Object FullName)) {
    $goreli = $dosya.FullName.Substring($Depo.Length + 1)
    $hedefUrl = Get-YeniUrl $goreli

    $html = @"
<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="refresh" content="0; url=$hedefUrl">
<link rel="canonical" href="$hedefUrl">
<meta name="robots" content="noindex, follow">
<meta name="referrer" content="strict-origin-when-cross-origin">
<meta property="og:site_name" content="Yamalık">
<link rel="icon" href="/varliklar/favicon.svg" type="image/svg+xml">
$css
<title>Yönlendiriliyor… — Yamalık</title>
<script>location.replace("$hedefUrl" + location.search + location.hash);</script>
</head>
<body>
<p>Bu sayfa taşındı: <a href="$hedefUrl">$hedefUrl</a></p>
</body>
</html>
"@

    if ($Uygula) {
        Write-Utf8NoBom $dosya.FullName $html
        $yazilan++
    } else {
        Write-Host ("  {0}  ->  {1}" -f ($goreli -replace '\\', '/'), $hedefUrl)
    }
}

if ($Uygula) {
    Write-Host ("{0} yönlendirme sayfası yazıldı." -f $yazilan)
} else {
    Write-Host ''
    Write-Host ("{0} sayfa yönlendirilecek. Yazmak için -Uygula ekle." -f $sayfalar.Count)
}
