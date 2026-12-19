import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/providers.dart';
import '../../export/export_actions.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';

/// 고객사 목록.
class ClientsScreen extends ConsumerStatefulWidget {
  const ClientsScreen({super.key});

  @override
  ConsumerState<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends ConsumerState<ClientsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final q = _search.text.trim();
    final list = data.clientsByRecent
        .where((c) => q.isEmpty || c.name.contains(q))
        .toList();

    return MobilePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: '고객사',
            backLabel: '홈으로',
            onBack: () => context.go('/'),
          ),
          const SizedBox(height: 16),
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: C.card,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const SvgIcon(Svgs.search, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    style: t(18),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: '회사 이름으로 찾기',
                      hintStyle: t(18, color: C.placeholder),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: list.isEmpty
                ? Align(
                    alignment: Alignment.topCenter,
                    child: EmptyBox(
                      data.clients.isEmpty
                          ? '아직 고객사가 없어요.\n아래 "+ 고객사 추가"를 눌러 주세요'
                          : '"$q" 고객사가 없어요',
                    ),
                  )
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final c = list[i];
                      final last = data.lastActivityOf(c.id);
                      final nProjects = data.projectsOf(c.id).length;
                      final recent = i == 0 && last != null;
                      return TapCard(
                        selected: recent,
                        onTap: () => context.push('/clients/${c.id}'),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.name,
                                    style: t(20, weight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '담당자 ${c.contacts.length}명 · '
                                    '${nProjects == 0 ? '프로젝트 없음' : '프로젝트 $nProjects개'}',
                                    style: t(16, color: C.muted),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Text(
                              last == null ? '기록\n없음' : '최근\n${monthDay(last)}',
                              textAlign: TextAlign.right,
                              style: t(
                                15,
                                weight: recent
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: recent ? C.navy : C.muted,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ExportButton(
                icon: Svgs.excel,
                label: '엑셀',
                semanticLabel: '고객목록 엑셀로 받기',
                onPressed: () => exportClientList(context, data),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: '+ 고객사 추가',
                  onPressed: () => context.push('/clients/new'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
