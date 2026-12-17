import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../models/donor.dart';

/// "أبلغ عن إعلان": المستخدم يبلغ عن منحة مفتوحة لم يلتقطها النظام أو عن جهة جديدة.
/// يُرسل البلاغ إلى واتساب أو بريد صاحب التطبيق (بلا تكلفة ولا خادم).
class ReportScreen extends StatefulWidget {
  final DonorData data;
  final Donor? donor;
  const ReportScreen({super.key, required this.data, this.donor});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late String _type = widget.donor == null ? 'new' : 'open';
  late String? _donorId = widget.donor?.id;
  final _name = TextEditingController();
  final _link = TextEditingController();
  final _note = TextEditingController();

  bool get _configured =>
      AppConfig.reportWhatsApp.isNotEmpty || AppConfig.reportEmail.isNotEmpty;

  Future<void> _send() async {
    final donorName = _type == 'new'
        ? _name.text.trim()
        : widget.data.byId(_donorId ?? '')?.name ?? '';
    if (donorName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اكتب اسم الجهة أو اخترها')));
      return;
    }
    final msg = [
      _type == 'new' ? '➕ اقتراح جهة مانحة جديدة' : '📢 بلاغ: جهة فتحت باب التقديم',
      'الجهة: $donorName',
      if (_link.text.trim().isNotEmpty) 'الرابط: ${_link.text.trim()}',
      if (_note.text.trim().isNotEmpty) 'ملاحظة: ${_note.text.trim()}',
      '— مرسل من تطبيق بشير',
    ].join('\n');
    final uri = AppConfig.reportWhatsApp.isNotEmpty
        ? Uri.parse('https://wa.me/${AppConfig.reportWhatsApp}?text=${Uri.encodeComponent(msg)}')
        : Uri(scheme: 'mailto', path: AppConfig.reportEmail, query:
            'subject=${Uri.encodeComponent('بلاغ من تطبيق بشير')}&body=${Uri.encodeComponent(msg)}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('شكراً لك! سنراجع البلاغ ونبشّر الجميع')));
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String l, IconData i) => InputDecoration(
          labelText: l,
          prefixIcon: Icon(i),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('أبلغ عن إعلان')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text('ساعدنا في تبشير الجمعيات: إن رأيت جهة فتحت التقديم ولم يصل تنبيه، أو جهة مانحة غير موجودة في الدليل، أخبرنا.',
            style: TextStyle(color: Colors.grey.shade700, height: 1.7)),
        const SizedBox(height: 18),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'open', label: Text('جهة فتحت التقديم'), icon: Icon(Icons.campaign)),
            ButtonSegment(value: 'new', label: Text('جهة جديدة'), icon: Icon(Icons.add_business)),
          ],
          selected: {_type},
          onSelectionChanged: (s) => setState(() => _type = s.first),
        ),
        const SizedBox(height: 18),
        if (_type == 'open')
          DropdownButtonFormField<String>(
            value: _donorId,
            isExpanded: true,
            decoration: deco('الجهة', Icons.volunteer_activism),
            items: [
              for (final d in widget.data.donors)
                DropdownMenuItem(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _donorId = v),
          )
        else
          TextField(controller: _name, decoration: deco('اسم الجهة المانحة', Icons.volunteer_activism)),
        const SizedBox(height: 14),
        TextField(
          controller: _link,
          keyboardType: TextInputType.url,
          textDirection: TextDirection.ltr,
          decoration: deco('رابط الإعلان أو الموقع', Icons.link),
        ),
        const SizedBox(height: 14),
        TextField(controller: _note, maxLines: 3, decoration: deco('ملاحظة (اختياري)', Icons.notes)),
        const SizedBox(height: 22),
        if (!_configured)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('لم تُفعّل قناة استقبال البلاغات بعد.', style: TextStyle(color: Colors.orange)),
          ),
        FilledButton.icon(
          onPressed: _configured ? _send : null,
          icon: const Icon(Icons.send),
          label: const Text('إرسال البلاغ'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
      ]),
    );
  }
}
