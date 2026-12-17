import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../models/donor.dart';

/// يجلب قائمة الجهات من الإنترنت، ويحفظ نسخة للعمل بدون اتصال،
/// ويرجع للنسخة المضمّنة في التطبيق إذا لم يتوفر شيء.
class DonorRepository {
  static const _cacheKey = 'donors_cache';
  bool lastLoadOffline = false;

  Future<DonorData> load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final res = await http
          .get(Uri.parse(AppConfig.donorsUrl))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final body = utf8.decode(res.bodyBytes);
        final data = _parse(body);
        await prefs.setString(_cacheKey, body);
        lastLoadOffline = false;
        return data;
      }
    } catch (_) {
      // لا يوجد اتصال: نكمل بالنسخة المحفوظة.
    }
    lastLoadOffline = true;
    final cached = prefs.getString(_cacheKey);
    if (cached != null) return _parse(cached);
    return _parse(await rootBundle.loadString('assets/donors.json'));
  }

  DonorData _parse(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final list = (data['donors'] as List)
        .map((e) => Donor.fromJson(e as Map<String, dynamic>))
        .toList();
    int rank(Donor d) => switch (d.status) {
          DonorStatus.open => 0,
          DonorStatus.unknown => 1,
          DonorStatus.closed => 2,
        };
    list.sort((a, b) {
      final o = rank(a).compareTo(rank(b));
      return o != 0 ? o : a.name.compareTo(b.name);
    });
    final history = ((data['history'] as List?) ?? const [])
        .map((e) => Announcement.fromJson(e as Map<String, dynamic>))
        .toList();
    final sectors = ((data['sectors'] as List?) ?? const [])
        .map((e) => Sector(e['id'] as String, e['name'] as String))
        .toList();
    final regions = ((data['regions'] as List?) ?? const []).cast<String>();
    return DonorData(list, history, sectors, regions);
  }
}
