import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../activities/log_screen.dart';
import '../web/web_calendar.dart';

/// 달력 화면이 같이 쓰는 상태: 보고 있는 달, 고른 날, 고른 고객사.
class CalendarState {
  CalendarState({required this.month, this.day, this.clientId});

  DateTime month;
  int? day;
  String? clientId;

  factory CalendarState.today() {
    final now = DateTime.now();
    return CalendarState(month: DateTime(now.year, now.month), day: now.day);
  }

  int get daysInMonth => DateUtils.getDaysInMonth(month.year, month.month);

  /// 1일 앞 빈칸 수(일요일 시작).
  int get lead => DateTime(month.year, month.month, 1).weekday % 7;

  int get cellCount => ((lead + daysInMonth + 6) ~/ 7) * 7;

  List<Activity> monthActivities(AppData data) =>
      data.activities
          .where(
            (a) => a.date.year == month.year && a.date.month == month.month,
          )
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  /// 고객사 버튼: 최근 기록 순.
  List<(Client, int)> chips(AppData data) {
    final acts = monthActivities(data);
    final ids = <String>[];
    for (final a in acts) {
      if (!ids.contains(a.clientId)) ids.add(a.clientId);
    }
    return [
      for (final id in ids)
        if (data.client(id) case final c?)
          (c, acts.where((a) => a.clientId == id).length),
    ];
  }

  List<Activity> shown(AppData data) {
    final acts = monthActivities(data);
    return clientId == null
        ? acts
        : acts.where((a) => a.clientId == clientId).toList();
  }

  List<Activity> listed(AppData data) {
    final s = shown(data);
    return day == null ? s : s.where((a) => a.date.day == day).toList();
  }

  String title(AppData data) {
    if (day != null) {
      return monthDayWeekday(DateTime(month.year, month.month, day!));
    }
    return '${data.client(clientId ?? '')?.name ?? ''} · ${month.month}월 기록';
  }

  String emptyText(AppData data) => clientId == null
      ? '이날은 기록이 없어요'
      : '이날은 ${data.client(clientId!)?.name ?? ''} 기록이 없어요';

  void moveMonth(int delta) {
    month = DateTime(month.year, month.month + delta);
    final now = DateTime.now();
    day = clientId != null
        ? null
        : (month.year == now.year && month.month == now.month ? now.day : 1);
  }

  void pickChip(String? id) {
    clientId = id;
    if (id != null) {
      day = null;
    } else {
      final now = DateTime.now();
      day = month.year == now.year && month.month == now.month ? now.day : 1;
    }
  }

  void pickDay(int d) {
    day = (day == d && clientId != null) ? null : d;
  }
}

/// 전체 달력(앱).
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  final _s = CalendarState.today();

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width >= AppConstants.wideBreakpoint) {
      return WebCalendar(state: _s);
    }
    final data = ref.watch(dataProvider);
    final shown = _s.shown(data);
    final items = _s.listed(data);

    return MobilePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: '전체 달력',
            backLabel: '홈으로',
            onBack: () => context.go('/'),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: [
                MonthNav(
                  state: _s,
                  onChanged: () => setState(() {}),
                  style: t(22, weight: FontWeight.w700),
                  spread: true,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: C.card,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const WeekdayHeader(size: 15),
                      const SizedBox(height: 6),
                      GridView.count(
                        crossAxisCount: 7,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 4,
                        childAspectRatio: 1.05,
                        children: [
                          for (var i = 0; i < _s.cellCount; i++)
                            _cell(i, shown),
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
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        _s.title(data),
                        style: t(19, weight: FontWeight.w700),
                      ),
                    ),
                    if (items.isNotEmpty)
                      Text('기록 ${items.length}건', style: t(16, color: C.muted)),
                  ],
                ),
                const SizedBox(height: 8),
                if (items.isEmpty) EmptyBox(_s.emptyText(data)),
                for (final a in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: DayItem(activity: a, data: data, state: _s),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(int i, List<Activity> shown) {
    final d = i - _s.lead + 1;
    if (d < 1 || d > _s.daysInMonth) return const SizedBox();
    final on = d == _s.day;
    final has = shown.any((a) => a.date.day == d);
    final co = _s.clientId != null;
    final sunday = i % 7 == 0;
    return Semantics(
      button: true,
      selected: on,
      label: '${_s.month.month}월 $d일${has ? ', 기록 있음' : ''}',
      excludeSemantics: true,
      child: InkResponse(
        onTap: () => setState(() => _s.pickDay(d)),
        radius: 24,
        child: Opacity(
          opacity: co && !has && !on ? 0.35 : 1,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on
                      ? C.navy
                      : (co && has ? Colors.white : Colors.transparent),
                ),
                child: Text(
                  '$d',
                  style: t(
                    17,
                    weight: has || on ? FontWeight.w700 : FontWeight.w500,
                    color: on
                        ? Colors.white
                        : (co && has ? C.navy : (sunday ? C.sunday : C.ink)),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: has ? (on ? C.navy : C.teal) : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WeekdayHeader extends StatelessWidget {
  const WeekdayHeader({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, d) in ['일', '월', '화', '수', '목', '금', '토'].indexed)
        Expanded(
          child: Text(
            d,
            textAlign: TextAlign.center,
            style: t(
              size,
              weight: FontWeight.w600,
              color: i == 0 ? C.sunday : (i == 6 ? C.navy : C.muted),
            ),
          ),
        ),
    ],
  );
}

class MonthNav extends StatelessWidget {
  const MonthNav({
    super.key,
    required this.state,
    required this.onChanged,
    required this.style,
    this.spread = false,
    this.trailing,
  });

  final CalendarState state;
  final VoidCallback onChanged;
  final TextStyle style;
  final bool spread;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    Widget btn(String icon, String label, int delta) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: C.card,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            state.moveMonth(delta);
            onChanged();
          },
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(child: SvgIcon(icon, size: 22)),
          ),
        ),
      ),
    );
    final title = Text(
      yearMonth(state.month),
      textAlign: TextAlign.center,
      style: style,
    );
    return Row(
      children: [
        btn(Svgs.back, '이전 달', -1),
        if (spread)
          Expanded(child: title)
        else
          SizedBox(width: 176, child: title),
        btn(Svgs.forward, '다음 달', 1),
        if (trailing != null) ...[const Spacer(), trailing!],
      ],
    );
  }
}

/// "전체 · 고객사별 건수" 한 줄 가로 스크롤 버튼.
class ClientChipRow extends StatelessWidget {
  const ClientChipRow({
    super.key,
    required this.state,
    required this.data,
    required this.onChanged,
  });

  final CalendarState state;
  final AppData data;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(String name, String? id, String n) {
      final on = state.clientId == id;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Semantics(
          selected: on,
          button: true,
          child: Material(
            color: on ? C.navy : C.card,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () {
                state.pickChip(id);
                onChanged();
              },
              child: Pill(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text.rich(
                  TextSpan(
                    text: name,
                    children: [
                      if (n.isNotEmpty)
                        TextSpan(
                          text: ' $n',
                          style: t(
                            15,
                            weight: FontWeight.w500,
                            color: (on ? Colors.white : C.ink).withValues(
                              alpha: 0.75,
                            ),
                          ),
                        ),
                    ],
                  ),
                  style: t(
                    17,
                    weight: FontWeight.w600,
                    color: on ? Colors.white : C.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip('전체', null, ''),
          for (final (c, n) in state.chips(data)) chip(c.name, c.id, '$n'),
        ],
      ),
    );
  }
}

/// 달력 아래 기록 한 건.
class DayItem extends ConsumerWidget {
  const DayItem({
    super.key,
    required this.activity,
    required this.data,
    required this.state,
  });

  final Activity activity;
  final AppData data;
  final CalendarState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = activity;
    final project = data.project(a.projectId)?.name ?? '';
    final where = state.clientId != null
        ? project
        : '${data.client(a.clientId)?.name ?? ''} · $project';
    final base = '/clients/${a.clientId}/projects/${a.projectId}';
    return TapCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 14),
      onTap: () => context.push(base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TypeTag(a.type),
              if (state.day == null) ...[
                const SizedBox(width: 8),
                Text(
                  monthDay(a.date),
                  style: t(15, weight: FontWeight.w600, color: C.navy),
                ),
              ],
              const Spacer(),
              MoreMenu(
                label: '기록 더보기',
                onEdit: () => context.push('$base/entries/${a.id}'),
                onDelete: () => deleteActivity(context, ref, a),
              ),
            ],
          ),
          Text(where, style: t(16, color: C.muted)),
          const SizedBox(height: 4),
          Text(a.title, style: t(18, weight: FontWeight.w600)),
        ],
      ),
    );
  }
}
