import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/common.dart';

/// 고객사 추가·수정.
class ClientFormScreen extends ConsumerStatefulWidget {
  const ClientFormScreen({super.key, this.clientId});

  final String? clientId;

  @override
  ConsumerState<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends ConsumerState<ClientFormScreen> {
  bool _saving = false;

  late final Client? _orig = widget.clientId == null
      ? null
      : ref.read(dataProvider).client(widget.clientId!);
  late final _name = TextEditingController(text: _orig?.name);
  late final _address = TextEditingController(text: _orig?.address);
  late final _homepage = TextEditingController(text: _orig?.homepage);
  late List<Contact> _contacts = [...?_orig?.contacts];

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _homepage.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    if (_saving) return; // 두 번 눌러 두 개 생기지 않게
    _saving = true;
    final c =
        (_orig ?? Client(id: newId(), name: name, createdAt: DateTime.now()))
            .copyWith(
              name: name,
              address: _address.text.trim(),
              homepage: _homepage.text.trim(),
              contacts: _contacts,
            );
    await ref.read(repositoryProvider).saveClient(c);
    if (!mounted) return;
    if (_orig == null) {
      context.pushReplacement('/clients/${c.id}');
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSave = _name.text.trim().isNotEmpty;
    return MobilePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScreenHeader(
            title: _orig == null ? '고객사 추가' : '고객사 수정',
            backLabel: '닫기',
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: [
                const FieldLabel('회사 이름'),
                _OutlinedField(
                  controller: _name,
                  hint: '예: 태현엔지니어링',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                const FieldLabel('주소'),
                SoftField(controller: _address, hint: '(선택)'),
                const SizedBox(height: 16),
                const FieldLabel('홈페이지'),
                SoftField(
                  controller: _homepage,
                  hint: '(선택)',
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 16),
                FieldLabel(
                  '담당자 ${_contacts.length}명',
                  trailing: LinkButton(
                    '+ 담당자',
                    onTap: () async {
                      final c = await editContact(context);
                      if (c != null) {
                        setState(() => _contacts = [..._contacts, c]);
                      }
                    },
                  ),
                ),
                for (final c in _contacts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TapCard(
                      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                      onTap: () async {
                        final edited = await editContact(context, c);
                        if (edited != null) {
                          setState(
                            () => _contacts = [
                              for (final x in _contacts)
                                x.id == c.id ? edited : x,
                            ],
                          );
                        }
                      },
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.name,
                                  style: t(18, weight: FontWeight.w600),
                                ),
                                if (c.email.isNotEmpty || c.phone.isNotEmpty)
                                  Text(
                                    [
                                      c.email,
                                      c.phone,
                                    ].where((s) => s.isNotEmpty).join(' · '),
                                    style: t(15, color: C.muted),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: '${c.name} 빼기',
                            iconSize: 24,
                            onPressed: () => setState(
                              () => _contacts = _contacts
                                  .where((x) => x.id != c.id)
                                  .toList(),
                            ),
                            icon: const Icon(Icons.close, color: C.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: _orig == null ? '고객사 만들기' : '저장하기',
            onPressed: canSave ? _save : null,
          ),
        ],
      ),
    );
  }
}

/// 흰 바탕 + 남색 테두리 입력칸(필수 항목).
class _OutlinedField extends StatelessWidget {
  const _OutlinedField({required this.controller, this.hint, this.onChanged});

  final TextEditingController controller;
  final String? hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) =>
      OutlinedField(controller: controller, hint: hint, onChanged: onChanged);
}

/// 디자인의 "어떤 일인가요?" 칸: 흰 바탕, 채워지면 남색 테두리.
class OutlinedField extends StatelessWidget {
  const OutlinedField({
    super.key,
    required this.controller,
    this.hint,
    this.onChanged,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final filled = controller.text.trim().isNotEmpty;
    OutlineInputBorder b(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: 2),
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      autofocus: autofocus,
      style: t(19, weight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: t(19, weight: FontWeight.w600, color: C.placeholder),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        enabledBorder: b(filled ? C.navy : C.line),
        focusedBorder: b(C.navy),
      ),
    );
  }
}

/// 담당자 입력 창. 취소하면 null.
Future<Contact?> editContact(BuildContext context, [Contact? c]) {
  final name = TextEditingController(text: c?.name);
  final email = TextEditingController(text: c?.email);
  final phone = TextEditingController(text: c?.phone);
  return showDialog<Contact>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        c == null ? '담당자 추가' : '담당자 수정',
        style: t(20, weight: FontWeight.w700),
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FieldLabel('이름'),
            SoftField(controller: name, autofocus: c == null),
            const SizedBox(height: 12),
            const FieldLabel('이메일'),
            SoftField(
              controller: email,
              hint: '(선택)',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            const FieldLabel('전화번호'),
            SoftField(
              controller: phone,
              hint: '(선택)',
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('그만두기', style: t(17, color: C.ink2)),
        ),
        TextButton(
          onPressed: () {
            final n = name.text.trim();
            if (n.isEmpty) return;
            Navigator.pop(
              context,
              Contact(
                id: c?.id ?? newId(),
                name: n,
                email: email.text.trim(),
                phone: phone.text.trim(),
              ),
            );
          },
          child: Text(
            '저장',
            style: t(17, weight: FontWeight.w700, color: C.navy),
          ),
        ),
      ],
    ),
  );
}
