import 'dart:convert';
import 'dart:io';

import 'package:epstudio_base_flutter/epstudio_base_flutter.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'app_offline_mode.dart';

/// 离线被试本地库（Documents/local_subjects）。
class LocalSubjectStore {
  LocalSubjectStore._();
  static final LocalSubjectStore instance = LocalSubjectStore._();

  static const _fileName = 'subjects.json';

  Future<File> _file() async {
    final dir = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/local_subjects',
    );
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/$_fileName');
  }

  Future<List<Map<String, dynamic>>> _readAll() async {
    final f = await _file();
    if (!await f.exists()) return [];
    try {
      final raw = jsonDecode(await f.readAsString());
      if (raw is! List) return [];
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeAll(List<Map<String, dynamic>> rows) async {
    final f = await _file();
    await f.writeAsString(jsonEncode(rows));
  }

  GuineaPig toGuineaPig(Map<String, dynamic> m) {
    return GuineaPig(
      m['name']?.toString() ?? '',
      m['birthday']?.toString() ?? '2000-01-01',
      m['gender']?.toString() ?? 'MALE',
      id: m['id']?.toString(),
      age: m['age'] is int ? m['age'] as int : int.tryParse('${m['age']}'),
      teamId: m['teamId']?.toString() ?? 'local',
      createTime: m['createTime']?.toString(),
      updateTime: m['updateTime']?.toString(),
      remark: m['remark']?.toString() ?? 'offline',
    );
  }

  /// 启动时注入 GlobalStates，供选择被试与 getCurrentGuineaPig 使用。
  Future<void> hydrateIntoSdkState() async {
    if (!AppOfflineMode.enabled) return;
    final rows = await _readAll();
    for (final m in rows) {
      final g = toGuineaPig(m);
      final id = g.id;
      if (id == null || id.isEmpty) continue;
      GlobalStates.instance.guineaPig[id] = g;
    }
  }

  Future<List<GuineaPig>> list() async {
    final rows = await _readAll();
    return rows.map(toGuineaPig).toList();
  }

  Future<GuineaPig> create({
    required String name,
    required String genderUi,
    required DateTime birthday,
    required int age,
  }) async {
    final now = DateTime.now().toIso8601String();
    final id = StringUtil.uuid();
    final gender =
        (genderUi == '男' || genderUi.toUpperCase().startsWith('M'))
            ? 'MALE'
            : 'FEMALE';
    final row = {
      'id': id,
      'name': name,
      'gender': gender,
      'age': age,
      'birthday':
          '${birthday.year.toString().padLeft(4, '0')}-${birthday.month.toString().padLeft(2, '0')}-${birthday.day.toString().padLeft(2, '0')}',
      'teamId': 'local',
      'createTime': now,
      'updateTime': now,
      'remark': 'offline',
    };
    final rows = await _readAll();
    rows.insert(0, row);
    await _writeAll(rows);

    final g = toGuineaPig(row);
    GlobalStates.instance.guineaPig[id] = g;
    return g;
  }

  /// 设置当前被试：只写本地状态，不调云端 scene 接口。
  void selectCurrent(String? guineaPigId) {
    if (guineaPigId != null &&
        GlobalStates.instance.guineaPig[guineaPigId] == null) {
      throw StateError('local subject not found: $guineaPigId');
    }
    GlobalStates.instance.guineaPigId = guineaPigId;
  }
}
