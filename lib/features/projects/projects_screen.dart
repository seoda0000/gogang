import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 고객사별 프로젝트 목록. 화면 디자인이 나오면 채운다.
class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key, required this.clientId});

  final String clientId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('프로젝트')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('샘플 프로젝트'),
            onTap: () =>
                context.go('/clients/$clientId/projects/sample/activities'),
          ),
        ],
      ),
    );
  }
}
