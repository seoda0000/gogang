import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// 데이터 저장소. Firebase가 연결되면 Firestore, 아니면 이 기기에 저장한다.
abstract class Repository {
  Stream<AppData> watch();

  Future<void> saveSettings(CompanySettings s);
  Future<void> saveClient(Client c);
  Future<void> deleteClient(String id);
  Future<void> saveProject(Project p);
  Future<void> deleteProject(String id);
  Future<void> saveActivity(Activity a);
  Future<void> deleteActivity(String id);

  /// 백업 파일로 되돌리기: 지금 데이터를 모두 [data]로 바꾼다.
  Future<void> replaceAll(AppData data);
}

/// 메모리에 들고 있다가 바뀔 때마다 [_persist]를 부르는 저장소.
class MemoryRepository implements Repository {
  MemoryRepository([AppData initial = AppData.empty]) : _data = initial;

  AppData _data;
  final _controller = StreamController<AppData>.broadcast();

  AppData get data => _data;

  @override
  Stream<AppData> watch() async* {
    yield _data;
    yield* _controller.stream;
  }

  Future<void> _set(AppData d) async {
    _data = d;
    _controller.add(d);
    await _persist(d);
  }

  Future<void> _persist(AppData d) async {}

  List<T> _upsert<T>(List<T> list, T item, String Function(T) id) {
    final i = list.indexWhere((e) => id(e) == id(item));
    final out = [...list];
    if (i < 0) {
      out.add(item);
    } else {
      out[i] = item;
    }
    return out;
  }

  AppData _copy({
    CompanySettings? settings,
    List<Client>? clients,
    List<Project>? projects,
    List<Activity>? activities,
  }) => AppData(
    settings: settings ?? _data.settings,
    clients: clients ?? _data.clients,
    projects: projects ?? _data.projects,
    activities: activities ?? _data.activities,
  );

  @override
  Future<void> saveSettings(CompanySettings s) => _set(_copy(settings: s));

  @override
  Future<void> saveClient(Client c) =>
      _set(_copy(clients: _upsert(_data.clients, c, (e) => e.id)));

  @override
  Future<void> deleteClient(String id) => _set(
    _copy(
      clients: _data.clients.where((e) => e.id != id).toList(),
      projects: _data.projects.where((e) => e.clientId != id).toList(),
      activities: _data.activities.where((e) => e.clientId != id).toList(),
    ),
  );

  @override
  Future<void> saveProject(Project p) =>
      _set(_copy(projects: _upsert(_data.projects, p, (e) => e.id)));

  @override
  Future<void> deleteProject(String id) => _set(
    _copy(
      projects: _data.projects.where((e) => e.id != id).toList(),
      activities: _data.activities.where((e) => e.projectId != id).toList(),
    ),
  );

  @override
  Future<void> saveActivity(Activity a) =>
      _set(_copy(activities: _upsert(_data.activities, a, (e) => e.id)));

  @override
  Future<void> deleteActivity(String id) => _set(
    _copy(activities: _data.activities.where((e) => e.id != id).toList()),
  );

  @override
  Future<void> replaceAll(AppData data) => _set(data);
}

/// 이 기기(브라우저는 localStorage)에 JSON으로 저장한다. Firebase 연결 전용.
class LocalRepository extends MemoryRepository {
  LocalRepository._(this._prefs, super.initial);

  static const _key = 'gogang.data.v1';
  final SharedPreferences _prefs;

  static Future<LocalRepository> open() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    var data = AppData.empty;
    if (raw != null) {
      try {
        data = AppData.fromJson(
          (jsonDecode(raw) as Map).cast<String, Object?>(),
        );
      } catch (_) {
        // 깨진 데이터는 무시하고 빈 상태로 시작한다.
      }
    }
    return LocalRepository._(prefs, data);
  }

  @override
  Future<void> _persist(AppData d) =>
      _prefs.setString(_key, jsonEncode(d.toJson()));
}

/// Firestore 저장소. 컬렉션: settings/company, clients, projects, activities.
class FirestoreRepository implements Repository {
  FirestoreRepository(this._db);

  final FirebaseFirestore _db;

  /// Firestore는 쓰기를 이 기기에 바로 반영하고, 서버 확인은 인터넷이 될 때 한다.
  /// 서버 확인까지 기다리면 인터넷이 끊긴 곳에서 저장 버튼이 멈춘 것처럼 보이므로
  /// 기다리지 않고 바로 돌아온다. 실패는 기록만 남긴다(규칙이 막은 경우 등).
  Future<void> _write(Future<void> f) {
    unawaited(f.catchError((Object e) => debugPrint('저장 실패: $e')));
    return Future.value();
  }

  CollectionReference<Map<String, dynamic>> get _clients =>
      _db.collection('clients');
  CollectionReference<Map<String, dynamic>> get _projects =>
      _db.collection('projects');
  CollectionReference<Map<String, dynamic>> get _activities =>
      _db.collection('activities');
  DocumentReference<Map<String, dynamic>> get _settings =>
      _db.collection('settings').doc('company');

  @override
  Stream<AppData> watch() {
    late StreamController<AppData> ctrl;
    final subs = <StreamSubscription<Object?>>[];
    CompanySettings? settings;
    List<Client>? clients;
    List<Project>? projects;
    List<Activity>? activities;

    void emit() {
      if (settings == null ||
          clients == null ||
          projects == null ||
          activities == null) {
        return;
      }
      ctrl.add(
        AppData(
          settings: settings!,
          clients: clients!,
          projects: projects!,
          activities: activities!,
        ),
      );
    }

    List<T> docs<T>(
      QuerySnapshot<Map<String, dynamic>> s,
      T Function(Map<String, Object?>) f,
    ) => s.docs.map((d) => f({...d.data(), 'id': d.id})).toList();

    ctrl = StreamController<AppData>(
      onListen: () {
        subs.addAll([
          _settings.snapshots().listen((s) {
            settings = s.exists
                ? CompanySettings.fromJson(s.data()!)
                : CompanySettings.initial;
            emit();
          }, onError: ctrl.addError),
          _clients.snapshots().listen((s) {
            clients = docs(s, Client.fromJson);
            emit();
          }, onError: ctrl.addError),
          _projects.snapshots().listen((s) {
            projects = docs(s, Project.fromJson);
            emit();
          }, onError: ctrl.addError),
          _activities.snapshots().listen((s) {
            activities = docs(s, Activity.fromJson);
            emit();
          }, onError: ctrl.addError),
        ]);
      },
      onCancel: () {
        for (final s in subs) {
          s.cancel();
        }
      },
    );
    return ctrl.stream;
  }

  @override
  Future<void> saveSettings(CompanySettings s) =>
      _write(_settings.set(s.toJson()));

  @override
  Future<void> saveClient(Client c) =>
      _write(_clients.doc(c.id).set(c.toJson()));

  @override
  Future<void> deleteClient(String id) async {
    final batch = _db.batch();
    batch.delete(_clients.doc(id));
    for (final q in [
      await _projects.where('clientId', isEqualTo: id).get(),
      await _activities.where('clientId', isEqualTo: id).get(),
    ]) {
      for (final d in q.docs) {
        batch.delete(d.reference);
      }
    }
    await _write(batch.commit());
  }

  @override
  Future<void> saveProject(Project p) =>
      _write(_projects.doc(p.id).set(p.toJson()));

  @override
  Future<void> deleteProject(String id) async {
    final batch = _db.batch();
    batch.delete(_projects.doc(id));
    final q = await _activities.where('projectId', isEqualTo: id).get();
    for (final d in q.docs) {
      batch.delete(d.reference);
    }
    await _write(batch.commit());
  }

  @override
  Future<void> saveActivity(Activity a) =>
      _write(_activities.doc(a.id).set(a.toJson()));

  @override
  Future<void> deleteActivity(String id) =>
      _write(_activities.doc(id).delete());

  @override
  Future<void> replaceAll(AppData data) async {
    // 백업 내용을 먼저 다 쓰고, 백업에 없는 문서만 마지막에 지운다.
    // 중간에 끊겨도 지금 데이터가 먼저 사라지는 일이 없게 하려는 순서다.
    // 되돌리기는 서버 확인까지 기다린다(성공했다고 알려야 하므로).
    final keep = {
      _clients.path: {for (final c in data.clients) c.id},
      _projects.path: {for (final p in data.projects) p.id},
      _activities.path: {for (final a in data.activities) a.id},
    };
    final ops = <void Function(WriteBatch)>[
      (b) => b.set(_settings, data.settings.toJson()),
      for (final c in data.clients)
        (b) => b.set(_clients.doc(c.id), c.toJson()),
      for (final p in data.projects)
        (b) => b.set(_projects.doc(p.id), p.toJson()),
      for (final a in data.activities)
        (b) => b.set(_activities.doc(a.id), a.toJson()),
    ];
    final deletes = <void Function(WriteBatch)>[];
    for (final col in [_clients, _projects, _activities]) {
      for (final d in (await col.get()).docs) {
        if (!keep[col.path]!.contains(d.id)) {
          deletes.add((b) => b.delete(d.reference));
        }
      }
    }
    final all = [...ops, ...deletes];
    // 한 번에 500개까지라 나눠서 보낸다.
    for (var i = 0; i < all.length; i += 400) {
      final batch = _db.batch();
      for (final op in all.skip(i).take(400)) {
        op(batch);
      }
      await batch.commit();
    }
  }
}
