import 'dart:convert';
import 'dart:io';

import 'package:epstudio_base_flutter/epstudio_base_flutter.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'app_offline_mode.dart';

/// 本地被试库（Documents/local_subjects）。
/// 用于「保密本地 / 无 WiFi 本地」；联网模式走云端建档。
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

  /// 按本地文件顺序写入（新建在前）。
  Future<void> hydrateIntoSdkState() async {
    if (!AppOfflineMode.instance.useLocalSubjects) return;
    final rows = await _readAll();
    GlobalStates.instance.guineaPig.clear();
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

  Future<int> pendingSyncCount() async {
    final rows = await _readAll();
    return rows.where((r) => r['synced'] != true).length;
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
      'synced': false,
    };
    final rows = await _readAll();
    rows.insert(0, row);
    await _writeAll(rows);
    await hydrateIntoSdkState();
    return toGuineaPig(row);
  }

  void selectCurrent(String? guineaPigId) {
    if (guineaPigId != null &&
        GlobalStates.instance.guineaPig[guineaPigId] == null) {
      throw StateError('local subject not found: $guineaPigId');
    }
    GlobalStates.instance.guineaPigId = guineaPigId;
  }

  /// 「无 WiFi 本地」：有网且已登录时，把未同步被试推到云端。
  /// 返回成功同步条数；失败不抛（调用方可 toast）。
  Future<int> syncPendingToCloud() async {
    if (!AppOfflineMode.instance.allowSubjectCloudSync) return 0;

    final current = await UserCtl.instance.currentUser();
    if (current.result != true || current.data == null) {
      debugPrint('📴 [SubjectSync] skip: not logged in');
      return 0;
    }
    final user = current.data as UserVO;
    final teamId = user.teamId;
    final creatorId = user.account;
    if (teamId.isEmpty) return 0;

    final rows = await _readAll();
    var syncedCount = 0;
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (row['synced'] == true) continue;
      try {
        final id = row['id']?.toString() ?? StringUtil.uuid();
        final genderRaw = row['gender']?.toString() ?? 'MALE';
        final genderUi =
            (genderRaw == 'MALE' || genderRaw.startsWith('M')) ? 'M' : 'F';
        final nowTime = row['updateTime']?.toString() ??
            DateTime.now().toIso8601String();
        final model = SupabaseGuineapigVO(
          id: id,
          name: row['name']?.toString() ?? '',
          gender: genderUi,
          age: row['age'] is int
              ? row['age'] as int
              : int.tryParse('${row['age']}') ?? 0,
          birthday: row['birthday']?.toString(),
          teamId: teamId,
          creatorId: creatorId,
          createTime: row['createTime']?.toString() ?? nowTime,
          updateTime: nowTime,
          remark: row['remark']?.toString() ?? 'offline-synced',
        );
        final res =
            await EPStudioCtl.instance.supabaseCtl.dbInsertModel(model);
        if (res.result == true) {
          rows[i] = {
            ...row,
            'synced': true,
            'teamId': teamId,
            'updateTime': DateTime.now().toIso8601String(),
          };
          syncedCount++;
        } else {
          debugPrint('📴 [SubjectSync] insert fail $id: $res');
        }
      } catch (e) {
        debugPrint('📴 [SubjectSync] error: $e');
      }
    }
    if (syncedCount > 0) {
      await _writeAll(rows);
      await hydrateIntoSdkState();
    }
    return syncedCount;
  }
}
