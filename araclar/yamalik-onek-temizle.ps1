# Yamalik site kök adresini temizler.
#
# Site artık https://yakupakn.github.io/ altında yayınlandığı için eski
# /yamalik/ öneki tüm sayfalardan, veri dosyalarından ve üretici
# betiklerinden kaldırılır:
#   https://yakupakn.github.io/yamalik/...  ->  https://yakupakn.github.io/...
#   /yamalik/...                            ->  /...
#
# GitHub deposu adresi (https://github.com/YakupAkn/yamalik) korunur.
#
# Kullanım:
#   powershell -ExecutionPolicy Bypass -File araclar/yamalik-onek-temizle.ps1          # sadece rapor
#   powershell -ExecutionPolicy Bypass -File araclar/yamalik-onek-temizle.ps1 -Uygula  # dosyaları düzelt

param([switch]$Uygula)

$ErrorActionPreference = 'Stop'

$kok = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$buBetik = (Resolve-Path $MyInvocation.MyCommand.Path).Path

$uzantilar = @(
    '.html', '.htm', '.xml', '.json', '.js', '.mjs',
    '.webmanifest', '.md', '.ps1', '.py', '.txt', '.css'
)
$haricDizinler = @('.git', '__pycache__', 'node_modules', '.vs', 'bin', 'obj')
# Bu betikler eski adresi örnek olarak anlatır; metinleri değiştirilmez.
$haricBetikler = @('yamalik-onek-temizle.ps1', 'eski-yol-yonlendirme.ps1')

$eskiSite = 'https://yakupakn.github.io/yamalik'
$yeniSite = 'https://yakupakn.github.io'
$onek = '/yamalik/'
$depoAdresi = 'https://github.com/YakupAkn/yamalik'
$gecici = '@@GITHUB_DEPO@@'

function Test-Haric([string]$yol, [string]$goreli) {
    $parcalar = $goreli -split '[\\/]'
    foreach ($p in $parcalar) {
        if ($haricDizinler -contains $p) { return $true }
    }
    # Yerel C# kaynak ağacı ve bu betiğin kendisi taranmaz.
    if ($goreli -match '^Yamalik[\\/]') { return $true }
    if ($yol -eq $buBetik) { return $true }
    return $false
}

$dosyalar = Get-ChildItem -Path $kok -Recurse -File | Where-Object {
    $uzantilar -contains $_.Extension.ToLowerInvariant()
}

$degisenler = New-Object System.Collections.Generic.List[string]
$toplam = 0

foreach ($dosya in $dosyalar) {
    $goreli = $dosya.FullName.Substring($kok.Length + 1)
    if (Test-Haric $dosya.FullName $goreli) { continue }

    $baytlar = [IO.File]::ReadAllBytes($dosya.FullName)
    $bom = $baytlar.Length -ge 3 -and $baytlar[0] -eq 0xEF -and $baytlar[1] -eq 0xBB -and $baytlar[2] -eq 0xBF
    $metin = [IO.File]::ReadAllText($dosya.FullName, [Text.Encoding]::UTF8)

    $yeni = $metin
    $yeni = $yeni.Replace($depoAdresi, $gecici)
    $yeni = $yeni.Replace($eskiSite + '/', $yeniSite + '/')
    $yeni = $yeni.Replace($eskiSite, $yeniSite)
    $yeni = $yeni.Replace($onek, '/')
    $yeni = $yeni.Replace($gecici, $depoAdresi)

    if ($yeni -ne $metin) {
        $adet = ([regex]::Matches($metin, [regex]::Escape($onek))).Count
        $toplam += $adet
        $degisenler.Add("$goreli ($adet)")
        if ($Uygula) {
            $enc = New-Object System.Text.UTF8Encoding($bom)
            [IO.File]::WriteAllText($dosya.FullName, $yeni, $enc)
        }
    }
}

if ($degisenler.Count -eq 0) {
    Write-Host 'Temiz: /yamalik/ öneki kalmadı.'
    exit 0
}

Write-Host ("{0} dosyada, toplam {1} adet /yamalik/ öneki bulundu:" -f $degisenler.Count, $toplam)
$degisenler | ForEach-Object { Write-Host "  $_" }

if (-not $Uygula) {
    Write-Host ''
    Write-Host 'Değişiklik yazılmadı. Uygulamak için -Uygula ekle.'
} else {
    Write-Host ''
    Write-Host 'Dosyalar güncellendi.'
}
