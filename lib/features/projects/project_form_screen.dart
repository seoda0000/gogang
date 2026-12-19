import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';
import '../../widgets/icons.dart';
import '../clients/client_form_screen.dart';

Future<DateTime?> pickDay(BuildContext context, DateTime initial) =>
    showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: const Locale('ko', 'KR'),
    );

/// 프로젝트 추가·수정.
class ProjectFormScreen extends ConsumerStatefulWidget {
  const ProjectFormScreen({super.key, required this.clientId, this.projectId});

  final String clientId;
  final String? projectId;

  @override
  ConsumerState<ProjectFormScreen> createState() => _ProjectFormScreenState();
}

class _ProjectFormScreenState extends ConsumerState<ProjectFormScreen> {
  bool _saving = false;

  late final Project? _orig = widget.projectId == null
      ? null
      : ref.read(dataProvider).project(widget.projectId!);
  late final _name = TextEditingController(text: _orig?.name);
  late final _memo = TextEditingController(text: _orig?.memo);
  late DateTime _start = _orig?.startDate ?? DateTime.now();
  late bool _tbd = _orig != null && _orig.startDate == null;
  late DateTime? _end = _orig?.endDate;
  late Set<Person> _owners = {...?_orig?.owners};

  @override
  void dispose() {
    _name.dispose();
    _memo.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    if (_saving) return; // 두 번 눌러 두 개 생기지 않게
    _saving = true;
    final base =
        _orig ??
        Project(
          id: newId(),
          clientId: widget.clientId,
          name: name,
          createdAt: DateTime.now(),
        );
    final p = base.copyWith(
      name: name,
      startDate: () => _tbd ? null : DateUtils.dateOnly(_start),
      endDate: () => _tbd ? null : _end,
      owners: _owners.toList(),
      memo: _memo.text.trim(),
    );
    await ref.read(repositoryProvider).saveProject(p);
    if (!mounted) return;
    if (_orig == null) {
      context.pushReplacement('/clients/${widget.clientId}/projects/${p.id}');
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final client = data.client(widget.clientId);
    final people = data.peopleFor(widget.clientId);
    final name = _name.text.trim();

    return MobilePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: _orig == null ? '프로젝트 추가' : '프로젝트 수정',
            subtitle: client?.name,
            backLabel: '닫기',
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: [
                const FieldLabel('어떤 일인가요?'),
                OutlinedField(
                  controller: _name,
                  hint: '프로젝트 이름',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                Text('눌러서 바로 넣기', style: t(15, color: C.muted)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in projectPresets)
                      ToggleChip(
                        label: p,
                        selected: name == p,
                        height: 42,
                        weight: FontWeight.w500,
                        onTap: () => setState(() => _name.text = p),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const FieldLabel('언제 시작하나요?'),
                Row(
                  children: [
                    Expanded(
                      child: _DateBox(
                        text: fullDate(_start),
                        dim: _tbd,
                        onTap: () async {
                          final d = await pickDay(context, _start);
                          if (d != null) {
                            setState(() => (_start = d, _tbd = false));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    ToggleChip(
                      label: '아직 미정',
                      selected: _tbd,
                      onColor: C.navy,
                      height: 56,
                      onTap: () => setState(() => _tbd = !_tbd),
                    ),
                  ],
                ),
                if (_orig != null && !_tbd) ...[
                  const SizedBox(height: 16),
                  const FieldLabel('끝났나요?'),
                  Row(
                    children: [
                      Expanded(
                        child: _DateBox(
                          text: _end == null ? '끝난 날 고르기' : fullDate(_end!),
                          dim: _end == null,
                          onTap: () async {
                            final d = await pickDay(
                              context,
                              _end ?? DateTime.now(),
                            );
                            if (d != null) setState(() => _end = d);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      ToggleChip(
                        label: '진행 중',
                        selected: _end == null,
                        onColor: C.navy,
                        height: 56,
                        onTap: () => setState(() => _end = null),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                const FieldLabel('누가 맡나요?'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in people)
                      ToggleChip.person(
                        name: p.name,
                        staff: p.staff,
                        selected: _owners.contains(p),
                        onTap: () => setState(
                          () => _owners = _owners.contains(p)
                              ? ({..._owners}..remove(p))
                              : {..._owners, p},
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '남색은 우리 회사 직원, 검정은 고객사 담당자예요',
                  style: t(15, color: C.muted),
                ),
                const SizedBox(height: 16),
                const FieldLabel('메모'),
                SoftField(
                  controller: _memo,
                  hint: '(선택) 계약 내용, 마감일 같은 것',
                  maxLines: 5,
                  minLines: 3,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: _orig == null ? '프로젝트 만들기' : '저장하기',
            onPressed: name.isEmpty ? null : _save,
          ),
        ],
      ),
    );
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox({required this.text, required this.dim, required this.onTap});

  final String text;
  final bool dim;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: dim ? C.card : C.navy, width: 2),
    );
    return Material(
      color: dim ? C.card : Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                SvgIcon(
                  Svgs.calendarLine,
                  size: 24,
                  color: dim ? C.disabled : C.ink,
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t(
                      18,
                      weight: FontWeight.w600,
                      color: dim ? C.disabled : C.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
