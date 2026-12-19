import 'package:material_ui/material_ui.dart';

/// 프로젝트별 활동기록. 화면 디자인이 나오면 채운다.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({
    super.key,
    required this.clientId,
    required this.projectId,
  });

  final String clientId;
  final String projectId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('활동기록')),
      body: const Center(child: Text('활동기록이 없습니다')),
    );
  }
}
