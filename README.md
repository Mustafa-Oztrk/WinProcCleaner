# 🖥️ Sistem Kaynak Monitörü & Temizleyici v1.0

Windows'ta RAM ve CPU yiyen prosesleri tespit edip kapatan, şüpheli yazılımları işaretleyen PowerShell aracı.

---

## 📋 Özellikler

- **Sistem durumu** — CPU modeli, toplam/kullanılan RAM (%), GPU ve VRAM bilgisi
- **Şüpheli proses tespiti** — Bilinen zararlı yazılım isimleri, Temp/Downloads klasöründen çalışanlar, gizli yüksek CPU prosesleri
- **Yüksek RAM listesi** — 150 MB üzeri prosesler, sıralı
- **Yüksek CPU listesi** — En çok işlemci süresi kullanan prosesler
- **Seçici kapatma** — Tek tek numara, virgülle liste veya ALL (hepsi)
- **Arka plan servisler** — Otomatik başlayan üçüncü parti servisler
- **Sistem koruma** — `lsass`, `csrss`, `winlogon` gibi kritik prosesler hiçbir zaman kapatılmaz

---

## 🚀 Kurulum & Çalıştırma

### Gereksinimler
- Windows 10 / 11
- PowerShell 5.1+ *(Windows ile birlikte gelir)*

### Adımlar

1. `CALISTIR.bat` ve `sistem_temizleyici.ps1` dosyalarını **aynı klasöre** koy
2. `CALISTIR.bat` dosyasına **çift tıkla**
3. Açılan UAC (Kullanıcı Hesabı Denetimi) penceresinde **Evet** de
4. Program otomatik taramayı başlatır

> **Not:** Yönetici yetkisi olmadan çalıştırılırsa bazı sistem prosesleri görüntülenemez veya kapatılamaz.

---

## 📁 Dosya Yapısı

```
📂 Klasör/
├── CALISTIR.bat              ← Başlatıcı (çift tıkla)
├── sistem_temizleyici.ps1    ← Ana program
└── README.md                 ← Bu dosya
```

---

## 🎮 Kullanım

Program çalıştığında üç aşamalı menü sunar:

```
Hangi prosesleri kapatmak istiyorsunuz?
(Virgülle ayrılmış numara: 1,3,5 | Hepsi: ALL | Atla: Enter)
```

| Giriş | Sonuç |
|-------|-------|
| `1,3,5` | Yalnızca 1., 3. ve 5. prosesleri kapat |
| `ALL` | Listedeki tüm prosesleri kapat |
| `Enter` | Bu bölümü atla, devam et |

---

## 🛡️ Güvenlik

- Script **yalnızca yerel prosesleri** okur ve kapatır
- İnternet bağlantısı **kurmaz**, veri **göndermez**
- Kaynak kod tamamen açık — `sistem_temizleyici.ps1` dosyasını not defteri ile inceleyebilirsiniz
- Windows Defender veya antivirüs uyarı verebilir; `-ExecutionPolicy Bypass` bayrağı nedeniyledir, zararlı değildir

---

## ⚠️ Uyarı

Yüksek RAM/CPU kullanan bir proses **mutlaka gereksiz değildir**. Kapatmadan önce proses adını ve konumunu kontrol edin. Sistem kritik prosesleri otomatik korunur, ancak yanlış proses kapatılırsa uygulamanızı yeniden başlatmanız gerekebilir.

---

## 💊 Virüs Şüphesi Varsa

Script şüpheli proses bulamazsa da tam tarama için önerilen araçlar:

- **Windows Defender** — `Windows Güvenliği > Virüs ve tehdit koruması`
- **Malwarebytes** — [malwarebytes.com](https://malwarebytes.com) (ücretsiz sürüm)
- **Process Explorer** — [Sysinternals / Microsoft](https://learn.microsoft.com/en-us/sysinternals/downloads/process-explorer)
