import 'dart:math';

/// 짧은 고유 id. Firestore 문서 id로도 쓴다.
String newId() {
  final r = Random();
  final t = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final s = List.generate(6, (_) => r.nextInt(36).toRadixString(36)).join();
  return '$t$s';
}

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);
String? _dateStr(DateTime? d) => d?.toIso8601String();

/// 활동 유형. 디자인 순서 그대로.
const activityTypes = ['대면회의', '비대면 회의', '이메일', '카톡', '전화'];

/// 자주 쓰는 프로젝트 이름.
const projectPresets = ['FDA 허가지원', '식약처 허가지원', '임상시험 지원', '품질 컨설팅', '교육'];

/// 우리 회사 정보와 사용자 이름.
class CompanySettings {
  const CompanySettings({
    required this.companyName,
    required this.userName,
    required this.staff,
  });

  /// 처음 설치했을 때 기본값.
  static const initial = CompanySettings(
    companyName: '메디스텝',
    userName: '서다경',
    staff: ['서다경'],
  );

  final String companyName;

  /// 인사말에 쓰는 이름.
  final String userName;

  /// 우리 회사 직원 이름.
  final List<String> staff;

  CompanySettings copyWith({
    String? companyName,
    String? userName,
    List<String>? staff,
  }) => CompanySettings(
    companyName: companyName ?? this.companyName,
    userName: userName ?? this.userName,
    staff: staff ?? this.staff,
  );

  Map<String, Object?> toJson() => {
    'companyName': companyName,
    'userName': userName,
    'staff': staff,
  };

  factory CompanySettings.fromJson(Map<String, Object?> j) => CompanySettings(
    companyName: j['companyName'] as String? ?? initial.companyName,
    userName: j['userName'] as String? ?? initial.userName,
    staff: (j['staff'] as List?)?.cast<String>() ?? initial.staff,
  );
}

/// 고객사 담당자.
class Contact {
  const Contact({
    required this.id,
    required this.name,
    this.email = '',
    this.phone = '',
  });

  final String id;
  final String name;
  final String email;
  final String phone;

  Contact copyWith({String? name, String? email, String? phone}) => Contact(
    id: id,
    name: name ?? this.name,
    email: email ?? this.email,
    phone: phone ?? this.phone,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
  };

  factory Contact.fromJson(Map<String, Object?> j) => Contact(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    email: j['email'] as String? ?? '',
    phone: j['phone'] as String? ?? '',
  );
}

class Client {
  const Client({
    required this.id,
    required this.name,
    this.address = '',
    this.homepage = '',
    this.contacts = const [],
    required this.createdAt,
  });

  final String id;
  final String name;
  final String address;
  final String homepage;
  final List<Contact> contacts;
  final DateTime createdAt;

  Client copyWith({
    String? name,
    String? address,
    String? homepage,
    List<Contact>? contacts,
  }) => Client(
    id: id,
    name: name ?? this.name,
    address: address ?? this.address,
    homepage: homepage ?? this.homepage,
    contacts: contacts ?? this.contacts,
    createdAt: createdAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'homepage': homepage,
    'contacts': contacts.map((c) => c.toJson()).toList(),
    'createdAt': _dateStr(createdAt),
  };

  factory Client.fromJson(Map<String, Object?> j) => Client(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    address: j['address'] as String? ?? '',
    homepage: j['homepage'] as String? ?? '',
    contacts: ((j['contacts'] as List?) ?? const [])
        .map((e) => Contact.fromJson((e as Map).cast<String, Object?>()))
        .toList(),
    createdAt: _date(j['createdAt']) ?? DateTime(2000),
  );
}

/// 참석자·담당자. [staff]가 true면 우리 회사 직원.
class Person {
  const Person(this.name, {this.staff = false});

  final String name;
  final bool staff;

  @override
  bool operator ==(Object other) =>
      other is Person && other.name == name && other.staff == staff;

  @override
  int get hashCode => Object.hash(name, staff);

  Map<String, Object?> toJson() => {'name': name, 'staff': staff};

  factory Person.fromJson(Map<String, Object?> j) =>
      Person(j['name'] as String? ?? '', staff: j['staff'] as bool? ?? false);
}

class Project {
  const Project({
    required this.id,
    required this.clientId,
    required this.name,
    this.startDate,
    this.endDate,
    this.owners = const [],
    this.memo = '',
    required this.createdAt,
  });

  final String id;
  final String clientId;
  final String name;

  /// null이면 "아직 미정".
  final DateTime? startDate;

  /// null이면 진행 중.
  final DateTime? endDate;

  /// 맡은 사람.
  final List<Person> owners;
  final String memo;
  final DateTime createdAt;

  Project copyWith({
    String? name,
    DateTime? Function()? startDate,
    DateTime? Function()? endDate,
    List<Person>? owners,
    String? memo,
  }) => Project(
    id: id,
    clientId: clientId,
    name: name ?? this.name,
    startDate: startDate != null ? startDate() : this.startDate,
    endDate: endDate != null ? endDate() : this.endDate,
    owners: owners ?? this.owners,
    memo: memo ?? this.memo,
    createdAt: createdAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'clientId': clientId,
    'name': name,
    'startDate': _dateStr(startDate),
    'endDate': _dateStr(endDate),
    'owners': owners.map((p) => p.toJson()).toList(),
    'memo': memo,
    'createdAt': _dateStr(createdAt),
  };

  factory Project.fromJson(Map<String, Object?> j) => Project(
    id: j['id'] as String,
    clientId: j['clientId'] as String,
    name: j['name'] as String? ?? '',
    startDate: _date(j['startDate']),
    endDate: _date(j['endDate']),
    owners: ((j['owners'] as List?) ?? const [])
        .map((e) => Person.fromJson((e as Map).cast<String, Object?>()))
        .toList(),
    memo: j['memo'] as String? ?? '',
    createdAt: _date(j['createdAt']) ?? DateTime(2000),
  );
}

class Activity {
  const Activity({
    required this.id,
    required this.clientId,
    required this.projectId,
    required this.date,
    this.hasTime = true,
    required this.type,
    this.attendees = const [],
    required this.content,
  });

  final String id;
  final String clientId;
  final String projectId;

  /// 날짜(와 시간). [hasTime]이 false면 시간은 무시.
  final DateTime date;
  final bool hasTime;
  final String type;
  final List<Person> attendees;

  /// 최대 1,000자.
  final String content;

  /// 목록에 보여줄 첫 줄.
  String get title {
    final t = content.trim();
    final i = t.indexOf('\n');
    return i < 0 ? t : t.substring(0, i).trim();
  }

  /// 첫 줄을 뺀 나머지.
  String get body {
    final t = content.trim();
    final i = t.indexOf('\n');
    return i < 0 ? '' : t.substring(i + 1).trim();
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'clientId': clientId,
    'projectId': projectId,
    'date': _dateStr(date),
    'hasTime': hasTime,
    'type': type,
    'attendees': attendees.map((p) => p.toJson()).toList(),
    'content': content,
  };

  factory Activity.fromJson(Map<String, Object?> j) => Activity(
    id: j['id'] as String,
    clientId: j['clientId'] as String,
    projectId: j['projectId'] as String,
    date: _date(j['date']) ?? DateTime(2000),
    hasTime: j['hasTime'] as bool? ?? true,
    type: j['type'] as String? ?? '',
    attendees: ((j['attendees'] as List?) ?? const [])
        .map((e) => Person.fromJson((e as Map).cast<String, Object?>()))
        .toList(),
    content: j['content'] as String? ?? '',
  );
}

/// 앱 전체 데이터. 사용자 1~2명 규모라 한 번에 들고 있는다.
class AppData {
  const AppData({
    required this.settings,
    required this.clients,
    required this.projects,
    required this.activities,
  });

  static const empty = AppData(
    settings: CompanySettings.initial,
    clients: [],
    projects: [],
    activities: [],
  );

  final CompanySettings settings;
  final List<Client> clients;
  final List<Project> projects;
  final List<Activity> activities;

  /// 백업 파일·기기 저장에 쓰는 형식.
  Map<String, Object?> toJson() => {
    'app': 'gogang',
    'version': 1,
    'settings': settings.toJson(),
    'clients': clients.map((e) => e.toJson()).toList(),
    'projects': projects.map((e) => e.toJson()).toList(),
    'activities': activities.map((e) => e.toJson()).toList(),
  };

  factory AppData.fromJson(Map<String, Object?> j) {
    List<T> list<T>(Object? v, T Function(Map<String, Object?>) f) =>
        ((v as List?) ?? const [])
            .map((e) => f((e as Map).cast<String, Object?>()))
            .toList();
    final s = j['settings'];
    return AppData(
      settings: s is Map
          ? CompanySettings.fromJson(s.cast<String, Object?>())
          : CompanySettings.initial,
      clients: list(j['clients'], Client.fromJson),
      projects: list(j['projects'], Project.fromJson),
      activities: list(j['activities'], Activity.fromJson),
    );
  }

  Client? client(String id) => clients.where((c) => c.id == id).firstOrNull;
  Project? project(String id) => projects.where((p) => p.id == id).firstOrNull;
  Activity? activity(String id) =>
      activities.where((a) => a.id == id).firstOrNull;

  List<Project> projectsOf(String clientId) =>
      projects.where((p) => p.clientId == clientId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  /// 최신순.
  List<Activity> activitiesOfProject(String projectId) =>
      activities.where((a) => a.projectId == projectId).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  List<Activity> activitiesOfClient(String clientId) =>
      activities.where((a) => a.clientId == clientId).toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  DateTime? lastActivityOf(String clientId) {
    DateTime? last;
    for (final a in activities) {
      if (a.clientId == clientId && (last == null || a.date.isAfter(last))) {
        last = a.date;
      }
    }
    return last;
  }

  /// 최근 기록이 있는 고객사가 위로, 기록 없는 곳은 이름순으로 아래.
  List<Client> get clientsByRecent {
    final list = [...clients];
    list.sort((a, b) {
      final la = lastActivityOf(a.id);
      final lb = lastActivityOf(b.id);
      if (la == null && lb == null) return a.name.compareTo(b.name);
      if (la == null) return 1;
      if (lb == null) return -1;
      return lb.compareTo(la);
    });
    return list;
  }

  Activity? get latestActivity {
    Activity? last;
    for (final a in activities) {
      if (last == null || a.date.isAfter(last.date)) last = a;
    }
    return last;
  }

  /// 기록 작성 화면에서 고를 수 있는 사람: 고객사 담당자 + 우리 직원.
  List<Person> peopleFor(String clientId) => [
    ...?client(clientId)?.contacts.map((c) => Person(c.name)),
    ...settings.staff.map((s) => Person(s, staff: true)),
  ];
}
