import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

// Kunci baru (v2) karena bentuk datanya beda dari history_store.dart lama.
const _key = 'stb_history_v2';
const _max = 100;

Future<List<HistoryEntry>> loadHistoryPrefs() async {
  try {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return []; // data rusak: mulai kosong
  }
}

Future<void> saveHistoryPrefs(List<HistoryEntry> list) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode([for (final e in list.take(_max)) e.toJson()]));
  } catch (_) {}
}
