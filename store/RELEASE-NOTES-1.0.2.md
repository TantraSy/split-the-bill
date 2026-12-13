Versi 1.0.2 — mode pengembangan dihapus.

## Perubahan

- **Mode pengembangan dihapus dari build rilis.** Sebelumnya build release dibuat
  dengan `--dart-define=ALLOW_LOCAL_PREMIUM=true`, sehingga menu
  Profil → Mode pengembangan → Premium (dev) tampil dan siapa pun bisa mengaktifkan
  Premium tanpa membayar. Pada versi ini flag tersebut tidak dipakai, sehingga
  bagian itu tidak ikut terkompilasi ke dalam APK.
- Tombol "Aktifkan" pada halaman Premium kini menampilkan pesan bahwa pembelian
  belum aktif, bukan mengaktifkan Premium lokal.
- versionCode 3, versionName 1.0.2. Ditandatangani keystore yang sama, sehingga
  dapat dipasang sebagai pembaruan di atas 1.0.1.

## Cara install

1. Unduh `SplitTheBill-1.0.2.apk`
2. Buka berkasnya, izinkan "instal dari sumber tidak dikenal"
3. Android 7.0 (SDK 24) atau lebih baru

## Catatan

- Iklan masih memakai unit uji resmi AdMob, bukan iklan produksi.
- Pembelian Premium belum tersambung ke Google Play Billing/RevenueCat, jadi
  seluruh fitur Premium memang belum bisa dibeli pada versi ini.
- Ukuran APK 93,0 MB karena minifikasi R8 dimatikan pada build ini.

## Berkas

- SHA-256: `3EB32EF8B21B8F558977D473D7D26669F80C52D6B8B3C9645590C1186A67AC89`
- SHA-1 berkas: `7a0f2ddd2d72d18658aebb3eb3958c4cac70c428`
- SHA-1 sertifikat: `30:A9:78:F4:85:C4:20:C5:AA:09:54:E7:39:2A:D8:27:31:25:33:06`
