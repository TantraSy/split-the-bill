# Patungan — Split The Bill

Aplikasi Flutter untuk menghitung patungan tagihan: satu orang menalangi, sisanya
tinggal transfer. Mendukung input manual maupun scan struk (OCR di perangkat).

## Status implementasi

| Fitur | Status | Catatan |
| --- | --- | --- |
| Hitung patungan, pajak, layanan, diskon, ongkir, pembulatan | Selesai | Total per orang selalu sama persis dengan total tagihan |
| Scan struk (OCR) | Selesai | Google ML Kit, diproses di perangkat |
| Riwayat lokal | Selesai | `shared_preferences`, maksimal 100 entri |
| Login Google | Selesai | Firebase Auth + Google Sign-In native |
| Sinkronisasi riwayat cloud | Selesai | Firestore, termasuk penghapusan (tombstone) |
| Iklan interstitial | Selesai | AdMob **test ID**, sekali per tagihan, dilewati Premium |
| Batas 8 menu + paywall | Selesai | Pengguna Gratis |
| Premium: bebas iklan, share/salin, menu tanpa batas | Selesai | Status Premium masih lokal (mode dev) |
| Pembelian langganan (Play Billing) | Simulasi | Belum tersambung RevenueCat/Play Console |
| Harga paket | Statis | Rp5.000 / Rp13.000 / Rp18.000 di aplikasi |
| Premium lintas perangkat | Belum | Membutuhkan RevenueCat |

Catatan demo:

- Iklan memakai **unit uji resmi AdMob**, jadi muncul di build debug maupun
  build release. Ganti `ca-app-pub-3940256099942544/1033173712` dengan unit
  produksi sebelum rilis.
- Untuk build demo yang bisa memperagakan paket Premium, jalankan:

  ```bash
  flutter build apk --release --dart-define=ALLOW_LOCAL_PREMIUM=true
  ```

  Tanpa flag tersebut, pembelian dan tombol **Premium (dev)** hanya aktif di
  build debug.
- Iklan butuh akses ke domain Google Ads. Private DNS seperti AdGuard DNS
  memblokirnya, sehingga iklan gagal dimuat (aplikasi tetap berjalan normal).
- Login dan sinkronisasi membutuhkan internet.

## Menjalankan

```bash
flutter pub get
flutter run
```

Sebelum menjalankan, salin `google-services.json` milik project Firebase Anda ke
`android/app/`. Berkas itu tidak disertakan di repositori publik ini.

Persyaratan:

- Flutter 3.x (proyek ini dikembangkan dengan Flutter 3.47 / Dart 3.13).
- Android `minSdk` 24 (bawaan Flutter saat ini, sudah memenuhi syarat ML Kit).
- Scan struk memakai Google ML Kit yang hanya tersedia di **Android dan iOS**.
  Di desktop/web tombol scan tetap muncul, tetapi akan menampilkan pesan gagal.

## Membangun APK

```bash
# Build demo: Premium (dev) aktif dan iklan uji tampil
flutter build apk --release --dart-define=ALLOW_LOCAL_PREMIUM=true
```

Hasilnya `build/app/outputs/flutter-apk/app-release.apk`.

Minifikasi R8 dimatikan pada build type release (`android/app/build.gradle.kts`)
karena R8 memangkas kelas Room/WorkManager milik Firebase sehingga aplikasi
crash saat dibuka. Ukuran APK menjadi sekitar 93 MB. Sebelum rilis ke Play
Store, nyalakan kembali `isMinifyEnabled`, lengkapi
`android/app/proguard-rules.pro`, lalu uji ulang di perangkat.

## Alur

1. **Beranda** — mulai hitungan manual atau scan struk. Draft yang belum selesai
   muncul sebagai kartu "Lanjutkan patungan" dan dipulihkan saat aplikasi dibuka.
2. **Peserta** (`lib/participants.dart`) — tambah peserta, pilih penalang, catat
   pesanan, bagi porsi dari baris struk, dan bagi satu porsi ke beberapa orang.
   Paket Gratis dibatasi 8 baris menu per tagihan; struk yang lebih dari 8 item
   tetap diimpor, tetapi harus dikurangi sampai 8 sebelum lanjut.
3. **Pajak & biaya** (`lib/tax.dart`) — pajak %, service %, diskon Rp, ongkir Rp.
   Nominal pajak/layanan yang terbaca dari struk dipakai persis. Sebelum lanjut
   ke Hasil, pengguna Gratis melihat satu iklan interstitial per tagihan.
4. **Hasil** (`lib/result.dart`) — total per orang, tandai lunas, bagikan lewat
   share sheet, atau salin ringkasan. Share dan salin khusus Premium.
5. **Riwayat** — tersimpan lokal lewat `shared_preferences` (maksimal 100 entri)
   dan dicadangkan ke Firestore setelah login Google.
6. **Profil** — status akun dan paket, login Google, sinkronisasi riwayat,
   paywall, pulihkan pembelian, serta pengaturan. Pembelian asli masih
   placeholder sampai RevenueCat dan Google Play Billing tersambung.

## Paket & monetisasi

| Paket | Harga | Isi |
| --- | --- | --- |
| Gratis | Rp0 | Semua fitur inti, maksimal 8 menu per tagihan, ada iklan, share/salin terkunci |
| Bulanan | Rp5.000 | Menu tanpa batas, bebas iklan, share/salin, sinkron riwayat |
| Tahunan | Rp13.000 | Sama seperti bulanan, lebih hemat |
| Lifetime | Rp18.000 | Sama seperti bulanan, sekali bayar |

Phase A saat ini berisi fondasi lokal:

- `PremiumController` (`lib/premium.dart`) sebagai sumber status paket dan batas
  menu. Di build debug, status Premium bisa diaktifkan dari tab **Profil** →
  **Mode pengembangan**.
- `PaywallScreen` (`lib/paywall.dart`) menampilkan tiga paket. Pembelian masih
  lokal di debug dan belum memakai Google Play Billing.
- `AdController` (`lib/ads.dart`) mengatur frekuensi iklan satu kali per tagihan
  dan memakai **interstitial test AdMob**. ID test yang dipakai:
  - App ID: `ca-app-pub-3940256099942544~3347511713` (di `AndroidManifest.xml`).
  - Interstitial: `ca-app-pub-3940256099942544/1033173712` (di `lib/ads.dart`).
  Ganti keduanya dengan ID produksi sebelum rilis.
- `AuthController` (`lib/auth.dart`) sudah memakai Firebase Auth + Google
  Sign-In. Riwayat disinkronkan ke Firestore lewat `lib/cloud_history.dart`.
  RevenueCat dan AdMob akan disambungkan pada phase berikutnya.

## Menyiapkan layanan produksi

Urutan yang disarankan:

1. **Google Play Console** — daftar akun, buat aplikasi dengan package
   `com.tansur.patungan`, aktifkan Play App Signing, lalu buat produk:
   - `premium_monthly` — langganan bulanan, Rp5.000.
   - `premium_yearly` — langganan tahunan, Rp13.000.
   - `premium_lifetime` — produk one-time, Rp18.000.
   Tambahkan license tester untuk pengujian pembelian.
2. **Firebase** — buat project, tambahkan Android app dengan package
   `com.tansur.patungan` dan SHA-1/SHA-256, letakkan `google-services.json` di
   `android/app/`, aktifkan Google Sign-In dan Firestore, lalu pasang aturan
   Firestore di bawah. Jangan commit service account JSON.
3. **RevenueCat** — hubungkan project ke Google Play, impor produk, buat
   entitlement `premium` dan offering `default`, lalu simpan API key.
4. **AdMob** — buat app dan unit interstitial. Mulai dengan test ID, lalu ganti
   ke ID produksi setelah akun disetujui.
5. **Kebijakan** — siapkan privacy policy, terms, dan alur hapus akun. Play
   mewajibkan data safety form dan kebijakan untuk aplikasi yang memakai iklan
   serta menyimpan data pengguna.

Pembelian digital di Google Play wajib memakai Google Play Billing. Produk
lifetime sebaiknya berupa one-time product, bukan subscription. Harga yang
ditampilkan di aplikasi nanti diambil dari RevenueCat/Play agar sesuai pajak
dan mata uang setempat.

Aturan Firestore minimal:

```text
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

## Aturan hitung

- Semua nominal berupa `int` rupiah.
- Pajak dan service dihitung dari `subtotal - diskon`, kecuali struk mencantumkan
  nominal persis (maka nominal itu yang dipakai).
- Diskon, pajak, dan service dibagi proporsional terhadap subtotal tiap orang.
- Ongkir dibagi rata.
- Sisa pembulatan ditanggung penalang agar jumlah semua orang = total tagihan.
- Satu porsi bisa dibagi ke beberapa orang; pembagian memakai metode largest
  remainder sehingga jumlah bagian tetap tepat sama dengan harga porsi.
- Menghapus satu bagian dari porsi bersama akan menghapus seluruh porsi tersebut
  dan mengembalikan porsinya ke daftar struk.

## Struktur kode

| File | Peran |
| --- | --- |
| `lib/main.dart` | Titik masuk, menyambungkan OCR dan penyimpanan riwayat |
| `lib/controller.dart` | `BillController` — seluruh state dan aturan hitung |
| `lib/models.dart` | Model data + format rupiah/tanggal |
| `lib/home.dart` | Shell navigasi + beranda |
| `lib/participants.dart` | Langkah 1: peserta, pesanan, pembagian struk |
| `lib/tax.dart` | Langkah 2: pajak, service, diskon, ongkir |
| `lib/result.dart` | Langkah 3: hasil, status lunas, share khusus Premium |
| `lib/premium.dart` | Status paket, batas 8 menu, helper gating |
| `lib/paywall.dart` | Layar tiga paket + dialog batas Gratis |
| `lib/profile.dart` | Tab Profil: akun, paket, pengaturan, mode dev |
| `lib/ads.dart` | Interstitial AdMob (test ID) sekali per tagihan + fallback placeholder |
| `lib/auth.dart` | Login Google Firebase Auth + hapus akun |
| `lib/cloud_history.dart` | Sinkronisasi riwayat lokal ↔ Firestore, termasuk penghapusan (tombstone) |
| `lib/history.dart`, `lib/history_detail.dart` | Daftar dan detail riwayat |
| `lib/history_prefs.dart` | Persistensi riwayat (JSON di shared_preferences) |
| `lib/draft_store.dart` | Persistensi draft patungan yang belum selesai |
| `lib/scan_flow.dart` | Alur kamera/galeri + pemanggilan OCR |
| `lib/ocr_service.dart` | ML Kit: gambar → baris teks terurut |
| `lib/receipt_rows.dart` | Parser baris struk (murni, bisa dites tanpa plugin) |
| `lib/split_engine.dart` | Alokasi proporsional tanpa selisih pembulatan |
| `lib/theme.dart`, `lib/widgets.dart` | Tema dan komponen UI |

## Pemeriksaan

```bash
flutter analyze
flutter test
```

Menguji Phase A di build debug:

1. Buka tab **Profil** → **Mode pengembangan** → aktifkan **Premium (dev)**.
2. Matikan lagi untuk menguji batas 8 menu, iklan placeholder, dan share yang
   terkunci.
3. Scan struk dengan lebih dari 8 baris, lalu kurangi sampai 8 untuk membuka
   tombol Lanjut. Iklan hanya muncul sekali per tagihan; tombol reset ada di
   Mode pengembangan.
4. Harga dan pembelian masih lokal. Jangan menganggap ini sebagai pembelian
   produksi sampai RevenueCat dan Google Play Billing tersambung.

## Isi repositori

| Path | Isi |
| --- | --- |
| `lib/` | Kode aplikasi |
| `test/` | 40 unit test dan widget test |
| `android/` | Konfigurasi Android (tanpa `google-services.json`) |
| `docs/` | Laporan tugas (`LAPORAN.docx`) dan skrip pembuatnya |
| `firestore.rules`, `firebase.json` | Aturan dan konfigurasi Firestore |

`android/app/google-services.json` tidak disertakan karena repositori ini
publik. Salin berkas tersebut dari Firebase Console (Project settings → Your
apps → Android) ke `android/app/` sebelum menjalankan aplikasi. Tanpa berkas
itu Gradle akan gagal dengan pesan *File google-services.json is missing*.

Berkas tersebut bukan kredensial rahasia menurut Google, tetapi API key di
dalamnya tetap sebaiknya dibatasi (Android app restriction + SHA-1) di Google
Cloud Console. Jangan pernah mengunggah service account JSON.
