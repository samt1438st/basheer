import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/donor.dart';
import '../services/notification_service.dart';
import '../widgets/share_card.dart';
import '../widgets/status_chip.dart';
import 'report_screen.dart';

class DonorDetailScreen extends StatelessWidget {
  final Donor donor;
  final DonorData data;
  const DonorDetailScreen({super.key, required this.donor, required this.data});

  Future<void> _open(BuildContext context, String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تعذر فتح الرابط')));
    }
  }

  static String date(DateTime d) =>
      '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';

  /// يضيف آخر موعد للتقديم، أو موعد الفتح المتوقع، إلى تقويم الجوال.
  void _addToCalendar(Donor d) {
    if (d.deadline != null) {
      Add2Calendar.addEvent2Cal(Event(
        title: 'آخر موعد تقديم: ${d.name}',
        description: 'صفحة التقديم: ${d.applyUrl}\n— من تطبيق بشير',
        startDate: d.deadline!,
        endDate: d.deadline!.add(const Duration(hours: 23)),
        allDay: true,
        iosParams: const IOSParams(reminder: Duration(days: 2)),
      ));
      return;
    }
    final m = d.nextExpectedMonth!;
    final now = DateTime.now();
    final year = m >= now.month ? now.year : now.year + 1;
    final start = DateTime(year, m, 1, 9);
    Add2Calendar.addEvent2Cal(Event(
      title: 'موعد فتح متوقع: ${d.name}',
      description: 'تفتح هذه الجهة التقديم عادة في ${arabicMonths[m - 1]}.\n${d.applyUrl}\n— من تطبيق بشير',
      startDate: start,
      endDate: start.add(const Duration(hours: 1)),
      iosParams: const IOSParams(reminder: Duration(days: 7)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final notif = NotificationService.instance;
    final d = donor;
    final open = d.status == DonorStatus.open;
    final cs = Theme.of(context).colorScheme;
    final canCalendar = (open && d.deadline != null) || (!open && d.nextExpectedMonth != null);
    return Scaffold(
      appBar: AppBar(
        title: Text(d.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'مشاركة',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => showShareSheet(context, d),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 32), children: [
        Text(d.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          StatusChip(d.status),
          if (open && d.daysLeft != null) DeadlineChip(d.daysLeft!),
          if (open && d.openedAt != null)
            Text('منذ ${date(d.openedAt!)}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
        ]),
        if (open && d.deadline != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('آخر موعد للتقديم: ${date(d.deadline!)}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        if (d.announcement != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: const Color(0xFF15803D).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12)),
            child: Text(d.announcement!, style: const TextStyle(height: 1.6)),
          ),
        ],
        const SizedBox(height: 18),
        Text(d.description, style: const TextStyle(fontSize: 15, height: 1.7)),
        const SizedBox(height: 14),
        _row(Icons.category_outlined, 'التصنيف', d.category),
        _row(Icons.place_outlined, 'النطاق', d.region),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final s in d.sectors) Chip(label: Text(data.sectorName(s))),
        ]),

        // ===== متى تفتح عادة؟ =====
        _UsualOpening(d),

        const SizedBox(height: 20),
        if (d.website.isEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(children: [
              Icon(Icons.radar, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'نرصد إعلانات هذه الجهة عبر منصات المنح، وموقعها الرسمي قيد التحقق.',
                  style: TextStyle(height: 1.5),
                ),
              ),
            ]),
          ),
        if (d.applyUrl.isNotEmpty) ...[
          FilledButton.icon(
            onPressed: () => _open(context, d.applyUrl),
            icon: const Icon(Icons.send),
            label: Text(d.website.isEmpty ? 'رابط الإعلان' : 'صفحة التقديم'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          ),
          const SizedBox(height: 10),
        ],
        Row(children: [
          if (d.website.isNotEmpty)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _open(context, d.website),
                icon: const Icon(Icons.language),
                label: const Text('الموقع الرسمي'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              ),
            ),
          if (canCalendar) ...[
            if (d.website.isNotEmpty) const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _addToCalendar(d),
                icon: const Icon(Icons.event_available),
                label: Text(open ? 'أضف الموعد للتقويم' : 'ذكّرني في موعدها'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => showShareSheet(context, d),
          icon: const Icon(Icons.share),
          label: const Text('شارك البشارة في واتساب'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            foregroundColor: const Color(0xFF128C7E),
          ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder(
          valueListenable: notif.followed,
          builder: (context, set, _) {
            final on = set.contains(d.id);
            return TextButton.icon(
              onPressed: () => notif.toggle(d.id),
              icon: Icon(on ? Icons.notifications_active : Icons.notifications_none),
              label: Text(on
                  ? 'ستصلك بشارة هذه الجهة (اضغط للإيقاف)'
                  : 'بشّرني عند فتح التقديم لدى هذه الجهة'),
            );
          },
        ),

        // ===== متطلبات التقديم =====
        const SizedBox(height: 16),
        _Requirements(d),

        const SizedBox(height: 16),
        Center(
          child: TextButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => ReportScreen(data: data, donor: d))),
            icon: Icon(Icons.flag_outlined, color: cs.secondary),
            label: const Text('فتحت هذه الجهة التقديم ولم يصلك تنبيه؟ أبلغنا'),
          ),
        ),
        if (d.lastChecked != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('آخر فحص للموقع: ${date(d.lastChecked!)}',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
          ),
      ]),
    );
  }

  Widget _row(IconData i, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Icon(i, size: 18, color: Colors.grey),
          const SizedBox(width: 8),
          Text('$k: ', style: const TextStyle(fontWeight: FontWeight.w700)),
          Expanded(child: Text(v)),
        ]),
      );
}

class _UsualOpening extends StatelessWidget {
  final Donor d;
  const _UsualOpening(this.d);

  @override
  Widget build(BuildContext context) {
    final months = d.usualMonths;
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.secondaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.insights, color: cs.secondary),
          const SizedBox(width: 8),
          const Text('متى تفتح عادة؟', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
        const SizedBox(height: 8),
        if (months.isEmpty)
          Text('نجمع سجل دورات هذه الجهة، وسيظهر هنا موعدها المعتاد بعد أول دورة نرصدها.',
              style: TextStyle(color: Colors.grey.shade700, height: 1.6))
        else ...[
          Text('تفتح عادة في: ${months.map((m) => arabicMonths[m - 1]).join('، ')}',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          if (d.status != DonorStatus.open && d.nextExpectedMonth != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('الفتح القادم المتوقع: ${arabicMonths[d.nextExpectedMonth! - 1]}',
                  style: TextStyle(color: Colors.grey.shade700)),
            ),
          if (d.cycles.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final c in d.cycles.reversed.take(4))
              Text(
                '• ${arabicMonths[c.opened.month - 1]} ${c.opened.year}'
                '${c.closed != null ? ' — أُغلق بعد ${c.closed!.difference(c.opened).inDays} يوماً' : ''}',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
          ],
        ],
      ]),
    );
  }
}

/// قائمة متطلبات التقديم مع إمكانية التأشير على ما جهّزته الجمعية (تُحفظ على الجهاز).
class _Requirements extends StatefulWidget {
  final Donor d;
  const _Requirements(this.d);

  @override
  State<_Requirements> createState() => _RequirementsState();
}

class _RequirementsState extends State<_Requirements> {
  Set<int> _done = {};
  bool _expanded = false;

  List<String> get _items =>
      widget.d.requirements.isNotEmpty ? widget.d.requirements : commonRequirements;
  String get _key => 'req_${widget.d.id}';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _done = (p.getStringList(_key) ?? []).map(int.parse).toSet());
    });
  }

  Future<void> _toggle(int i) async {
    setState(() => _done.contains(i) ? _done.remove(i) : _done.add(i));
    (await SharedPreferences.getInstance())
        .setStringList(_key, _done.map((e) => '$e').toList());
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final specific = widget.d.requirements.isNotEmpty;
    return Card(
      child: Column(children: [
        ListTile(
          leading: const Icon(Icons.checklist),
          title: const Text('جهّز ملف التقديم', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(specific
              ? 'متطلبات هذه الجهة — أنجزت ${_done.length} من ${items.length}'
              : 'متطلبات شائعة لدى الجهات المانحة — أنجزت ${_done.length} من ${items.length}'),
          trailing: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
          onTap: () => setState(() => _expanded = !_expanded),
        ),
        if (_expanded) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LinearProgressIndicator(
              value: items.isEmpty ? 0 : _done.length / items.length,
              borderRadius: BorderRadius.circular(8),
              minHeight: 6,
            ),
          ),
          for (var i = 0; i < items.length; i++)
            CheckboxListTile(
              dense: true,
              value: _done.contains(i),
              onChanged: (_) => _toggle(i),
              title: Text(items[i]),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          if (!specific)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text('تحقق من المتطلبات الدقيقة في صفحة التقديم الرسمية.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ),
        ],
      ]),
    );
  }
}
