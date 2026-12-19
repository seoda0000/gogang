import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../export/export_actions.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../clients/client_form_screen.dart';

/// 고객사 상세: 주소·담당자 + 프로젝트 목록.
class ClientScreen extends ConsumerWidget {
  const ClientScreen({super.key, required this.clientId});

  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final client = data.client(clientId);
    if (client == null) return const MissingPage();
    final projects = data.projectsOf(clientId);

    return MobilePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: client.name,
            backLabel: '고객사 목록으로',
            onBack: () => context.go('/clients'),
            trailing: MoreMenu(
              label: '고객사 더보기',
              onEdit: () => context.push('/clients/$clientId/edit'),
              onDelete: () => deleteClient(context, ref, client),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: [
                ClientInfoCard(client: client),
                const SizedBox(height: 20),
                Text('프로젝트', style: t(20, weight: FontWeight.w700)),
                const SizedBox(height: 12),
                if (projects.isEmpty) const EmptyBox('아직 프로젝트가 없어요'),
                for (final (i, p) in projects.indexed) ...[
                  if (i > 0) const SizedBox(height: 10),
                  ProjectTile(
                    project: p,
                    count: data.activitiesOfProject(p.id).length,
                    onTap: () =>
                        context.push('/clients/$clientId/projects/${p.id}'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ExportButton(
                icon: Svgs.pdf,
                label: '보고서',
                semanticLabel: '활동 보고서 받기',
                onPressed: () => exportReport(context, data, clientId),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: '+ 프로젝트 추가',
                  onPressed: () =>
                      context.push('/clients/$clientId/projects/new'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 주소·홈페이지·담당자 칩.
class ClientInfoCard extends ConsumerWidget {
  const ClientInfoCard({super.key, required this.client, this.compact = false});

  final Client client;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = [client.address, client.homepage].where((s) => s.isNotEmpty);
    final chips = Wrap(
      spacing: compact ? 6 : 8,
      runSpacing: compact ? 6 : 8,
      children: [
        for (final c in client.contacts)
          Material(
            color: Colors.white,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => _editContact(context, ref, c),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 12 : 14,
                  vertical: compact ? 6 : 8,
                ),
                child: Text(c.name, style: t(compact ? 16 : 17)),
              ),
            ),
          ),
      ],
    );
    final header = Row(
      children: [
        Expanded(
          child: Text(
            '담당자 ${client.contacts.length}명',
            style: t(17, weight: FontWeight.w700),
          ),
        ),
        LinkButton(
          '+ 담당자',
          size: compact ? 15 : 16,
          onTap: () async {
            final c = await editContact(context);
            if (c == null) return;
            await ref
                .read(repositoryProvider)
                .saveClient(client.copyWith(contacts: [...client.contacts, c]));
          },
        ),
      ],
    );
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [header, const SizedBox(height: 4), chips],
      );
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final s in info) Text(s, style: t(16, color: C.ink2)),
          if (info.isNotEmpty) const SizedBox(height: 8),
          header,
          const SizedBox(height: 4),
          chips,
        ],
      ),
    );
  }

  Future<void> _editContact(
    BuildContext context,
    WidgetRef ref,
    Contact c,
  ) async {
    final edited = await editContact(context, c);
    if (edited == null) return;
    await ref
        .read(repositoryProvider)
        .saveClient(
          client.copyWith(
            contacts: [
              for (final x in client.contacts) x.id == c.id ? edited : x,
            ],
          ),
        );
  }
}

String projectStatus(Project p) {
  if (p.startDate == null) return '시작일 미정';
  if (p.endDate != null) {
    return '${fullDate(p.startDate!)} ~ ${monthDay(p.endDate!)} · 끝남';
  }
  return '${fullDate(p.startDate!)}부터 · 진행 중';
}

class ProjectTile extends StatelessWidget {
  const ProjectTile({
    super.key,
    required this.project,
    required this.count,
    required this.onTap,
    this.selected,
    this.compact = false,
  });

  final Project project;
  final int count;
  final VoidCallback onTap;
  final bool? selected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final on = selected ?? count > 0;
    return TapCard(
      selected: on,
      color: compact && !on ? Colors.white : null,
      radius: compact ? 16 : 20,
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 14)
          : const EdgeInsets.all(18),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  project.name,
                  style: t(
                    compact ? 18 : 20,
                    weight: on || !compact ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  projectStatus(project),
                  style: t(compact ? 15 : 16, color: C.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            constraints: const BoxConstraints(minWidth: 52),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: on ? C.navy : Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$count건',
              textAlign: TextAlign.center,
              style: t(
                compact ? 15 : 16,
                weight: FontWeight.w700,
                color: on ? Colors.white : C.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> deleteClient(BuildContext context, WidgetRef ref, Client c) async {
  if (!await confirmDelete(context, '${c.name}의 프로젝트와 기록까지 모두')) return;
  await ref.read(repositoryProvider).deleteClient(c.id);
  if (context.mounted) context.go('/clients');
}

/// 지워졌거나 없는 항목을 열었을 때.
class MissingPage extends StatelessWidget {
  const MissingPage({super.key});

  @override
  Widget build(BuildContext context) => MobilePage(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScreenHeader(title: '', onBack: () => context.go('/')),
        const SizedBox(height: 24),
        const EmptyBox('찾을 수 없어요. 지워졌을 수 있어요'),
      ],
    ),
  );
}
