import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// 고객사 목록. 화면 디자인이 나오면 채운다.
class ClientsScreen extends StatelessWidget {
  const ClientsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('고객사')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('샘플 고객사'),
            onTap: () => context.go('/clients/sample/projects'),
          ),
        ],
      ),
    );
  }
}
