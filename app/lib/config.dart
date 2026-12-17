/// إعدادات التطبيق — عدّل القيم المعلّمة بـ ⚙️ قبل النشر.
class AppConfig {
  static const String appName = 'بَشِير';
  static const String tagline = 'أول من يبشّرك بفتح المنح';

  /// ⚙️ اسم الناشر (اسمك) — يظهر في شاشة "عن بشير" وبطاقة المشاركة.
  /// اتركه فارغاً لإخفائه.
  static const String publisher = 'سلطان الطلحي';

  /// ⚙️ رابط ملف الجهات المانحة (يتحدث تلقائياً من نظام المراقبة).
  static const String donorsUrl =
      'https://raw.githubusercontent.com/samt1438st/basheer/main/data/donors.json';

  /// ⚙️ رابط سياسة الخصوصية (GitHub Pages).
  static const String privacyUrl = 'https://samt1438st.github.io/basheer/privacy.html';

  /// ⚙️ رابط تحميل التطبيق — يظهر في بطاقات المشاركة.
  static const String shareLink = 'https://samt1438st.github.io/basheer/';

  /// ⚙️ رقم واتساب لاستقبال البلاغات عن الإعلانات والجهات الجديدة
  /// بالصيغة الدولية بدون + أو أصفار، مثل 9665XXXXXXXX. اتركه فارغاً لاستخدام البريد.
  static const String reportWhatsApp = '966562140303';

  /// ⚙️ بريد بديل لاستقبال البلاغات.
  static const String reportEmail = 'sama1433s@gmail.com';

  static const String allTopic = 'all_donors';
  static String donorTopic(String id) => 'donor_$id';
  static String sectorTopic(String id) => 'sector_$id';
}
