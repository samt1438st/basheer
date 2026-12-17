import 'package:flutter/material.dart';

import '../config.dart';
import '../models/donor.dart';
import '../services/notification_service.dart';
import '../services/profile_service.dart';

/// إعداد ملف الجمعية (أول تشغيل، أو تعديل لاحق من الإعدادات).
class OnboardingScreen extends StatefulWidget {
  final DonorData data;
  final bool editing;
  final VoidCallback onDone;
  const OnboardingScreen(
      {super.key, required this.data, required this.onDone, this.editing = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _profile = ProfileService.instance;
  late final Set<String> _sectors = {..._profile.sectors.value};
  late String? _region = _profile.region.value;
  late bool _all = widget.editing ? NotificationService.instance.followAll.value : false;
  late final _org = TextEditingController(text: _profile.orgName);
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    await _profile.save(
      newSectors: _sectors,
      newRegion: _region,
      allAnnouncements: _all || _sectors.isEmpty,
      org: _org.text.trim(),
    );
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final matching = widget.data.donors
        .where((d) => d.matches(_sectors, _region))
        .length;
    return Scaffold(
      appBar: widget.editing ? AppBar(title: const Text('ملف الجمعية')) : null,
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(22, 20, 22, 24), children: [
          if (!widget.editing) ...[
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset('assets/branding/icon.png', width: 88, height: 88),
              ),
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text('أهلاً بك في ${AppConfig.appName}',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text('عرّفنا بجمعيتك لنبشّرك بالمنح التي تناسبها فقط',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 15)),
            ),
            const SizedBox(height: 26),
          ],
          TextField(
            controller: _org,
            decoration: InputDecoration(
              labelText: 'اسم الجمعية (اختياري)',
              prefixIcon: const Icon(Icons.apartment),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 22),
          const Text('مجالات عمل الجمعية',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('اختر مجالاً أو أكثر', style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in widget.data.sectors)
              FilterChip(
                label: Text(s.name),
                selected: _sectors.contains(s.id),
                onSelected: (v) => setState(() =>
                    v ? _sectors.add(s.id) : _sectors.remove(s.id)),
              ),
          ]),
          const SizedBox(height: 22),
          const Text('منطقة الجمعية',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String?>(
            value: _region,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.place_outlined),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('كل المناطق')),
              for (final r in widget.data.regions)
                DropdownMenuItem(value: r, child: Text(r)),
            ],
            onChanged: (v) => setState(() => _region = v),
          ),
          const SizedBox(height: 18),
          Card(
            child: SwitchListTile(
              value: _all,
              onChanged: (v) => setState(() => _all = v),
              title: const Text('بشّرني بكل الإعلانات',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('حتى التي خارج مجالات الجمعية'),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(children: [
              Icon(Icons.auto_awesome, color: cs.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _sectors.isEmpty
                      ? 'لم تختر مجالاً: ستصلك بشارات كل الجهات.'
                      : '${donorsCount(matching)} من أصل ${widget.data.donors.length} تناسب جمعيتك',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
            child: Text(widget.editing ? 'حفظ' : 'ابدأ',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }
}
