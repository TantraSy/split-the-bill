import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Membaca foto struk dan mengembalikan teks per baris visual.
/// ML Kit sering memisahkan nama item dan harga ke blok berbeda,
/// jadi hasilnya digabung ulang berdasarkan posisi vertikal.
class OcrService {
  final _rec = TextRecognizer(script: TextRecognitionScript.latin);

  Future<List<String>> readLines(String path) async {
    final res = await _rec.processImage(InputImage.fromFilePath(path));
    final lines = <TextLine>[];
    for (final b in res.blocks) {
      lines.addAll(b.lines);
    }
    lines.sort(
        (a, b) => a.boundingBox.center.dy.compareTo(b.boundingBox.center.dy));

    final rows = <List<TextLine>>[];
    for (final l in lines) {
      if (rows.isNotEmpty) {
        final ref = rows.last.first.boundingBox;
        if ((l.boundingBox.center.dy - ref.center.dy).abs() <
            ref.height * 0.6) {
          rows.last.add(l);
          continue;
        }
      }
      rows.add([l]);
    }
    return rows.map((r) {
      r.sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left));
      return r.map((l) => l.text).join(' ');
    }).toList();
  }

  void dispose() => _rec.close();
}
