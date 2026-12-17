enum DonorStatus { open, closed, unknown }

const arabicMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

class Sector {
  final String id;
  final String name;
  const Sector(this.id, this.name);
}

/// دورة تقديم سابقة: متى فتحت ومتى أُغلقت.
class Cycle {
  final DateTime opened;
  final DateTime? closed;
  const Cycle(this.opened, this.closed);
}

class Donor {
  final String id;
  final String name;
  final String category;
  final String region;
  final List<String> regions; // 'all' = كل المناطق
  final String description;
  final List<String> fields;
  final List<String> sectors;
  final String website;
  final String applyUrl;

  /// رابط آخر إعلان رُصد (قد يكون من منصة رصد إن لم يكن للجهة موقع موثّق).
  final String announcementUrl;
  final List<String> requirements;
  final List<int> manualMonths;
  final List<Cycle> cycles;
  final DonorStatus status;
  final DateTime? openedAt;
  final DateTime? lastChecked;
  final DateTime? deadline;
  final String? announcement;

  const Donor({
    required this.id,
    required this.name,
    required this.category,
    required this.region,
    required this.regions,
    required this.description,
    required this.fields,
    required this.sectors,
    required this.website,
    required this.applyUrl,
    this.announcementUrl = '',
    required this.requirements,
    required this.manualMonths,
    required this.cycles,
    required this.status,
    this.openedAt,
    this.lastChecked,
    this.deadline,
    this.announcement,
  });

  int? get daysLeft {
    if (deadline == null) return null;
    final now = DateTime.now();
    return deadline!.difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  /// الأشهر التي تفتح فيها الجهة عادة (من سجل الدورات السابقة أو المدخلة يدوياً)،
  /// مرتبة حسب تكرارها.
  List<int> get usualMonths {
    final count = <int, int>{};
    for (final m in manualMonths) {
      count[m] = (count[m] ?? 0) + 1;
    }
    for (final c in cycles) {
      count[c.opened.month] = (count[c.opened.month] ?? 0) + 1;
    }
    final list = count.keys.toList()
      ..sort((a, b) => count[b]!.compareTo(count[a]!));
    return list;
  }

  /// أقرب شهر قادم يُتوقع أن تفتح فيه.
  int? get nextExpectedMonth {
    final months = usualMonths;
    if (months.isEmpty) return null;
    final now = DateTime.now().month;
    final sorted = [...months]..sort((a, b) =>
        ((a - now + 12) % 12).compareTo((b - now + 12) % 12));
    return sorted.first;
  }

  bool matches(Set<String> userSectors, String? userRegion) {
    final sectorOk =
        userSectors.isEmpty || sectors.any(userSectors.contains);
    final regionOk = userRegion == null ||
        regions.contains('all') ||
        regions.contains(userRegion);
    return sectorOk && regionOk;
  }

  factory Donor.fromJson(Map<String, dynamic> j) {
    final manual = j['manual_status'] as String?;
    final raw = manual ?? j['status'] as String? ?? 'unknown';
    List<String> strs(String k) => (j[k] as List?)?.cast<String>() ?? const [];
    return Donor(
      id: j['id'] as String,
      name: j['name'] as String,
      category: j['category'] as String? ?? '',
      region: j['region'] as String? ?? '',
      regions: j['regions'] == null ? const ['all'] : strs('regions'),
      description: j['description'] as String? ?? '',
      fields: strs('fields'),
      sectors: strs('sectors'),
      website: j['website'] as String? ?? '',
      applyUrl: [j['apply_url'], j['website'], j['announcement_url']]
          .whereType<String>()
          .firstWhere((u) => u.isNotEmpty, orElse: () => ''),
      announcementUrl: j['announcement_url'] as String? ?? '',
      requirements: strs('requirements'),
      manualMonths: (j['usual_months'] as List?)?.cast<int>() ?? const [],
      cycles: ((j['cycles'] as List?) ?? const [])
          .map((c) => Cycle(
                DateTime.parse(c['opened'] as String),
                DateTime.tryParse(c['closed'] as String? ?? ''),
              ))
          .toList(),
      status: switch (raw) {
        'open' => DonorStatus.open,
        'closed' => DonorStatus.closed,
        _ => DonorStatus.unknown,
      },
      openedAt: DateTime.tryParse(j['opened_at'] as String? ?? ''),
      lastChecked: DateTime.tryParse(j['last_checked'] as String? ?? ''),
      deadline: DateTime.tryParse(j['deadline'] as String? ?? ''),
      announcement: j['announcement'] as String?,
    );
  }
}

class Announcement {
  final String donorId;
  final String name;
  final String type; // opened | reminder
  final String text;
  final DateTime? date;

  const Announcement(this.donorId, this.name, this.type, this.text, this.date);

  factory Announcement.fromJson(Map<String, dynamic> j) => Announcement(
        j['donor_id'] as String,
        j['name'] as String? ?? '',
        j['type'] as String? ?? 'opened',
        j['text'] as String? ?? '',
        DateTime.tryParse(j['date'] as String? ?? ''),
      );
}

class DonorData {
  final List<Donor> donors;
  final List<Announcement> history;
  final List<Sector> sectors;
  final List<String> regions;
  const DonorData(this.donors, this.history, this.sectors, this.regions);

  Donor? byId(String id) {
    for (final d in donors) {
      if (d.id == id) return d;
    }
    return null;
  }

  String sectorName(String id) {
    for (final s in sectors) {
      if (s.id == id) return s.name;
    }
    return id;
  }
}

/// متطلبات شائعة تطلبها أغلب الجهات المانحة (تُعرض إذا لم تُحدد متطلبات الجهة).
const commonRequirements = [
  'ترخيص الجمعية ساري المفعول',
  'شهادة تسجيل الجمعية ومحضر تشكيل مجلس الإدارة',
  'خطاب طلب الدعم موقّع من رئيس المجلس أو المدير التنفيذي',
  'مقترح المشروع: الأهداف والفئة المستفيدة والمخرجات',
  'الميزانية التفصيلية للمشروع',
  'آخر قوائم مالية مدققة',
  'شهادة الحساب البنكي باسم الجمعية (آيبان)',
  'التقرير السنوي أو تقرير الإنجازات',
];

/// صيغة العدد الصحيحة: جهة واحدة، جهتان، 3 جهات، 11 جهة.
String donorsCount(int n) => switch (n) {
      0 => 'لا توجد جهات',
      1 => 'جهة واحدة',
      2 => 'جهتان',
      >= 3 && <= 10 => '$n جهات',
      _ => '$n جهة',
    };
