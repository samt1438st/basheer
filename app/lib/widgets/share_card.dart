import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../config.dart';
import '../models/donor.dart';

/// بطاقة بشارة أنيقة تُشارك كصورة في واتساب وغيره، وتحمل اسم التطبيق ورابطه.
class ShareCard extends StatelessWidget {
  final Donor donor;
  const ShareCard(this.donor, {super.key});

  @override
  Widget build(BuildContext context) {
    final d = donor;
    final open = d.status == DonorStatus.open;
    return Container(
      width: 360,
      padding: const EdgeInsets.all(22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF0B8F7A), Color(0xFF065F52), Color(0xFF033D36)],
        ),
        borderRadius: BorderRadius.all(Radius.circular(26)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset('assets/branding/icon.png', width: 38, height: 38),
          ),
          const SizedBox(width: 10),
          const Text(AppConfig.appName,
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFFD873),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(open ? '🔔 بشارة' : 'جهة مانحة',
                style: const TextStyle(color: Color(0xFF3D2A00), fontWeight: FontWeight.w800, fontSize: 13)),
          ),
        ]),
        const SizedBox(height: 22),
        Text(d.name,
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.3)),
        const SizedBox(height: 8),
        Text(open ? 'فتحت باب التقديم الآن' : d.category,
            style: const TextStyle(color: Color(0xFFFFD873), fontSize: 16, fontWeight: FontWeight.w700)),
        if (d.announcement != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(d.announcement!,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.6)),
          ),
        ],
        if (d.deadline != null && open) ...[
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.schedule, color: Color(0xFFFFD873), size: 18),
            const SizedBox(width: 6),
            Text('آخر موعد: ${d.deadline!.year}/${d.deadline!.month}/${d.deadline!.day}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ]),
        ],
        const SizedBox(height: 20),
        Container(height: 1, color: Colors.white24),
        const SizedBox(height: 12),
        const Text('حمّل تطبيق بشير ليصلك التنبيه أولاً بأول',
            style: TextStyle(color: Colors.white70, fontSize: 13)),
        if (AppConfig.publisher.isNotEmpty) ...[
          const SizedBox(height: 2),
          const Text('مقدّم من ${AppConfig.publisher}',
              style: TextStyle(color: Color(0xFFFFD873), fontSize: 11)),
        ],
      ]),
    );
  }
}

/// يعرض معاينة البطاقة ثم يشاركها صورةً مع نص ورابط.
Future<void> showShareSheet(BuildContext context, Donor donor) {
  final key = GlobalKey();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        RepaintBoundary(key: key, child: Directionality(
          textDirection: TextDirection.rtl,
          child: ShareCard(donor),
        )),
        const SizedBox(height: 18),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          icon: const Icon(Icons.share),
          label: const Text('مشاركة البطاقة'),
          onPressed: () async {
            final text = donor.status == DonorStatus.open
                ? '🔔 ${donor.name} فتحت باب التقديم!\nصفحة التقديم: ${donor.applyUrl}\n\nوصلتني البشارة عبر تطبيق بشير: ${AppConfig.shareLink}'
                : '${donor.name}\n${donor.applyUrl}\n\nدليل الجهات المانحة — تطبيق بشير: ${AppConfig.shareLink}';
            try {
              final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
              final image = await boundary.toImage(pixelRatio: 3);
              final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
              await Share.shareXFiles(
                [XFile.fromData(bytes!.buffer.asUint8List(), mimeType: 'image/png', name: 'basheer.png')],
                text: text,
              );
            } catch (_) {
              await Share.share(text);
            }
            if (ctx.mounted) Navigator.pop(ctx);
          },
        ),
      ]),
    ),
  );
}
