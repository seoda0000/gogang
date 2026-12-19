import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import '../calendar/calendar_screen.dart';
import 'web_header.dart';

/// PC 전체 달력: 칸 안에 고객사 이름, 오른쪽 날짜별 목록, 달력 아래 고객사 버튼.
class WebCalendar extends ConsumerStatefulWidget {
  const WebCalendar({super.key, required this.state});

  final CalendarState state;

  @override
  ConsumerState<WebCalendar> createState() => _WebCalendarState();
}

class _WebCalendarState extends ConsumerState<WebCalendar> {
  CalendarState get _s => widget.state;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final shown = _s.shown(data);
    final items = _s.listed(data);
    final monthCount = _s.monthActivities(data);
    final nClients = _s.chips(data).length;

    return Scaffold(
      backgroundColor: C.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const WebHeader(showCalendar: false),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MonthNav(
                        state: _s,
                        onChanged: () => setState(() {}),
                        style: t(28, weight: FontWeight.w700, spacing: -0.02),
                        trailing: Text(
                          monthCount.isEmpty
                              ? '이번 달 기록 없음'
                              : '기록 ${monthCount.length}건 · 고객사 $nClients곳',
                          style: t(17, color: C.ink2),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: C.card,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          children: [
                            const WeekdayHeader(size: 16),
                            const SizedBox(height: 8),
                            GridView.count(
                              crossAxisCount: 7,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 6,
                              mainAxisExtent: 86,
                              children: [
                                for (var i = 0; i < _s.cellCount; i++)
                                  _cell(data, i, shown),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      ClientChipRow(
                        state: _s,
                        data: data,
                        onChanged: () => setState(() {}),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                SizedBox(width: 380, child: _aside(data, items)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _cell(AppData data, int i, List<Activity> shown) {
    final d = i - _s.lead + 1;
    if (d < 1 || d > _s.daysInMonth) return const SizedBox();
    final on = d == _s.day;
    final dayActs = shown.where((a) => a.date.day == d).toList();
    final has = dayActs.isNotEmpty;
    final co = _s.clientId != null;
    final names = <String>[];
    for (final a in dayActs.reversed) {
      final n = data.client(a.clientId)?.name ?? '';
      if (!names.contains(n)) names.add(n);
    }
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: on ? C.navy : (co && has ? C.navySoft : Colors.transparent),
        width: 2,
      ),
    );
    return Opacity(
      opacity: co && !has && !on ? 0.4 : 1,
      child: Semantics(
        button: true,
        selected: on,
        label: '${_s.month.month}월 $d일${has ? ', 기록 있음' : ''}',
        excludeSemantics: true,
        child: Material(
          color: on || has ? Colors.white : C.bg,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: () => setState(() => _s.pickDay(d)),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$d',
                    style: t(
                      17,
                      weight: has || on ? FontWeight.w700 : FontWeight.w500,
                      color: on ? C.navy : (i % 7 == 0 ? C.sunday : C.ink),
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final n in names.take(2))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: ColoredBox(
                          color: on ? C.card : C.bg,
                          child: Row(
                            children: [
                              Container(width: 3, height: 22, color: C.teal),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  n,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t(14),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _aside(AppData data, List<Activity> items) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: C.navySoft, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  _s.title(data),
                  style: t(22, weight: FontWeight.w700),
                ),
              ),
              if (items.isNotEmpty)
                Text('기록 ${items.length}건', style: t(16, color: C.muted)),
            ],
          ),
          const SizedBox(height: 12),
          if (items.isEmpty) EmptyBox(_s.emptyText(data)),
          for (final a in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DayItem(activity: a, data: data, state: _s),
            ),
          const SizedBox(height: 4),
          PrimaryButton(
            label: '+ 기록 남기기',
            height: 52,
            fontSize: 18,
            onPressed: () => context.go('/'),
          ),
        ],
      ),
    );
  }
}
