# ============================================================
#  SISTEM KAYNAK MONITORU & TEMIZLEYICI
#  RAM / CPU kullanan gereksiz islemleri bulur, gosterir, kapatir
#  Supheceli / viruslu processleri isaretler
# ============================================================

#Requires -Version 5.1

# Renk sabitleri
$KIRMIZI  = "Red"
$SARI     = "Yellow"
$YESIL    = "Green"
$CAMGOBEGI= "Cyan"
$BEYAZ    = "White"
$MAGENTA  = "Magenta"

# ---- Bilinen supheceli proses isimleri (kucuk harf) ----
$SUPHECELI_ISIMLER = @(
    "cryptominer","xmrig","minerd","cpuminer","nicehash",
    "remcos","njrat","darkcomet","nanocore","asyncrat",
    "redline","vidar","raccoon","azorult","formbook",
    "netcat","nc","ncat","mimikatz","pwdump",
    "miner","coin","monero","ethminer","t-rex","lolminer",
    "svchost32","csrss32","explorer32","rundll","taskhost32",
    "update32","winupdate","winsvc","mshelper","msconfig32"
)

# ---- Bilinen guvenli sistem processleri (kapatilmasin) ----
$SISTEM_PROCESSLERI = @(
    "system","smss","csrss","wininit","winlogon","lsass",
    "services","svchost","registry","memory compression",
    "secure system","fontdrvhost","dwm","sihost","taskhostw",
    "explorer","searchindexer","antimalware service executable",
    "windows defender","msmpeng","mssense","sensecncproxy",
    "nissrv","mpcmdrun"
)

function Baslik-Yaz {
    Clear-Host
    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════════════════════╗" -ForegroundColor $CAMGOBEGI
    Write-Host "  ║       SISTEM KAYNAK MONITORU & TEMIZLEYICI v1.0          ║" -ForegroundColor $CAMGOBEGI
    Write-Host "  ║    RAM / CPU / GPU  |  Supheceli Proses Tespiti           ║" -ForegroundColor $CAMGOBEGI
    Write-Host "  ╚══════════════════════════════════════════════════════════╝" -ForegroundColor $CAMGOBEGI
    Write-Host ""
}

function Sistem-Ozeti {
    $os     = Get-CimInstance Win32_OperatingSystem
    $cpu    = Get-CimInstance Win32_Processor | Select-Object -First 1
    $topRam = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
    $freeRam= [math]::Round($os.FreePhysicalMemory / 1MB, 2)
    $usedRam= [math]::Round($topRam - $freeRam, 2)
    $ramPct = [math]::Round(($usedRam / $topRam) * 100, 1)

    Write-Host "  SISTEM DURUMU" -ForegroundColor $SARI
    Write-Host "  ─────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    Write-Host ("  CPU   : {0}" -f $cpu.Name.Trim()) -ForegroundColor $BEYAZ
    $ramRenk = if($ramPct -gt 80){$KIRMIZI} elseif($ramPct -gt 60){$SARI} else {$YESIL}
    Write-Host ("  RAM   : {0} GB kullaniliyor / {1} GB toplam  (%{2})" -f $usedRam, $topRam, $ramPct) -ForegroundColor $ramRenk

    # GPU bilgisi (varsa)
    $gpuler = Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch "Remote|Virtual|Basic" }
    foreach ($gpu in $gpuler) {
        $vramMB = if($gpu.AdapterRAM){ [math]::Round($gpu.AdapterRAM/1MB,0) } else { "?" }
        Write-Host ("  GPU   : {0}  (VRAM: {1} MB)" -f $gpu.Name.Trim(), $vramMB) -ForegroundColor $BEYAZ
    }
    Write-Host "  ─────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    Write-Host ""
}

function Processleri-Al {
    # Tum processleri cek, CPU suresi, RAM ve konum bilgisiyle
    $tumProcessler = Get-Process -IncludeUserName -ErrorAction SilentlyContinue |
        Select-Object Id, Name, CPU, WorkingSet, Path,
            @{N='RAMMb';   E={[math]::Round($_.WorkingSet/1MB,1)}},
            @{N='CPUSec';  E={if($_.CPU){[math]::Round($_.CPU,1)} else {0}}},
            UserName |
        Sort-Object RAMMb -Descending

    return $tumProcessler
}

function Supheceli-Mi {
    param($proses)
    $isim    = $proses.Name.ToLowerInvariant()
    $yol     = if($proses.Path){ $proses.Path.ToLowerInvariant() } else { "" }
    $sebepler= @()

    # Guvenli sistem proceslerini atla (Windows klasoru veya Program Files'dan calisiyorsa)
    if ($SISTEM_PROCESSLERI -contains $isim) {
        $guvenliKonum = ($yol -eq "") -or
                        ($yol.Contains("\windows\")) -or
                        ($yol.Contains("\program files\")) -or
                        ($yol.Contains("\program files (x86)\"))
        if ($guvenliKonum) { return @() }
        # Sistem adi tasiyip baska konumdan calisiyorsa bayrakla
        return @("Sistem prosesi gibi gorunen sahte konum: $yol")
    }

    # Bilinen kotü isim kontrolu
    foreach ($kotu in $SUPHECELI_ISIMLER) {
        $eslesme = if ($kotu.Length -le 4) { $isim -eq $kotu } else { $isim -like "*$kotu*" }
        if ($eslesme) {
            $sebepler += "Bilinen zararli isim ($kotu)"
            break
        }
    }

    # Gecici klasorden calisma
    if ($yol -match "\\temp\\|\\tmp\\|appdata\\local\\temp") {
        $sebepler += "Temp klasoründen calisiyor"
    }

    # Kullanici Downloads klasoru
    if ($yol -match "\\downloads\\") {
        $sebepler += "Downloads klasoründen calisiyor"
    }

    # Yuksek CPU + isim yok (gizli proses)
    if ($proses.CPUSec -gt 60 -and $proses.Path -eq $null) {
        $sebepler += "Yuksek CPU + gizli konum"
    }

    return $sebepler
}

function Processleri-Goster {
    param([array]$processler, [string]$baslik, [string]$renk)

    if (-not $processler -or $processler.Count -eq 0) { return }

    Write-Host ("  {0}  ({1} proses)" -f $baslik, $processler.Count) -ForegroundColor $renk
    Write-Host "  ─────────────────────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    Write-Host ("  {0,-4} {1,-28} {2,8} {3,10} {4}" -f "#", "PROSES ADI", "RAM(MB)", "CPU(sn)", "KONUM") -ForegroundColor DarkGray

    $i = 1
    foreach ($p in $processler) {
        $konum = if($p.Path){ $p.Path } else { "(gizli/sistem)" }
        $satir = "  {0,-4} {1,-28} {2,8} {3,10} {4}" -f $i, $p.Name, $p.RAMMb, $p.CPUSec, ($konum | Select-Object -First 1)

        $renkSec = if($p._Supheceli){ $KIRMIZI } elseif($p.RAMMb -gt 500){ $SARI } else { $BEYAZ }
        Write-Host $satir -ForegroundColor $renkSec

        if ($p._SupheliSebepler -and $p._SupheliSebepler.Count -gt 0) {
            foreach ($seb in $p._SupheliSebepler) {
                Write-Host ("       ⚠ SUPHE: {0}" -f $seb) -ForegroundColor $KIRMIZI
            }
        }
        $i++
    }
    Write-Host ""
}

function Secim-Yap {
    param([array]$liste, [string]$kategoriAdi)

    if (-not $liste -or $liste.Count -eq 0) { return @() }

    Write-Host ("  Hangi {0} proseslerini kapatmak istiyorsunuz?" -f $kategoriAdi) -ForegroundColor $SARI
    Write-Host "  (Virgülle ayrilmis numara girin: 1,3,5  |  Hepsi: ALL  |  Atla: Enter)" -ForegroundColor DarkGray
    $girdi = Read-Host "  Seciminiz"

    if ([string]::IsNullOrWhiteSpace($girdi)) { return @() }

    $secilen = @()

    if ($girdi.Trim().ToUpper() -eq "ALL") {
        $secilen = $liste
    } else {
        $numaralar = $girdi.Split(",") | ForEach-Object { $_.Trim() } | Where-Object { $_ -match "^\d+$" }
        foreach ($n in $numaralar) {
            $idx = [int]$n - 1
            if ($idx -ge 0 -and $idx -lt $liste.Count) {
                $secilen += $liste[$idx]
            }
        }
    }

    return $secilen
}

function Processleri-Kapat {
    param([array]$kapatilacaklar)

    if (-not $kapatilacaklar -or $kapatilacaklar.Count -eq 0) { return }

    Write-Host ""
    Write-Host "  KAPATILIYOR..." -ForegroundColor $SARI
    Write-Host "  ─────────────────────────────────────────────────────────" -ForegroundColor DarkGray

    foreach ($p in $kapatilacaklar) {
        # Sistem proceslerini koru
        if ($SISTEM_PROCESSLERI -contains $p.Name.ToLowerInvariant()) {
            Write-Host ("  [ATLANDI] {0} (PID:{1}) — korunan sistem prosesi" -f $p.Name, $p.Id) -ForegroundColor DarkGray
            continue
        }
        # Proses hala calisiyor mu kontrol et
        $mevcutProcess = Get-Process -Id $p.Id -ErrorAction SilentlyContinue
        if (-not $mevcutProcess) {
            continue  # Zaten kapatilmis, sessizce atla
        }
        try {
            Stop-Process -Id $p.Id -Force -ErrorAction Stop
            Write-Host ("  [OK] {0} (PID:{1}) kapatildi  — {2} MB RAM geri alindi" -f $p.Name, $p.Id, $p.RAMMb) -ForegroundColor $YESIL
        } catch {
            Write-Host ("  [HATA] {0} (PID:{1}) kapatilamadi: {2}" -f $p.Name, $p.Id, $_.Exception.Message) -ForegroundColor $KIRMIZI
        }
    }
    Write-Host ""
}

# ================================================================
#  ANA PROGRAM
# ================================================================

# Yonetici kontrolu (secimli - uyari ver)
$currentPrincipal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
$isAdmin = $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

Baslik-Yaz
Sistem-Ozeti

if (-not $isAdmin) {
    Write-Host "  [UYARI] Yonetici olarak calistirilmiyor." -ForegroundColor $SARI
    Write-Host "  Bazi sistem proseslerini goremeyebilir veya kapatamayabilirsiniz." -ForegroundColor DarkGray
    Write-Host "  Tam yetki icin: Sag tik > 'PowerShell'i Yonetici Olarak Calistir'" -ForegroundColor DarkGray
    Write-Host ""
}

Write-Host "  Proses listesi taranıyor, lutfen bekleyin..." -ForegroundColor DarkGray
Write-Host ""

$tumProcessler = Processleri-Al

# Her prosel icin suphe analizi yap
foreach ($p in $tumProcessler) {
    $sebepler = Supheceli-Mi $p
    $p | Add-Member -NotePropertyName "_Supheceli"     -NotePropertyValue ($sebepler.Count -gt 0) -Force
    $p | Add-Member -NotePropertyName "_SupheliSebepler" -NotePropertyValue $sebepler -Force
}

# Kategorilere ayir
$supheliProcessler = $tumProcessler | Where-Object { $_._Supheceli -eq $true } | Sort-Object RAMMb -Descending
$yuksekRamProcessler = $tumProcessler |
    Where-Object { $_._Supheceli -ne $true -and $_.RAMMb -gt 150 -and ($SISTEM_PROCESSLERI -notcontains $_.Name.ToLowerInvariant()) } |
    Sort-Object RAMMb -Descending |
    Select-Object -First 20
$yuksekCpuProcessler = $tumProcessler |
    Where-Object { $_._Supheceli -ne $true -and $_.CPUSec -gt 10 -and ($SISTEM_PROCESSLERI -notcontains $_.Name.ToLowerInvariant()) } |
    Sort-Object CPUSec -Descending |
    Select-Object -First 10

# ---- SUPHECELI PROSES BOLUMU ----
if ($supheliProcessler -and $supheliProcessler.Count -gt 0) {
    Write-Host "  !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!" -ForegroundColor $KIRMIZI
    Write-Host "  !!   DIKKAT: SUPHECELI / POTANSIYEL ZARARLI PROSESLER  !!" -ForegroundColor $KIRMIZI
    Write-Host "  !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!" -ForegroundColor $KIRMIZI
    Write-Host ""
    Processleri-Goster -processler $supheliProcessler -baslik "SUPHECELI PROSESLER" -renk $KIRMIZI

    $kapatilacak = Secim-Yap -liste $supheliProcessler -kategoriAdi "supheceli"
    Processleri-Kapat -kapatilacaklar $kapatilacak
} else {
    Write-Host "  [TEMIZ] Bilinen supheceli proses bulunamadi." -ForegroundColor $YESIL
    Write-Host ""
}

# ---- YUKSEK RAM BOLUMU ----
Processleri-Goster -processler $yuksekRamProcessler -baslik "YUKSEK RAM KULLANAN PROSESLER (>150 MB)" -renk $SARI

if ($yuksekRamProcessler -and $yuksekRamProcessler.Count -gt 0) {
    $kapatilacak = Secim-Yap -liste $yuksekRamProcessler -kategoriAdi "yüksek RAM kullanan"
    Processleri-Kapat -kapatilacaklar $kapatilacak
}

# ---- YUKSEK CPU BOLUMU ----
Processleri-Goster -processler $yuksekCpuProcessler -baslik "YUKSEK CPU KULLANAN PROSESLER" -renk $MAGENTA

if ($yuksekCpuProcessler -and $yuksekCpuProcessler.Count -gt 0) {
    $kapatilacak = Secim-Yap -liste $yuksekCpuProcessler -kategoriAdi "yüksek CPU kullanan"
    Processleri-Kapat -kapatilacaklar $kapatilacak
}

# ---- ARKA PLAN SERVISLER ----
Write-Host "  KAYNAK KULLANAN ARKA PLAN SERVISLER" -ForegroundColor $CAMGOBEGI
Write-Host "  ─────────────────────────────────────────────────────────" -ForegroundColor DarkGray

try {
    $servisler = Get-Service -ErrorAction SilentlyContinue |
        Where-Object { $_.Status -eq "Running" -and $_.StartType -eq "Automatic" -and $_.DisplayName -notmatch "Windows|Microsoft|Network|Security|Update|Print|Audio|Plug|Power|Event|RPC|DCOM|Shell|Base|COM+|CryptSvc|Dhcp|Dns|Dot3|EFS|Fax|Firewall|Health|IKEEXT|Lanman|LmHosts|MMCSS|Msi|Netlogon|NlaSvc|NTDS|PcaSvc|PerfHost|PolicyAgent|ProtectedStorage|RemoteRegistry|RpcEptMapper|SamSs|Schedule|SENS|SessionEnv|SharedAccess|Spooler|SSDP|Themes|TrkWks|UmRdpService|UserManager|UxSms|Vds|VSS|W32Time|WbioSrvc|WcsPlugInService|WdiServiceHost|WdiSystemHost|WebClient|Wecsvc|WerSvc|WiaWizardSvc|WinDefend|WinHttpAutoProxySvc|Winmgmt|WinRM|Wlansvc|WlanSvc|wmiApSrv|WMPNetworkSvc|WPCSvc|WPDBusEnum|wscsvc|WSService|WudfSvc|Wuauserv|XblAuthManager|XblGameSave|XboxGipSvc|XboxNetApiSvc" } |
        Select-Object -First 15 DisplayName, Name, Status, StartType

    if ($servisler -and $servisler.Count -gt 0) {
        $i = 1
        foreach ($s in $servisler) {
            Write-Host ("  {0,-4} {1,-40} [{2}]" -f $i, $s.DisplayName, $s.Name) -ForegroundColor $BEYAZ
            $i++
        }
    } else {
        Write-Host "  Ekstra arka plan servisi bulunamadi." -ForegroundColor $YESIL
    }
} catch {
    Write-Host "  Servis listesi alinamadi." -ForegroundColor DarkGray
}

# ---- OZET ----
Write-Host ""
Write-Host "  ═══════════════════════════════════════════════════════════" -ForegroundColor $CAMGOBEGI
Write-Host "  ISLEM TAMAMLANDI" -ForegroundColor $YESIL
Write-Host ""
Write-Host "  NOT: Viruslerden tam emin olmak icin asagidaki araclar tavsiye edilir:" -ForegroundColor DarkGray
Write-Host "       • Windows Defender (msmpeng.exe)" -ForegroundColor DarkGray
Write-Host "       • Malwarebytes (ucretsiz surum)" -ForegroundColor DarkGray
Write-Host "       • HiJackThis veya Process Explorer (Sysinternals)" -ForegroundColor DarkGray
Write-Host ""

Read-Host "  Cikmak icin Enter'a basin"
