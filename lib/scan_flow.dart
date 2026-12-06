import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'models.dart';
import 'ocr_service.dart';
import 'receipt_rows.dart';
import 'theme.dart';
import 'widgets.dart';

/// Alur scan struk: pilih Kamera / Galeri -> OCR -> daftar menu.
/// Dipasang ke `bill.onScanReceipt` di main.dart.
Future<ScannedReceipt?> scanReceipt(BuildContext context) async {
  final source =
      await showSheet<ImageSource>(context, (ctx) => const _SourceSheet());
  if (source == null || !context.mounted) return null;

  XFile? file;
  try {
    file = await ImagePicker()
        .pickImage(source: source, imageQuality: 90, maxWidth: 2200);
  } catch (e) {
    if (context.mounted) {
      _toast(context,
          'Tidak bisa membuka ${source == ImageSource.camera ? 'kamera' : 'galeri'}: $e');
    }
    return null;
  }
  if (file == null || !context.mounted) return null;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );

  ScannedReceipt? result;
  String? error;
  try {
    result = await _recognize(file.path);
  } catch (e) {
    error = 'Gagal membaca struk: $e';
  }
  if (context.mounted) Navigator.of(context, rootNavigator: true).pop();

  if (!context.mounted) return null;
  if (error != null) {
    _toast(context, error);
    return null;
  }
  if (result == null || result.items.isEmpty) {
    _toast(
        context, 'Menu tidak terbaca. Coba foto yang lebih terang dan lurus.');
    return null;
  }
  return result;
}

void _toast(BuildContext c, String m) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(m)));

class _SourceSheet extends StatelessWidget {
  const _SourceSheet();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Scan struk',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Ambil foto struk atau pilih dari galeri.',
                  style: TextStyle(color: C.muted)),
              const SizedBox(height: 18),
              _Option(
                  icon: Icons.photo_camera_outlined,
                  label: 'Ambil foto',
                  onTap: () => Navigator.pop(context, ImageSource.camera)),
              const SizedBox(height: 12),
              _Option(
                  icon: Icons.photo_library_outlined,
                  label: 'Pilih dari galeri',
                  onTap: () => Navigator.pop(context, ImageSource.gallery)),
            ]),
      );
}

class _Option extends StatelessWidget {
  const _Option({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: C.surface2, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: a(C.primary, .16),
                  borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: C.primarySoft),
            ),
            const SizedBox(width: 14),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16))),
            const Icon(Icons.chevron_right_rounded, color: C.muted),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- OCR

Future<ScannedReceipt> _recognize(String path) async {
  final ocr = OcrService();
  try {
    return parseReceiptRows(await ocr.readLines(path));
  } finally {
    ocr.dispose();
  }
}
