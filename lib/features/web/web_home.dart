import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import '../activities/entry_form_screen.dart';
import '../activities/log_screen.dart';
import '../projects/client_screen.dart';
import 'web_header.dart';

/// PC 웹 3단 화면: 고객사 | 고객사 정보·프로젝트 | 기록 입력·타임라인.
class WebHome extends ConsumerStatefulWidget {
  const WebHome({super.key});

  @override
  ConsumerState<WebHome> createState() => _WebHomeState();
}

class _WebHomeState extends ConsumerState<WebHome> {
  String? _clientId;
  String? _projectId;
  EntryDraft? _draft;
  String? _draftFor;

  @override
  void dispose() {
    _draft?.dispose();
    super.dispose();
  }

  EntryDraft _draftOf(AppData data, String clientId) {
    if (_draft == null || _draftFor != clientId) {
      _draft?.dispose();
      _draft = EntryDraft.from(data, clientId);
      _draftFor = clientId;
    }
    return _draft!;
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final clients = data.clientsByRecent;
    final client =
        data.client(_clientId ?? '') ??
        (clients.isEmpty ? null : clients.first);
    final projects = client == null ? <Project>[] : data.projectsOf(client.id);
    Project? project = data.project(_projectId ?? '');
    if (project == null || project.clientId != client?.id) {
      project =
          projects
              .where((p) => data.activitiesOfProject(p.id).isNotEmpty)
              .firstOrNull ??
          projects.firstOrNull;
    }

    return Scaffold(
      backgroundColor: C.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WebHeader(reportClientId: client?.id),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 260,
                  child: _clientColumn(data, clients, client),
                ),
                const SizedBox(width: 20),
                SizedBox(
                  width: 340,
                  child: client == null
                      ? const SizedBox()
                      : _clientPanel(data, client, projects, project),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: client == null
                      ? const EmptyBox('왼쪽 "+ 추가"로 첫 고객사를 만들어 주세요')
                      : project == null
                      ? const EmptyBox('프로젝트를 먼저 만들어 주세요')
                      : _main(data, client, project),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _clientColumn(AppData data, List<Client> clients, Client? sel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 0, 4),
          child: Row(
            children: [
              Expanded(
                child: Text('고객사', style: t(21, weight: FontWeight.w700)),
              ),
              LinkButton('+ 추가', onTap: () => context.push('/clients/new')),
            ],
          ),
        ),
        for (final c in clients) ...[
          Material(
            color: c.id == sel?.id ? C.navy : C.card,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() {
                _clientId = c.id;
                _projectId = null;
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.name,
                      style: t(
                        18,
                        weight: c.id == sel?.id
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: c.id == sel?.id ? Colors.white : C.ink,
                      ),
                    ),
                    Text(
                      switch (data.lastActivityOf(c.id)) {
                        final d? => '최근 ${monthDay(d)}',
                        null => '기록 없음',
                      },
                      style: t(
                        15,
                        color: c.id == sel?.id
                            ? Colors.white.withValues(alpha: 0.9)
                            : C.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _clientPanel(
    AppData data,
    Client c,
    List<Project> projects,
    Project? sel,
  ) {
    final info = [c.address, c.homepage].where((s) => s.isNotEmpty).join(' · ');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name, style: t(24, weight: FontWeight.w700)),
                    if (info.isNotEmpty)
                      Text(info, style: t(16, color: C.ink2)),
                  ],
                ),
              ),
              MoreMenu(
                label: '고객사 더보기',
                onEdit: () => context.push('/clients/${c.id}/edit'),
                onDelete: () => deleteClient(context, ref, c),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClientInfoCard(client: c, compact: true),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text('프로젝트', style: t(17, weight: FontWeight.w700)),
              ),
              LinkButton(
                '+ 프로젝트',
                size: 15,
                onTap: () => context.push('/clients/${c.id}/projects/new'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (projects.isEmpty) const EmptyBox('아직 프로젝트가 없어요'),
          for (final p in projects) ...[
            ProjectTile(
              project: p,
              compact: true,
              count: data.activitiesOfProject(p.id).length,
              selected: p.id == sel?.id,
              onTap: () => setState(() => _projectId = p.id),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _main(AppData data, Client c, Project p) {
    final acts = data.activitiesOfProject(p.id);
    final draft = _draftOf(data, c.id);
    final status = p.endDate != null
        ? '끝남'
        : (p.startDate == null ? '시작일 미정' : '진행 중');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.name, style: t(16, color: C.muted)),
                  Text(
                    p.name,
                    style: t(30, weight: FontWeight.w700, spacing: -0.02),
                  ),
                ],
              ),
            ),
            Text('기록 ${acts.length}건 · $status', style: t(17, color: C.ink2)),
            const SizedBox(width: 12),
            MoreMenu(
              label: '프로젝트 더보기',
              onEdit: () =>
                  context.push('/clients/${c.id}/projects/${p.id}/edit'),
              onDelete: () => deleteProject(context, ref, p),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _InlineEntry(
          draft: draft,
          people: data.peopleFor(c.id),
          onSave: () async {
            final a = draft.build(c.id, p.id);
            if (a == null) return;
            await ref.read(repositoryProvider).saveActivity(a);
            draft.reset();
            if (mounted) toast(context, '저장했어요');
          },
        ),
        const SizedBox(height: 14),
        if (acts.isEmpty)
          const EmptyBox('아직 기록이 없어요')
        else
          Timeline(
            wide: true,
            activities: acts,
            onEdit: (a) => context.push(
              '/clients/${c.id}/projects/${p.id}/entries/${a.id}',
            ),
            onDelete: (a) => deleteActivity(context, ref, a),
          ),
      ],
    );
  }
}

class _InlineEntry extends StatelessWidget {
  const _InlineEntry({
    required this.draft,
    required this.people,
    required this.onSave,
  });

  final EntryDraft draft;
  final List<Person> people;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: C.navySoft, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text('오늘 기록', style: t(17, weight: FontWeight.w700)),
                ),
                _Pill(
                  text: monthDay(draft.when),
                  onTap: () => pickWhenDate(context, draft),
                ),
                _Pill(
                  text: shortTime(draft.when),
                  onTap: () => pickWhenTime(context, draft),
                ),
                const SizedBox(width: 4),
                TypeChips(draft: draft, height: 40, fontSize: 16),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 9, right: 12),
                  child: Text('함께한 사람', style: t(16, color: C.muted)),
                ),
                Expanded(
                  child: PeopleChips(
                    draft: draft,
                    people: people,
                    height: 40,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SoftField(
              controller: draft.text,
              hint: '무엇을 했는지 편하게 적어 주세요 (최대 1,000자)',
              maxLines: 6,
              minLines: 3,
              fontSize: 17,
              maxLength: AppConstants.activityContentMaxLength,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${thousands(draft.count)} / 1,000자 · 남색 이름은 우리 직원',
                    style: t(15, color: C.muted),
                  ),
                ),
                PrimaryButton(
                  label: '저장하기',
                  height: 52,
                  fontSize: 18,
                  onPressed: draft.canSave ? onSave : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: C.card,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Pill(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Text(text, style: t(16)),
      ),
    ),
  );
}
