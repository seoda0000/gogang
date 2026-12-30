import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../calls/call_logger.dart';

import '../../core/firebase_status.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../export/export_actions.dart';
import '../../widgets/common.dart';
import '../activities/entry_form_screen.dart';

/// 우리 회사: 회사 이름, 내 이름, 직원, 백업.
class CompanyScreen extends ConsumerStatefulWidget {
  const CompanyScreen({super.key});

  @override
  ConsumerState<CompanyScreen> createState() => _CompanyScreenState();
}

class _CompanyScreenState extends ConsumerState<CompanyScreen> {
  late final CompanySettings _orig = ref.read(dataProvider).settings;
  late final _company = TextEditingController(text: _orig.companyName);
  late final _user = TextEditingController(text: _orig.userName);
  late List<String> _staff = [..._orig.staff];

  @override
  void dispose() {
    _company.dispose();
    _user.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref
        .read(repositoryProvider)
        .saveSettings(
          CompanySettings(
            companyName: _company.text.trim().isEmpty
                ? _orig.companyName
                : _company.text.trim(),
            userName: _user.text.trim().isEmpty
                ? _orig.userName
                : _user.text.trim(),
            staff: _staff,
          ),
        );
    if (mounted) toast(context, '저장했어요');
  }

  Future<void> _restore() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (files.isEmpty) return;
    final AppData backup;
    try {
      backup = parseBackup(await files.first.readAsBytes());
    } catch (e) {
      if (mounted) toast(context, '백업 파일을 읽지 못했어요');
      return;
    }
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('백업으로 되돌릴까요?', style: t(20, weight: FontWeight.w700)),
        content: Text(
          '고객사 ${backup.clients.length}곳, 프로젝트 ${backup.projects.length}개, '
          '기록 ${backup.activities.length}건으로 바뀌어요.\n'
          '지금 있는 내용은 지워져요. 먼저 "백업 파일 내려받기"로 지금 것을 받아 두세요.',
          style: t(17, color: C.ink2, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('그만두기', style: t(17, color: C.ink2)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              '되돌리기',
              style: t(17, weight: FontWeight.w700, color: C.navy),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(repositoryProvider).replaceAll(backup);
    } catch (e) {
      if (mounted) toast(context, '되돌리지 못했어요. 인터넷 연결을 확인하고 다시 해 주세요');
      return;
    }
    if (mounted) toast(context, '백업으로 되돌렸어요');
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final firebase = ref.watch(firebaseReadyProvider);
    final user = ref.watch(authUserProvider).value;

    return MobilePage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ScreenHeader(title: '우리 회사'),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: [
                const FieldLabel('회사 이름'),
                SoftField(controller: _company),
                const SizedBox(height: 16),
                const FieldLabel('내 이름'),
                SoftField(controller: _user, hint: '인사말에 나와요'),
                const SizedBox(height: 16),
                FieldLabel(
                  '직원 ${_staff.length}명',
                  trailing: LinkButton(
                    '+ 직원',
                    onTap: () async {
                      final n = await askName(context, title: '직원 이름');
                      if (n != null && !_staff.contains(n)) {
                        setState(() => _staff = [..._staff, n]);
                      }
                    },
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in _staff)
                      InputChip(
                        label: Text(
                          s,
                          style: t(17, weight: FontWeight.w600, color: C.navy),
                        ),
                        backgroundColor: Colors.white,
                        shape: const StadiumBorder(
                          side: BorderSide(color: C.navy, width: 2),
                        ),
                        deleteIconColor: C.navy,
                        deleteButtonTooltipMessage: '$s 빼기',
                        onDeleted: () => setState(
                          () => _staff = _staff.where((x) => x != s).toList(),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('기록할 때 남색으로 나와요', style: t(15, color: C.muted)),
                const SizedBox(height: 16),
                PrimaryButton(label: '저장하기', onPressed: _save),
                if (ref.watch(callBridgeProvider).supported) ...[
                  const SizedBox(height: 32),
                  Text('통화 자동 기록', style: t(20, weight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    '고객과 통화하면 휴대폰이 요약해서 "전화" 기록으로 남겨요.',
                    style: t(16, color: C.muted),
                  ),
                  const SizedBox(height: 12),
                  TapCard(
                    onTap: () => context.push('/calls'),
                    child: Text(
                      '통화 자동 기록 설정',
                      style: t(18, weight: FontWeight.w700, color: C.navy),
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                Text('백업', style: t(20, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  '고객사·프로젝트·기록 전체를 파일 하나로 받아 둘 수 있어요.',
                  style: t(16, color: C.muted),
                ),
                const SizedBox(height: 12),
                TapCard(
                  onTap: () => exportBackup(context, data),
                  child: Text(
                    '백업 파일 내려받기',
                    style: t(18, weight: FontWeight.w700, color: C.navy),
                  ),
                ),
                const SizedBox(height: 8),
                TapCard(
                  onTap: _restore,
                  child: Text(
                    '백업 파일로 되돌리기',
                    style: t(18, weight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '지금: 고객사 ${data.clients.length}곳 · 프로젝트 ${data.projects.length}개 · '
                  '기록 ${thousands(data.activities.length)}건',
                  style: t(15, color: C.muted),
                ),
                if (firebase && user != null) ...[
                  const SizedBox(height: 32),
                  Text(
                    '로그인: ${user.email ?? ''}',
                    style: t(16, color: C.muted),
                  ),
                  const SizedBox(height: 8),
                  TapCard(
                    onTap: () => FirebaseAuth.instance.signOut(),
                    child: Text('로그아웃', style: t(18, weight: FontWeight.w600)),
                  ),
                ],
                if (!firebase) ...[
                  const SizedBox(height: 24),
                  Text(
                    '지금은 이 기기에만 저장돼요(서버 연결 전).',
                    style: t(15, color: C.muted),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
