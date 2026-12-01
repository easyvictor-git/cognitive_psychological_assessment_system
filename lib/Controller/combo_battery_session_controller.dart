import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../Common/Utils/app_offline_mode.dart';

/// 一次综合评估的总清单。子范式原始数据仍保存在各自行为表行和 EEG Storage。
class ComboBatterySessionController {
  static const schemaVersion = 1;
  static const paradigmName = 'COGNITIVE_BATTERY';
  static const paradigmVersion = '1.0.0';
  static const localDirectory = 'combo_battery_records';
  static const cloudTable = 't_behavioral_records';

  Future<Directory> _dir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$localDirectory');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<void> saveDraft(Map<String, dynamic> manifest) async {
    final id = manifest['comboSessionId']?.toString();
    if (id == null || id.isEmpty) return;
    final dir = await _dir();
    await File('${dir.path}/$id.json').writeAsString(jsonEncode({
      'id': id,
      'record_id': id,
      'guinea_pig_id': manifest['subjectId'],
      'session_id': id,
      'start_time': manifest['startedAtMs'],
      'end_time': manifest['endedAtMs'],
      'paradigm_name': paradigmName,
      'paradigm_version': paradigmVersion,
      'schema_version': schemaVersion,
      'manifest': manifest,
      'sync_status': manifest['syncStatus'] ?? 0,
      'create_time': manifest['startedAtMs'],
      'update_time': DateTime.now().millisecondsSinceEpoch,
      'cloud_table': cloudTable,
    }));
  }

  Future<bool> uploadFinal(Map<String, dynamic> manifest) async {
    await saveDraft(manifest);
    if (!AppOfflineMode.allowCloudUpload) return true;
    final id = manifest['comboSessionId']?.toString() ?? '';
    if (id.isEmpty) return false;
    try {
      final result = await EPStudioCtl.instance.supabaseCtl.dbInsert(
        cloudTable,
        {
          'subjectId': manifest['subjectId']?.toString() ?? '',
          'sessionId': id,
          'paradigmName': paradigmName,
          'paradigmVersion': paradigmVersion,
          'trialsData': {
            'meta': {
              'recordId': id,
              'schemaVersion': schemaVersion,
              'startTime': manifest['startedAtMs'],
              'endTime': manifest['endedAtMs'],
              'comboProtocolId': manifest['comboProtocolId'],
              'comboProtocolName': manifest['comboProtocolName'],
              'comboSessionId': id,
            },
            'plannedItems': manifest['plannedItems'],
            'completedItems': manifest['completedItems'],
            'leadOffMeasurements': manifest['leadOffMeasurements'],
            'status': manifest['status'],
          },
        },
      );
      if (!result.result) return false;
      final synced = Map<String, dynamic>.from(manifest)..['syncStatus'] = 1;
      await saveDraft(synced);
      return true;
    } catch (e) {
      print('综合评估总清单上云失败: $e');
      return false;
    }
  }
}
