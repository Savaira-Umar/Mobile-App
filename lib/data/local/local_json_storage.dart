import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class LocalJsonStorage {
  @visibleForTesting
  static bool useMemoryOnly = false;
  static final Map<String, String> _memoryFallback = {};

  static Future<File?> _getFile(String filename) async {
    if (useMemoryOnly) return null;
    try {
      final dir = await getApplicationDocumentsDirectory()
          .timeout(const Duration(seconds: 2));
      return File('${dir.path}/$filename');
    } catch (e) {
      debugPrint('LocalJsonStorage using in-memory fallback for $filename: $e');
      return null;
    }
  }

  static Future<String?> readString(String filename) async {
    try {
      final file = await _getFile(filename);
      if (file != null && await file.exists()) {
        return await file.readAsString();
      }
    } catch (e) {
      debugPrint('LocalJsonStorage readString error on $filename: $e');
    }
    return _memoryFallback[filename];
  }

  static Future<void> writeString(String filename, String content) async {
    _memoryFallback[filename] = content;
    try {
      final file = await _getFile(filename);
      if (file != null) {
        await file.writeAsString(content, flush: true);
      }
    } catch (e) {
      debugPrint('LocalJsonStorage writeString error on $filename: $e');
    }
  }

  static Future<dynamic> readJson(String filename) async {
    final raw = await readString(filename);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return jsonDecode(raw);
    } catch (e) {
      debugPrint('LocalJsonStorage JSON decode error on $filename: $e');
      return null;
    }
  }

  static Future<void> writeJson(String filename, dynamic data) async {
    final encoded = const JsonEncoder.withIndent('  ').convert(data);
    await writeString(filename, encoded);
  }

  static Future<void> clearAll() async {
    _memoryFallback.clear();
    if (useMemoryOnly) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final files = dir.listSync();
      for (final f in files) {
        if (f is File && f.path.endsWith('.json')) {
          await f.delete();
        }
      }
    } catch (_) {}
  }
}
