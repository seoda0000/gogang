import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/models.dart';

/// "오후 2:00 · 박성우, 홍길동" — 우리 직원 이름은 남색 굵게.
class MetaLine extends StatelessWidget {
  const MetaLine({
    super.key,
    this.prefix,
    required this.people,
    this.size = 16,
  });

  final String? prefix;
  final List<Person> people;
  final double size;

  @override
  Widget build(BuildContext context) {
    final base = t(size, color: C.muted);
    final spans = <InlineSpan>[];
    if (prefix != null && prefix!.isNotEmpty) {
      spans.add(TextSpan(text: prefix));
      if (people.isNotEmpty) spans.add(const TextSpan(text: ' · '));
    }
    for (var i = 0; i < people.length; i++) {
      if (i > 0) spans.add(const TextSpan(text: ', '));
      final p = people[i];
      spans.add(
        TextSpan(
          text: p.name,
          style: p.staff
              ? base.copyWith(color: C.navy, fontWeight: FontWeight.w700)
              : null,
        ),
      );
    }
    return Text.rich(TextSpan(style: base, children: spans));
  }
}
