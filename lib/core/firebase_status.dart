import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Firebase 초기화에 성공했는지 여부. main.dart에서 값을 넣어준다.
final firebaseReadyProvider = Provider<bool>((ref) => false);
