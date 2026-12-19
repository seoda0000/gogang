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
import '../projects/client_screen.dart';
import '../projects/project_form_screen.dart';

/// 활동 기록하기(새로 쓰기·수정).
class EntryFormScreen extends ConsumerStatefulWidget {
  const EntryFormScreen({
    super.key,
    required this.clientId,
    required this.projectId,
    this.activityId,
  });

  final String clientId;
  final String projectId;
  final String? activityId;

  @override
  ConsumerState<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends ConsumerState<EntryFormScreen> {
  bool _saving = false;

  late final EntryDraft _draft = EntryDraft.from(
    ref.read(dataProvider),
    widget.clientId,
    widget.activityId == null
        ? null
        : ref.read(dataProvider).activity(widget.activityId!),
  );

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final a = _draft.build(widget.clientId, widget.projectId);
    if (a == null) return;
    if (_saving) return; // 두 번 눌러 두 개 생기지 않게
    _saving = true;
    await ref.read(repositoryProvider).saveActivity(a);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final client = data.client(widget.clientId);
    final project = data.project(widget.projectId);
    if (client == null || project == null) return const MissingPage();

    return MobilePage(
      child: ListenableBuilder(
        listenable: _draft,
        builder: (context, _) {
          final d = _draft;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(
                title: d.isEdit ? '기록 고치기' : '활동 기록하기',
                subtitle: '${client.name} · ${project.name}',
                backLabel: '닫기',
              ),
              const SizedBox(height: 14),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverList.list(
                      children: [
                        _DateTimeCard(draft: d),
                        const SizedBox(height: 14),
                        const FieldLabel('어떻게 만났나요?'),
                        TypeChips(draft: d),
                        const SizedBox(height: 14),
                        const FieldLabel('누구와 함께했나요?'),
                        PeopleChips(
                          draft: d,
                          people: data.peopleFor(widget.clientId),
                        ),
                        const SizedBox(height: 14),
                        FieldLabel(
                          '무엇을 했나요?',
                          trailing: Text(
                            '${thousands(d.count)} / 1,000자',
                            style: t(15, color: d.tooLong ? C.navy : C.muted),
                          ),
                        ),
                      ],
                    ),
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 140),
                        child: SoftField(
                          controller: d.text,
                          hint: '편하게 적어 주세요',
                          expands: true,
                          maxLength: AppConstants.activityContentMaxLength,
                          semanticLabel: '활동 내용',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              PrimaryButton(label: '저장하기', onPressed: d.canSave ? _save : null),
            ],
          );
        },
      ),
    );
  }
}

/// 기록 입력 상태. 앱 화면과 PC 3단 화면이 같이 쓴다.
class EntryDraft extends ChangeNotifier {
  EntryDraft._(this._orig, this.when, this.type, this.people, String content)
    : text = TextEditingController(text: content) {
    text.addListener(notifyListeners);
  }

  factory EntryDraft.from(AppData data, String clientId, [Activity? a]) {
    if (a != null) {
      return EntryDraft._(a, a.date, a.type, {...a.attendees}, a.content);
    }
    final now = DateTime.now();
    return EntryDraft._(
      null,
      DateTime(now.year, now.month, now.day, now.hour, now.minute),
      activityTypes.first,
      {},
      '',
    );
  }

  final Activity? _orig;
  DateTime when;
  String type;
  Set<Person> people;

  /// "+ 직접 입력"으로 넣은 사람.
  final List<Person> extra = [];
  final TextEditingController text;

  bool get isEdit => _orig != null;
  int get count => text.text.characters.length;
  bool get tooLong => count > AppConstants.activityContentMaxLength;
  bool get canSave => text.text.trim().isNotEmpty && !tooLong;

  void setWhen(DateTime d) {
    when = d;
    notifyListeners();
  }

  void setType(String t) {
    type = t;
    notifyListeners();
  }

  void toggle(Person p) {
    people = people.contains(p) ? ({...people}..remove(p)) : {...people, p};
    notifyListeners();
  }

  void addExtra(String name) {
    final p = Person(name);
    if (!extra.contains(p)) extra.add(p);
    people = {...people, p};
    notifyListeners();
  }

  /// 새로 쓰기 후 비운다(PC 화면용).
  void reset() {
    final now = DateTime.now();
    when = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    people = {};
    extra.clear();
    text.clear();
    notifyListeners();
  }

  Activity? build(String clientId, String projectId) {
    if (!canSave) return null;
    return Activity(
      id: _orig?.id ?? newId(),
      clientId: clientId,
      projectId: projectId,
      date: when,
      hasTime: true,
      type: type,
      attendees: people.toList(),
      content: text.text.trim(),
    );
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }
}

class TypeChips extends StatelessWidget {
  const TypeChips({
    super.key,
    required this.draft,
    this.height = 46,
    this.fontSize = 17,
  });

  final EntryDraft draft;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final ty in activityTypes)
        ToggleChip(
          label: ty,
          selected: draft.type == ty,
          height: height,
          fontSize: fontSize,
          onTap: () => draft.setType(ty),
        ),
    ],
  );
}

class PeopleChips extends StatelessWidget {
  const PeopleChips({
    super.key,
    required this.draft,
    required this.people,
    this.height = 46,
    this.fontSize = 17,
  });

  final EntryDraft draft;
  final List<Person> people;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final all = [
      ...people,
      ...draft.extra.where((p) => !people.contains(p)),
      // 수정할 때, 지금은 목록에 없는 사람도 보여준다.
      ...draft.people.where(
        (p) => !people.contains(p) && !draft.extra.contains(p),
      ),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final p in all)
          ToggleChip.person(
            name: p.name,
            staff: p.staff,
            selected: draft.people.contains(p),
            height: height,
            fontSize: fontSize,
            onTap: () => draft.toggle(p),
          ),
        DashedChip(
          label: '+ 직접 입력',
          height: height,
          onTap: () async {
            final name = await askName(context);
            if (name != null) draft.addExtra(name);
          },
        ),
      ],
    );
  }
}

Future<String?> askName(BuildContext context, {String title = '함께한 분 이름'}) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title, style: t(20, weight: FontWeight.w700)),
      content: SizedBox(
        width: 360,
        child: SoftField(controller: c, autofocus: true, hint: '이름'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('그만두기', style: t(17, color: C.ink2)),
        ),
        TextButton(
          onPressed: () {
            final n = c.text.trim();
            Navigator.pop(context, n.isEmpty ? null : n);
          },
          child: Text(
            '넣기',
            style: t(17, weight: FontWeight.w700, color: C.navy),
          ),
        ),
      ],
    ),
  );
}

Future<void> pickWhenDate(BuildContext context, EntryDraft d) async {
  final day = await pickDay(context, d.when);
  if (day == null) return;
  d.setWhen(DateTime(day.year, day.month, day.day, d.when.hour, d.when.minute));
}

Future<void> pickWhenTime(BuildContext context, EntryDraft d) async {
  final tm = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(d.when),
  );
  if (tm == null) return;
  d.setWhen(
    DateTime(d.when.year, d.when.month, d.when.day, tm.hour, tm.minute),
  );
}

class _DateTimeCard extends StatelessWidget {
  const _DateTimeCard({required this.draft});

  final EntryDraft draft;

  @override
  Widget build(BuildContext context) {
    Widget row(String icon, String text, VoidCallback onTap) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            children: [
              SvgIcon(icon, size: 26),
              const SizedBox(width: 14),
              Text(text, style: t(19, weight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
    return Material(
      color: C.card,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          row(
            Svgs.calendarLine,
            fullDate(draft.when),
            () => pickWhenDate(context, draft),
          ),
          Container(
            height: 1,
            color: C.line,
            margin: const EdgeInsets.symmetric(horizontal: 18),
          ),
          row(
            Svgs.clock,
            longTime(draft.when),
            () => pickWhenTime(context, draft),
          ),
        ],
      ),
    );
  }
}
