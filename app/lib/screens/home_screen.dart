import 'package:flutter/material.dart';

import '../config.dart';
import '../models/donor.dart';
import '../services/notification_service.dart';
import '../services/profile_service.dart';
import '../widgets/status_chip.dart';
import 'donor_detail_screen.dart';
import 'onboarding_screen.dart';

class HomeScreen extends StatefulWidget {
  final DonorData data;
  final Future<void> Function() onRefresh;
  const HomeScreen({super.key, required this.data, required this.onRefresh});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

enum _Filter { match, all, open, followed }

class _HomeScreenState extends State<HomeScreen> {
  final _notif = NotificationService.instance;
  final _profile = ProfileService.instance;
  String _query = '';
  late _Filter _filter =
      _hasProfile ? _Filter.match : _Filter.all;

  bool get _hasProfile =>
      _profile.sectors.value.isNotEmpty || _profile.region.value != null;
  String? _field;

  List<Donor> get _donors => widget.data.donors;

  List<Sector> get _allFields => widget.data.sectors;

  List<Donor> get _visible {
    final q = _query.trim();
    return _donors.where((d) {
      if (_filter == _Filter.open && d.status != DonorStatus.open) return false;
      if (_filter == _Filter.match &&
          !d.matches(_profile.sectors.value, _profile.region.value)) {
        return false;
      }
      if (_filter == _Filter.followed &&
          !_notif.followed.value.contains(d.id)) {
        return false;
      }
      if (_field != null && !d.sectors.contains(_field)) return false;
      if (q.isEmpty) return true;
      return d.name.contains(q) ||
          d.category.contains(q) ||
          d.region.contains(q) ||
          d.fields.any((f) => f.contains(q)) ||
          d.sectors.any((s) => widget.data.sectorName(s).contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final openCount = _donors.where((d) => d.status == DonorStatus.open).length;
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ValueListenableBuilder(
        valueListenable: _notif.followed,
        builder: (context, _, __) => CustomScrollView(slivers: [
          SliverToBoxAdapter(child: _Header(openCount: openCount, total: _donors.length, onSettings: _showSettings)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم الجهة أو المجال أو المنطقة',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Theme.of(context).cardTheme.color,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final f in _Filter.values)
                      if (f != _Filter.match || _hasProfile)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(switch (f) {
                            _Filter.match => 'يناسب جمعيتي',
                            _Filter.all => 'الكل',
                            _Filter.open => 'مفتوح الآن ($openCount)',
                            _Filter.followed =>
                              'أتابعها (${_notif.followed.value.length})',
                          }),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: PopupMenuButton<String?>(
                        onSelected: (v) => setState(() => _field = v),
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: null, child: Text('كل المجالات')),
                          for (final f in _allFields)
                            PopupMenuItem(value: f.id, child: Text(f.name)),
                        ],
                        child: Chip(
                          avatar: Icon(Icons.filter_list, size: 18, color: cs.primary),
                          label: Text(_field == null ? 'المجال' : widget.data.sectorName(_field!)),
                          backgroundColor: _field != null ? cs.secondaryContainer : null,
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 8),
              ]),
            ),
          ),
          if (_visible.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _Empty(),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverList.builder(
                itemCount: _visible.length,
                itemBuilder: (_, i) => _DonorCard(_visible[i], widget.data),
              ),
            ),
        ]),
      ),
    );
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.apartment),
            title: Text(_profile.orgName.isEmpty ? 'ملف الجمعية' : _profile.orgName,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(_profile.sectors.value.isEmpty
                ? 'كل المجالات'
                : _profile.sectors.value.map(widget.data.sectorName).join('، ')),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(
                builder: (ctx) => OnboardingScreen(
                  data: widget.data,
                  editing: true,
                  onDone: () {
                    Navigator.pop(ctx);
                    setState(() => _filter = _hasProfile ? _Filter.match : _Filter.all);
                  },
                ),
              ));
            },
          ),
          const Divider(),
          ValueListenableBuilder(
            valueListenable: _notif.followAll,
            builder: (context, v, _) => SwitchListTile(
              title: const Text('بشّرني بكل الإعلانات',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text(
                  'عند إيقافه تصلك فقط بشارات مجالات جمعيتك والجهات التي فعّلت جرسها'),
              value: v,
              onChanged: _notif.setFollowAll,
            ),
          ),
          if (!_notif.available)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('خدمة الإشعارات غير مفعّلة على هذا الجهاز.',
                  style: TextStyle(color: Colors.orange)),
            ),
        ]),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int openCount;
  final int total;
  final VoidCallback onSettings;
  const _Header({required this.openCount, required this.total, required this.onSettings});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 14, 12, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFF0B8F7A), Color(0xFF065F52), Color(0xFF033D36)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset('assets/branding/icon.png', width: 44, height: 44),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(AppConfig.appName,
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1.1)),
              Text(AppConfig.tagline,
                  style: TextStyle(color: Color(0xFFFFD873), fontSize: 13)),
            ]),
          ),
          IconButton(
            tooltip: 'إعدادات التنبيه',
            onPressed: onSettings,
            icon: const Icon(Icons.notifications_active_outlined, color: Colors.white),
          ),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          _Stat(value: '$openCount', label: openCount >= 3 && openCount <= 10 ? 'جهات تستقبل المشاريع الآن' : 'تستقبل المشاريع الآن', highlight: openCount > 0),
          const SizedBox(width: 10),
          _Stat(value: '$total', label: total >= 3 && total <= 10 ? 'جهات مانحة في الدليل' : 'جهة مانحة في الدليل'),
        ]),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  final bool highlight;
  const _Stat({required this.value, required this.label, this.highlight = false});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: highlight ? 0.18 : 0.1),
            borderRadius: BorderRadius.circular(16),
            border: highlight ? Border.all(color: const Color(0xFFFFD873), width: 1.2) : null,
          ),
          child: Row(children: [
            Text(value,
                style: TextStyle(
                    color: highlight ? const Color(0xFFFFD873) : Colors.white,
                    fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label,
                  style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.3)),
            ),
          ]),
        ),
      );
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.search_off, size: 56, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          const Text('لا توجد نتائج مطابقة'),
        ]),
      );
}

class _DonorCard extends StatelessWidget {
  final Donor d;
  final DonorData data;
  const _DonorCard(this.d, this.data);

  @override
  Widget build(BuildContext context) {
    final notif = NotificationService.instance;
    final following = notif.followed.value.contains(d.id);
    final cs = Theme.of(context).colorScheme;
    final open = d.status == DonorStatus.open;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: open ? const BorderSide(color: Color(0xFF15803D), width: 1.3) : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => DonorDetailScreen(donor: d, data: data))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.volunteer_activism, color: cs.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.name,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text('${d.category} · ${d.region}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    StatusChip(d.status),
                    if (open && d.daysLeft != null) DeadlineChip(d.daysLeft!),
                  ]),
                ],
              ),
            ),
            IconButton(
              tooltip: following ? 'إيقاف التنبيه' : 'بشّرني بهذه الجهة',
              icon: Icon(
                following ? Icons.notifications_active : Icons.notifications_none,
                color: following ? Theme.of(context).colorScheme.secondary : null,
              ),
              onPressed: () {
                notif.toggle(d.id);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(
                    content: Text(following
                        ? 'أوقفت تنبيهات ${d.name}'
                        : 'سنبشّرك فور فتح ${d.name} للتقديم'),
                  ));
              },
            ),
          ]),
        ),
      ),
    );
  }
}
