import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../models/donor.dart';
import 'report_screen.dart';

class AboutScreen extends StatelessWidget {
  final DonorData data;
  const AboutScreen({super.key, required this.data});

  Future<void> _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عن بشير', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Image.asset('assets/branding/icon.png', width: 112, height: 112),
          ),
        ),
        const SizedBox(height: 14),
        const Center(
          child: Text(AppConfig.appName,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        ),
        const Center(
          child: Text(AppConfig.tagline,
              style: TextStyle(color: Color(0xFFC98A1E), fontSize: 15)),
        ),
        const SizedBox(height: 14),
        if (AppConfig.publisher.isNotEmpty)
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('تطبيق مجاني مقدّم من ${AppConfig.publisher}',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'بشير دليل للجهات المانحة الداعمة للجمعيات الخيرية. يتابع مواقعها على مدار الساعة، '
          'ويبشّرك بإشعار فوري لحظة إعلان أي جهة عن بدء استقبال المشاريع، '
          'لتكون جمعيتك من أوائل المتقدمين.',
          style: TextStyle(fontSize: 15, height: 1.8),
        ),
        const SizedBox(height: 20),
        const _Step(Icons.travel_explore, 'نراقب مواقع الجهات المانحة تلقائياً كل نصف ساعة'),
        const _Step(Icons.notifications_active, 'نبشّرك فور فتح باب التقديم'),
        const _Step(Icons.schedule, 'نذكّرك قبل إغلاق التقديم بثلاثة أيام'),
        const _Step(Icons.tune, 'نرسل لك فقط ما يناسب مجال جمعيتك ومنطقتها'),
        const _Step(Icons.insights, 'نتوقع لك موعد فتح كل جهة من دوراتها السابقة'),
        const SizedBox(height: 20),
        ListTile(
          leading: const Icon(Icons.flag_outlined),
          title: const Text('أبلغ عن إعلان أو اقترح جهة مانحة'),
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => ReportScreen(data: data))),
        ),
        ListTile(
          leading: const Icon(Icons.share_outlined),
          title: const Text('انشر بشير بين الجمعيات'),
          onTap: () => Share.share(
              'تطبيق بشير يبشّر جمعيتك فور فتح الجهات المانحة باب التقديم، مع تذكير قبل الإغلاق.\nحمّله مجاناً: ${AppConfig.shareLink}'),
        ),
        ListTile(
          leading: const Icon(Icons.privacy_tip_outlined),
          title: const Text('سياسة الخصوصية'),
          onTap: () => _open(AppConfig.privacyUrl),
        ),
        const SizedBox(height: 12),
        Text(
          'تنويه: المعلومات مستقاة من المواقع الرسمية للجهات، ويُرجى التحقق من شروط التقديم من موقع الجهة.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.6),
        ),
        const SizedBox(height: 8),
        Center(child: Text(AppConfig.publisher.isEmpty ? 'الإصدار 1.0.0' : 'الإصدار 1.0.0 — © ${AppConfig.publisher}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500))),
      ]),
    );
  }
}

class _Step extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Step(this.icon, this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ]),
      );
}
