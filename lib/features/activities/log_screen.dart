import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/people_text.dart';
import '../projects/client_screen.dart';

/// 프로젝트 활동기록 타임라인.
class LogScreen extends ConsumerWidget {
  const LogScreen({super.key, required this.clientId, required this.projectId});

  final String clientId;
  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final client = data.client(clientId);
    final project = data.project(projectId);
    if (client == null || project == null) return const MissingPage();
    final acts = data.activitiesOfProject(projectId);
    final base = '/clients/$clientId/projects/$projectId';

    final sub = [
      if (project.startDate != null) '${fullDate(project.startDate!)} 시작',
      '기록 ${acts.length}건',
    ].join(' · ');

    return MobilePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: client.name,
            titleStyle: t(17, color: C.muted),
            backLabel: '프로젝트 목록으로',
            onBack: () => context.go('/clients/$clientId'),
            trailing: MoreMenu(
              label: '프로젝트 더보기',
              onEdit: () => context.push('$base/edit'),
              onDelete: () => deleteProject(context, ref, project),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: [
                Text(
                  project.name,
                  style: t(26, weight: FontWeight.w700, spacing: -0.02),
                ),
                const SizedBox(height: 4),
                Text(sub, style: t(17, color: C.ink2)),
                const SizedBox(height: 14),
                if (acts.isEmpty)
                  const EmptyBox('아직 기록이 없어요.\n아래 버튼으로 첫 기록을 남겨 보세요')
                else ...[
                  Timeline(
                    activities: acts,
                    onEdit: (a) => context.push('$base/entries/${a.id}'),
                    onDelete: (a) => deleteActivity(context, ref, a),
                  ),
                  if (acts.any((a) => a.attendees.any((p) => p.staff)))
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '남색 이름은 우리 회사 직원이에요',
                        style: t(15, color: C.muted),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: '+ 오늘 기록 남기기',
            onPressed: () => context.push('$base/entries/new'),
          ),
        ],
      ),
    );
  }
}

/// 날짜 + 세로줄 + 카드 타임라인. 달이 바뀌면 남색 달 표시.
class Timeline extends StatelessWidget {
  const Timeline({
    super.key,
    required this.activities,
    required this.onEdit,
    required this.onDelete,
    this.wide = false,
  });

  /// 최신순.
  final List<Activity> activities;
  final void Function(Activity) onEdit;
  final void Function(Activity) onDelete;

  /// PC: 날짜 칸이 넓고 카드가 가로로 놓인다.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    int? month;
    for (var i = 0; i < activities.length; i++) {
      final a = activities[i];
      final m = a.date.year * 12 + a.date.month;
      if (!wide && m != month) {
        month = m;
        children.add(
          Padding(
            padding: EdgeInsets.only(bottom: 14, top: i == 0 ? 0 : 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Pill(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: C.navy,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  yearMonth(a.date),
                  style: t(16, weight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ),
          ),
        );
      }
      final isLast = i == activities.length - 1;
      final nextSameMonth =
          !isLast &&
          activities[i + 1].date.year * 12 + activities[i + 1].date.month == m;
      children.add(
        _Row(
          activity: a,
          first: i == 0,
          lineBelow: wide ? !isLast : nextSameMonth,
          wide: wide,
          onEdit: () => onEdit(a),
          onDelete: () => onDelete(a),
        ),
      );
    }
    return Column(children: children);
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.activity,
    required this.first,
    required this.lineBelow,
    required this.wide,
    required this.onEdit,
    required this.onDelete,
  });

  final Activity activity;
  final bool first;
  final bool lineBelow;
  final bool wide;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final a = activity;
    final gap = wide ? 12.0 : 14.0;
    final dotTop = wide ? 18.0 : 16.0;
    final time = a.hasTime ? shortTime(a.date) : null;

    final menu = MoreMenu(label: '기록 더보기', onEdit: onEdit, onDelete: onDelete);
    final cardDeco = BoxDecoration(
      color: first ? Colors.white : C.card,
      borderRadius: BorderRadius.circular(18),
      border: first ? Border.all(color: C.navy, width: 2) : null,
    );
    // 테두리 2px만큼 안쪽 여백을 줄여 카드 크기를 맞춘다.
    final bw = first ? 2.0 : 0.0;

    final card = wide
        ? Container(
            padding: EdgeInsets.fromLTRB(20 - bw, 14 - bw, 12 - bw, 14 - bw),
            decoration: cardDeco,
            child: Row(
              children: [
                TypeTag(a.type, minWidth: 96),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.content.trim(),
                        style: t(18, weight: FontWeight.w600, height: 1.45),
                      ),
                      const SizedBox(height: 2),
                      MetaLine(prefix: time, people: a.attendees, size: 15),
                    ],
                  ),
                ),
                menu,
              ],
            ),
          )
        : Container(
            padding: EdgeInsets.fromLTRB(16 - bw, 10 - bw, 12 - bw, 14 - bw),
            decoration: cardDeco,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [TypeTag(a.type), const Spacer(), menu]),
                const SizedBox(height: 6),
                Text(
                  a.content.trim(),
                  style: t(19, weight: FontWeight.w600, height: 1.45),
                ),
                if (time != null || a.attendees.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  MetaLine(prefix: time, people: a.attendees),
                ],
              ],
            ),
          );

    return Padding(
      padding: EdgeInsets.only(bottom: lineBelow ? gap : 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: wide ? 96 : 52,
              child: Padding(
                padding: EdgeInsets.only(
                  top: wide ? 14 : 12,
                  right: wide ? 8 : 6,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      wide ? monthDay(a.date) : '${a.date.day}',
                      style: t(
                        wide ? 20 : 22,
                        weight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                    Text(
                      wide ? '${weekdayShort(a.date)}요일' : weekdayShort(a.date),
                      style: t(15, color: C.muted),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: wide ? 32 : 28,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    top: 0,
                    bottom: lineBelow ? -gap : null,
                    height: lineBelow ? null : dotTop + 8,
                    child: Container(width: 2, color: C.rail),
                  ),
                  Positioned(
                    top: dotTop,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: first
                          ? const BoxDecoration(
                              color: C.navy,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(color: C.navySoft, spreadRadius: 4),
                              ],
                            )
                          : BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: C.navy, width: 3),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: card),
          ],
        ),
      ),
    );
  }
}

Future<void> deleteActivity(
  BuildContext context,
  WidgetRef ref,
  Activity a,
) async {
  if (!await confirmDelete(context, '이 기록을')) return;
  await ref.read(repositoryProvider).deleteActivity(a.id);
}

Future<void> deleteProject(
  BuildContext context,
  WidgetRef ref,
  Project p,
) async {
  if (!await confirmDelete(context, '${p.name}의 기록까지 모두')) return;
  await ref.read(repositoryProvider).deleteProject(p.id);
  if (context.mounted) context.go('/clients/${p.clientId}');
}
