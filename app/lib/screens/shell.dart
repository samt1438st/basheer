import 'dart:async';

import 'package:flutter/material.dart';

import '../models/donor.dart';
import '../services/donor_repository.dart';
import '../services/notification_service.dart';
import '../services/profile_service.dart';
import 'about_screen.dart';
import 'announcements_screen.dart';
import 'donor_detail_screen.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

/// الهيكل الرئيسي: تحميل البيانات + شريط التنقل السفلي + فتح الجهة من الإشعار.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final _repo = DonorRepository();
  DonorData? _data;
  int _tab = 0;
  StreamSubscription<String>? _sub;
  String? _pending;

  @override
  void initState() {
    super.initState();
    final n = NotificationService.instance;
    _pending = n.initialDonorId;
    _sub = n.openDonor.stream.listen(_openDonor);
    _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    await ProfileService.instance.load();
    final d = await _repo.load();
    if (!mounted) return;
    setState(() => _data = d);
    if (_repo.lastLoadOffline) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('لا يوجد اتصال — تُعرض آخر نسخة محفوظة')));
    }
    if (_pending != null) {
      _openDonor(_pending!);
      _pending = null;
    }
  }

  void _openDonor(String id) {
    final donor = _data?.byId(id);
    if (donor == null) {
      _pending = id;
      return;
    }
    Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DonorDetailScreen(donor: donor, data: _data!)));
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data != null && !ProfileService.instance.onboarded) {
      return OnboardingScreen(data: data, onDone: () => setState(() {}));
    }
    final openCount =
        data?.donors.where((d) => d.status == DonorStatus.open).length ?? 0;
    return Scaffold(
      body: data == null
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(index: _tab, children: [
              HomeScreen(data: data, onRefresh: _load),
              AnnouncementsScreen(
                  data: data, onRefresh: _load, onOpen: _openDonor),
              AboutScreen(data: data),
            ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.volunteer_activism_outlined),
              selectedIcon: Icon(Icons.volunteer_activism),
              label: 'الجهات'),
          NavigationDestination(
              icon: Badge(
                  isLabelVisible: openCount > 0,
                  label: Text('$openCount'),
                  child: const Icon(Icons.campaign_outlined)),
              selectedIcon: const Icon(Icons.campaign),
              label: 'الإعلانات'),
          const NavigationDestination(
              icon: Icon(Icons.info_outline),
              selectedIcon: Icon(Icons.info),
              label: 'عن بشير'),
        ],
      ),
    );
  }
}
