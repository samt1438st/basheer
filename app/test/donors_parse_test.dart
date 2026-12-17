import 'dart:convert';
import 'dart:io';

import 'package:basheer/models/donor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('كل الجهات في الملف تُقرأ بلا أخطاء', () {
    final j = jsonDecode(File('assets/donors.json').readAsStringSync());
    final donors = (j['donors'] as List)
        .map((e) => Donor.fromJson(e as Map<String, dynamic>))
        .toList();
    expect(donors, isNotEmpty);
    for (final d in donors.where((d) => d.website.isNotEmpty)) {
      expect(d.applyUrl, isNotEmpty);
    }
  });
}
