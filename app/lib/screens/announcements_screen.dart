import 'package:flutter/material.dart';

import '../main.dart' show AppColors;
import '../models/donor.dart';

/// سجل آخر الإعلانات: متى فتحت كل جهة التقديم، وتذكيرات الإغلاق.
class AnnouncementsScreen extends StatelessWidget {
  final DonorData data;
  final Future<void> Function() onRefresh;
  final void Function(String donorId) onOpen;
  const AnnouncementsScreen(
      {super.key, required this.data, required this.onRefresh, required this.onOpen});

  static String ago(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 60) return 'قبل ${diff.inMinutes.clamp(1, 59)} دقيقة';
    if (diff.inHours < 24) return 'قبل ${diff.inHours} ساعة';
    if (diff.inDays == 1) return 'أمس';
    if (diff.inDays < 30) return 'قبل ${diff.inDays} يوماً';
    return '${d.year}/${d.month}/${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final items = data.history;
    return Scaffold(
      appBar: AppBar(
        title: const Text('آخر الإعلانات', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: items.isEmpty
            ? ListView(children: [
                const SizedBox(height: 120),
                Icon(Icons.campaign_outlined, size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 12),
                const Center(
                  child: Text('لا توجد إعلانات بعد.\nسنبشّرك فور فتح أي جهة للتقديم.',
                      textAlign: TextAlign.center, style: TextStyle(height: 1.6)),
                ),
              ])
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final a = items[i];
                  final reminder = a.type == 'reminder';
                  final color = reminder ? AppColors.gold : AppColors.open;
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.15),
                        child: Icon(reminder ? Icons.schedule : Icons.campaign, color: color),
                      ),
                      title: Text(a.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(a.text, maxLines: 3, overflow: TextOverflow.ellipsis),
                          if (a.date != null) ...[
                            const SizedBox(height: 4),
                            Text(ago(a.date!),
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                          ],
                        ]),
                      ),
                      onTap: () => onOpen(a.donorId),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
