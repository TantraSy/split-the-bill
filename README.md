# Split the Bill

Aplikasi Android untuk menghitung patungan tagihan secara adil. Satu orang
menalangi, sisanya cukup membayar sesuai pesanan masing-masing — lengkap dengan
pajak, biaya layanan, diskon, ongkir, dan pembulatan.

Dibangun dengan Flutter, memakai kamera perangkat untuk membaca struk belanja
(OCR di perangkat), serta model bisnis freemium dengan iklan dan paket Premium.

![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white)
![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)
![Tests](https://img.shields.io/badge/tests-40%20passing-brightgreen)
![Ads](https://img.shields.io/badge/ads-AdMob%20(test)-EA4335?logo=googleads&logoColor=white)
[![Unduh APK](https://img.shields.io/badge/unduh-APK%20v1.0.2-3DDC84?logo=android&logoColor=white)](https://github.com/TantraSy/split-the-bill/releases/latest)
[![APKPure](https://img.shields.io/badge/APKPure-Split%20the%20Bill-10B981?logo=android&logoColor=white)](https://apkpure.com/split-the-bill/com.tansur.patungan)

## Unduh

Aplikasi bisa dipasang langsung tanpa Play Store dan tanpa akun.

| Sumber | Tautan |
| --- | --- |
| APKPure | <https://apkpure.com/split-the-bill/com.tansur.patungan> |
| GitHub Release | [Unduh APK v1.0.2](https://github.com/TantraSy/split-the-bill/releases/latest) |

| | |
| --- | --- |
| Versi terbaru | **1.0.2** (versionCode 3) |
| Ukuran | 93,0 MB |
| Android | 7.0 (API 24) atau lebih baru |
| SHA-256 | `3EB32EF8B21B8F558977D473D7D26669F80C52D6B8B3C9645590C1186A67AC89` |
| Tanda tangan | sertifikat release `SHA-1 30:A9:78:F4:...:33:06` |

**Cara memasang**

1. Unduh berkas APK dari salah satu tautan di atas.
2. Buka berkasnya. Android akan meminta izin *instal dari sumber tidak dikenal* —
   izinkan untuk aplikasi browser atau pengelola berkas yang Anda pakai.
3. Setelah terpasang, buka **Split the Bill**.

> Versi ini adalah versi demonstrasi. Iklan memakai unit uji resmi AdMob, dan
> pembelian Premium belum tersambung ke Google Play Billing, sehingga fitur
> Premium belum dapat dibeli.

## Fitur

- **Patungan proporsional** — pajak, service, dan diskon dibagi sesuai subtotal
  tiap orang; ongkir dibagi rata; sisa pembulatan ditanggung penalang sehingga
  jumlah semua orang selalu sama persis dengan total tagihan.
- **Porsi dibagi bersama** — satu menu bisa dinikmati beberapa orang, dengan
  metode *largest remainder* agar jumlah bagian tetap tepat.
- **Scan struk (OCR)** — foto struk lewat kamera atau galeri, teks dibaca
  Google ML Kit **di perangkat** (tanpa upload foto, tetap jalan offline), lalu
  diurai menjadi daftar menu.
- **Riwayat & draft** — tagihan tersimpan lokal; draft yang belum selesai bisa
  dilanjutkan.
- **Login Google & sinkronisasi** — riwayat dicadangkan ke Cloud Firestore,
  termasuk penghapusan yang konsisten lewat *tombstone*.
- **Freemium** — paket Gratis dibatasi 8 baris menu, satu iklan interstitial per
  tagihan, dan tombol bagikan/salin terkunci. Paket Premium membuka semuanya.

## Alur aplikasi

```mermaid
flowchart LR
    A[Beranda] --> B[Peserta]
    B --> C[Pajak & biaya]
    C --> D[Hasil]
    A -. scan struk .-> E[ML Kit OCR]
    E --> B
    C -. pengguna Gratis .-> F[AdMob interstitial]
    D --> G[Bagikan / salin<br/>khusus Premium]
```

## Teknologi

| Kebutuhan | Teknologi |
| --- | --- |
| Framework | Flutter 3.47 / Dart 3.13 |
| Kamera & galeri | `image_picker` |
| OCR | `google_mlkit_text_recognition` (script Latin) |
| Iklan | `google_mobile_ads` (interstitial) |
| Login | Firebase Auth + Google Sign-In native |
| Database | Cloud Firestore + `shared_preferences` |
| Berbagi hasil | `share_plus` |
| Platform | Android, `minSdk` 24 |

## Tantangan teknis dan penyelesaiannya

**1. Hasil OCR terpecah antar blok.**
ML Kit tidak selalu mengembalikan nama menu dan harga dalam satu baris. Baris
disusun ulang berdasarkan koordinat: dikelompokkan per posisi vertikal (toleransi
60% tinggi huruf), lalu diurutkan horizontal. Tanpa ini, harga sering tertukar
dengan menu di atasnya.

**2. Format struk tidak seragam.**
Parser menangani `INDOMIE 5x @ 3.100 15.500`, harga satuan `@`, nomor urut di
depan nama, serta membedakan header seperti `TOTAL ITEM` / `SUBTOTAL` agar tidak
dianggap menu. Diskon, voucher, pajak, dan service dikenali baik dalam persen
maupun nominal.

**3. Pembulatan rupiah.**
Pembagian proporsional menghasilkan pecahan. Alokasi memakai *largest remainder*
dan sisa pembulatan dibebankan ke penalang, sehingga total per orang tidak pernah
meleset satu rupiah pun.

**4. Penghapusan riwayat yang tetap terhapus.**
Menghapus entri lokal saja membuat data kembali muncul saat sinkronisasi.
Solusinya: penghapusan dicatat sebagai *tombstone* di `users/{uid}/deleted/{id}`,
lalu penyaringan dilakukan saat menggabungkan data lokal dan cloud.

**5. Iklan tidak boleh merusak alur.**
Interstitial dimuat di latar belakang dan dibatasi satu kali per tagihan
(`Set<String>` berisi id tagihan). Kalau iklan gagal dimuat — jaringan lambat,
stok kosong, atau DNS memblokir domain Google Ads — aplikasi tetap lanjut ke
halaman hasil.

## Menjalankan

```bash
flutter pub get
flutter run
```

Sebelum menjalankan, salin `google-services.json` milik project Firebase Anda ke
`android/app/`. Berkas itu tidak disertakan di repositori publik ini.

Persyaratan: Flutter 3.x, Android 7.0 (SDK 24) atau lebih baru. OCR hanya
tersedia di Android/iOS; di desktop atau web tombol scan menampilkan pesan gagal.

### Membangun APK

```bash
# Build rilis resmi — inilah yang diunggah ke APKPure dan GitHub Releases
flutter build apk --release
```

Hasilnya `build/app/outputs/flutter-apk/app-release.apk`.

Untuk keperluan demo atau pengujian saja, tersedia flag yang mengaktifkan
aktivasi Premium lokal di build release. **Jangan dipakai untuk build yang
dibagikan ke pengguna**, karena siapa pun bisa membuka Premium tanpa membayar:

```bash
flutter build apk --release --dart-define=ALLOW_LOCAL_PREMIUM=true
```

Build release ditandatangani dengan keystore di `android/app/release-keystore.jks`
dan kredensial di `android/key.properties`. Keduanya tidak ikut di repositori.
Tanpa berkas tersebut, Gradle otomatis memakai debug key.

Ikon peluncur dan banner toko dibuat ulang lewat:

```bash
python tool/generate_icons.py
```

Minifikasi R8 dimatikan pada build type release karena R8 memangkas kelas
Room/WorkManager milik Firebase sehingga aplikasi crash saat dibuka. Sebelum
rilis ke Play Store, nyalakan kembali `isMinifyEnabled`, lengkapi
`android/app/proguard-rules.pro`, lalu uji ulang di perangkat.

## Pengujian

```bash
flutter analyze   # tidak ada temuan
flutter test      # 40 tes lulus
```

Cakupan: perhitungan pembagian dan pembulatan, parser struk (10+ variasi format),
batas paket Gratis, penguncian fitur berbagi, serta *widget test* alur utama
(Beranda → Peserta → Pajak → Hasil, paywall, dan iklan).

## Paket dan monetisasi

| Paket | Harga | Isi |
| --- | --- | --- |
| Gratis | Rp0 | Fitur inti, maksimal 8 baris menu, satu iklan per tagihan, bagikan/salin terkunci |
| Bulanan | Rp5.000 | Menu tanpa batas, bebas iklan, bagikan & salin |
| Tahunan | Rp13.000 | Sama, lebih hemat |
| Lifetime | Rp18.000 | Sama, sekali bayar |

Status saat ini, supaya tidak menyesatkan:

- Iklan memakai **unit uji resmi AdMob**, bukan iklan produksi.
- Pembelian Premium **belum aktif**. Tombol paket hanya menampilkan pesan bahwa
  Google Play Billing dan RevenueCat belum dikonfigurasi; tidak ada cara
  mengaktifkan Premium pada build publik.
- Harga ditulis statis di aplikasi, belum diambil dari Play Store.

## Riwayat versi

| Versi | Catatan |
| --- | --- |
| 1.0.2 | Mode pengembangan dihapus dari build rilis; Premium tidak lagi bisa diaktifkan gratis. versionCode 3. |
| 1.0.1 | Rilis pertama: APK bertanda tangan release, ikon baru, kebijakan privasi, publikasi APKPure. |

Rincian tiap rilis: <https://github.com/TantraSy/split-the-bill/releases>

## Batasan dan rencana

- Menyambungkan Google Play Billing lewat RevenueCat agar entitlement melekat
  pada akun dan berlaku lintas perangkat.
- Mengganti unit iklan uji dengan unit produksi, menyalakan kembali R8 dengan
  keep rules yang benar, lalu merilis ke Play Store.
- Menambah dukungan format struk lain dan pengujian di lebih banyak perangkat.

## Privasi

Kebijakan privasi: <https://tantrasy.github.io/split-the-bill/privacy.html>

Aplikasi tidak menjual data, tidak memiliki server sendiri, dan foto struk
tidak pernah diunggah — pembacaan teks berjalan di perangkat.

## Struktur proyek

| Path | Isi |
| --- | --- |
| `lib/` | Kode aplikasi (24 berkas) |
| `lib/controller.dart` | State dan aturan hitung tagihan |
| `lib/split_engine.dart` | Alokasi proporsional tanpa selisih pembulatan |
| `lib/scan_flow.dart`, `lib/ocr_service.dart`, `lib/receipt_rows.dart` | Alur kamera, OCR, dan parser struk |
| `lib/premium.dart`, `lib/paywall.dart`, `lib/ads.dart`, `lib/result.dart` | Monetisasi dan pembatasan paket |
| `lib/auth.dart`, `lib/cloud_history.dart` | Login Google dan sinkronisasi Firestore |
| `test/` | 40 unit test dan widget test |
| `tool/generate_icons.py` | Pembuat ikon peluncur dan banner toko |
| `store/` | Berkas untuk listing toko (ikon, banner, teks) |
| `docs/privacy.html` | Kebijakan privasi (dipublikasikan lewat GitHub Pages) |
| `android/` | Konfigurasi Android (tanpa `google-services.json`) |
| `firestore.rules`, `firebase.json` | Aturan dan konfigurasi Firestore |

`android/app/google-services.json` tidak disertakan karena repositori ini publik.
Berkas tersebut bukan kredensial rahasia menurut Google, tetapi API key di
dalamnya sebaiknya dibatasi (Android app restriction + SHA-1) di Google Cloud
Console. Jangan pernah mengunggah service account JSON.
