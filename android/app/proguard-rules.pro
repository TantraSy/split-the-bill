# Aturan R8 untuk build release.
#
# Plugin google_mlkit_text_recognition mereferensikan opsi recognizer untuk
# semua aksara (Chinese, Devanagari, Japanese, Korean), padahal aplikasi ini
# hanya memakai script Latin. Kelas aksara lain tidak ikut dibundel sehingga
# R8 melaporkan "missing class" dan menggagalkan build. Baris di bawah hanya
# menonaktifkan peringatan tersebut; tidak ada kelas yang dihapus.

-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions

# Pertahankan kelas ML Kit yang dipanggil lewat refleksi oleh plugin.
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**
