import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../web/web_home.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (MediaQuery.sizeOf(context).width >= AppConstants.wideBreakpoint) {
      return const WebHome();
    }
    final data = ref.watch(dataProvider);
    final now = DateTime.now();
    final latest = data.latestActivity;

    return MobilePage(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: CustomScrollView(
        slivers: [
          SliverList.list(
            children: [
              const Center(child: GogangLogo()),
              const SizedBox(height: 20),
              Text(
                fullDate(now),
                style: t(20, weight: FontWeight.w500, color: C.ink2),
              ),
              const SizedBox(height: 4),
              Text(
                '오늘도 열심히 일해볼까요,\n${data.settings.userName}님',
                style: t(
                  26,
                  weight: FontWeight.w700,
                  height: 1.3,
                  spacing: -0.02,
                ),
              ),
              const SizedBox(height: 20),
              _RecordCard(onTap: () => context.push('/clients')),
              const SizedBox(height: 20),
              Row(
                children: [
                  _Tile(
                    icon: Svgs.tileClients,
                    label: '고객사',
                    onTap: () => context.push('/clients'),
                  ),
                  const SizedBox(width: 10),
                  _Tile(
                    icon: Svgs.tileCompany,
                    label: '우리 회사',
                    onTap: () => context.push('/company'),
                  ),
                  const SizedBox(width: 10),
                  _Tile(
                    icon: Svgs.tileCalendar,
                    label: '달력',
                    onTap: () => context.push('/calendar'),
                  ),
                ],
              ),
              if (latest != null) ...[
                const SizedBox(height: 20),
                TapCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                  onTap: () => context.push(
                    '/clients/${latest.clientId}/projects/${latest.projectId}',
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '최근 기록',
                              style: t(
                                16,
                                weight: FontWeight.w600,
                                color: C.muted,
                              ),
                            ),
                          ),
                          Text(
                            monthDay(latest.date),
                            style: t(16, color: C.muted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${data.client(latest.clientId)?.name ?? ''} · '
                        '${data.project(latest.projectId)?.name ?? ''}',
                        style: t(19, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          TypeTag(latest.type),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              latest.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t(17, color: C.ink2),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text(
                  'developed by MEDISTEP',
                  style: t(15, color: C.muted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: C.navy,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 190,
          child: Stack(
            children: [
              // Noto 이모지 애니메이션(CC BY 4.0) — assets/images/NOTICE.txt
              Positioned(
                right: 10,
                bottom: 8,
                child: Image.asset(
                  'assets/images/writing_hand.gif',
                  width: 116,
                  height: 116,
                  semanticLabel: '글 쓰는 손',
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '오늘 활동 기록하기',
                      style: t(
                        26,
                        weight: FontWeight.w700,
                        color: Colors.white,
                        spacing: -0.02,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '만난 분과 한 일을\n한 줄만 적어도 돼요',
                      style: t(
                        17,
                        height: 1.45,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '시작하기',
                            style: t(
                              16,
                              weight: FontWeight.w700,
                              color: C.navy,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const SvgIcon(Svgs.chevron, size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.onTap});

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: TapCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 16),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: SvgIcon(icon, size: 32),
          ),
          const SizedBox(height: 10),
          Text(label, style: t(18, weight: FontWeight.w600)),
        ],
      ),
    ),
  );
}
