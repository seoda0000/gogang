import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/providers.dart';
import '../../export/export_actions.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';

/// PC 머리말: 로고 | 세로줄 | 날짜·인사말, 오른쪽 버튼들.
class WebHeader extends ConsumerWidget {
  const WebHeader({super.key, this.reportClientId, this.showCalendar = true});

  /// 활동 보고서를 뽑을 고객사(지금 고른 곳).
  final String? reportClientId;
  final bool showCalendar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final now = DateTime.now();
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 16,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              button: true,
              label: '처음 화면',
              child: InkWell(
                onTap: () => context.go('/'),
                child: const GogangLogo(size: 34),
              ),
            ),
            const SizedBox(width: 18),
            Container(width: 2, height: 36, color: C.line),
            const SizedBox(width: 18),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  monthDayWeekday(now),
                  style: t(15, weight: FontWeight.w500, color: C.muted),
                ),
                Text.rich(
                  TextSpan(
                    text: '오늘도 열심히 일해볼까요, ',
                    children: [
                      TextSpan(
                        text: '${data.settings.userName}님',
                        style: t(19, weight: FontWeight.w700, color: C.navy),
                      ),
                    ],
                  ),
                  style: t(19, weight: FontWeight.w600, spacing: -0.01),
                ),
              ],
            ),
          ],
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (showCalendar)
              GreyButton(
                icon: Svgs.tileCalendar,
                label: '전체 달력',
                onPressed: () => context.go('/calendar'),
              ),
            GreyButton(
              icon: Svgs.excel,
              label: '고객목록',
              onPressed: () => exportClientList(context, data),
            ),
            if (reportClientId != null)
              GreyButton(
                icon: Svgs.pdf,
                label: '활동 보고서',
                onPressed: () => exportReport(context, data, reportClientId!),
              ),
            GreyButton(
              label: '우리 회사 설정',
              onPressed: () => context.push('/company'),
            ),
          ],
        ),
      ],
    );
  }
}
