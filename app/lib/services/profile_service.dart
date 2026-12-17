import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import 'notification_service.dart';

/// ملف الجمعية: مجالاتها ومنطقتها، ويحدد البشارات التي تصلها.
class ProfileService {
  ProfileService._();
  static final instance = ProfileService._();

  static const _sectorsKey = 'profile_sectors';
  static const _regionKey = 'profile_region';
  static const _doneKey = 'profile_done';
  static const _orgKey = 'profile_org';

  final sectors = ValueNotifier<Set<String>>({});
  final region = ValueNotifier<String?>(null);
  String orgName = '';
  bool onboarded = false;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    sectors.value = (p.getStringList(_sectorsKey) ?? []).toSet();
    region.value = p.getString(_regionKey);
    orgName = p.getString(_orgKey) ?? '';
    onboarded = p.getBool(_doneKey) ?? false;
  }

  /// يحفظ الملف ويعيد ضبط الاشتراكات:
  /// - "كل الإعلانات": موضوع عام واحد.
  /// - حسب المجالات: موضوع لكل مجال (sector_ + المعرّف).
  Future<void> save({
    required Set<String> newSectors,
    required String? newRegion,
    required bool allAnnouncements,
    String org = '',
  }) async {
    final p = await SharedPreferences.getInstance();
    final notif = NotificationService.instance;
    for (final s in sectors.value.difference(newSectors)) {
      await notif.unsubscribe(AppConfig.sectorTopic(s));
    }
    if (!allAnnouncements) {
      for (final s in newSectors) {
        await notif.subscribe(AppConfig.sectorTopic(s));
      }
    } else {
      for (final s in newSectors) {
        await notif.unsubscribe(AppConfig.sectorTopic(s));
      }
    }
    await notif.setFollowAll(allAnnouncements);

    sectors.value = newSectors;
    region.value = newRegion;
    orgName = org;
    onboarded = true;
    await p.setStringList(_sectorsKey, newSectors.toList());
    newRegion == null ? await p.remove(_regionKey) : await p.setString(_regionKey, newRegion);
    await p.setString(_orgKey, org);
    await p.setBool(_doneKey, true);
  }
}
