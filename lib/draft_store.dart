import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// Draft patungan yang belum selesai, disimpan agar tahan aplikasi ditutup.
const _key = 'stb_draft_v1';

Future<Map<String, dynamic>?> loadDraftPrefs() async {
  try {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  } catch (_) {
    return null; // data rusak: mulai tanpa draft
  }
}

Future<void> saveDraftPrefs(Map<String, dynamic>? draft) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final people = draft?['people'];
    final receipt = draft?['receiptItems'];
    final kosong = (people is! List || people.isEmpty) &&
        (receipt is! List || receipt.isEmpty);
    if (draft == null || kosong) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, jsonEncode(draft));
    }
  } catch (_) {}
}
