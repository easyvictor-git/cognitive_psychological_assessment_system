import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../Common/Utils/app_offline_mode.dart';

/// LeadOff 每次检测均保存为一条独立记录；它不是连续 EEG block。
class LeadOffBehaviorController {
  static const schemaVersion = 1;
  static const paradigmName = 'LEADOFF';
  static const paradigmVersion = '1.0.0';
  static const localDirectory = 'lead_off_records';
  static const cloudTable = 't_behavioral_records';

  Future<Directory> _dir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$localDirectory');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<String> saveToLocal(Map<String, dynamic> measurement) async {
    final id = measurement['measurementId']?.toString() ??
        DateTime.now().microsecondsSinceEpoch.toString();
    final now = DateTime.now().millisecondsSinceEpoch;
    final raw = <String, dynamic>{
      'id': id,
      'record_id': id,
      'guinea_pig_id': measurement['subjectId'],
      'session_id': id,
      'start_time': measurement['startedAtMs'],
      'end_time': measurement['endedAtMs'],
      'paradigm_name': paradigmName,
      'paradigm_version': paradigmVersion,
      'schema_version': schemaVersion,
      'measurement': measurement,
      'sync_status': 0,
      'create_time': now,
      'update_time': now,
      'cloud_table': cloudTable,
    };
    final dir = await _dir();
    await File('${dir.path}/$id.json').writeAsString(jsonEncode(raw));
    return id;
  }

  Future<bool> uploadToCloud(String localId) async {
    if (!AppOfflineMode.allowCloudUpload) return true;
    try {
      final file = File('${(await _dir()).path}/$localId.json');
      if (!await file.exists()) return false;
      final raw = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final measurement =
          Map<String, dynamic>.from(raw['measurement'] as Map? ?? const {});
      final result = await EPStudioCtl.instance.supabaseCtl.dbInsert(
        cloudTable,
        {
          'subjectId': raw['guinea_pig_id']?.toString() ?? '',
          'sessionId': localId,
          'paradigmName': paradigmName,
          'paradigmVersion': paradigmVersion,
          'trialsData': {
            'meta': {
              'recordId': localId,
              'schemaVersion': schemaVersion,
              'startTime': measurement['startedAtMs'],
              'endTime': measurement['endedAtMs'],
              'comboProtocolId': measurement['comboProtocolId'],
              'comboProtocolName': measurement['comboProtocolName'],
              'comboSessionId': measurement['comboSessionId'],
              'checkpointId': measurement['checkpointId'],
              'checkpointLabel': measurement['checkpointLabel'],
              'beforeItemIndex': measurement['beforeItemIndex'],
              'beforeParadigmCode': measurement['beforeParadigmCode'],
              'overlapContext': measurement['overlapContext'],
            },
            'measurement': measurement,
          },
        },
      );
      if (!result.result) return false;
      raw['sync_status'] = 1;
      raw['update_time'] = DateTime.now().millisecondsSinceEpoch;
      await file.writeAsString(jsonEncode(raw));
      return true;
    } catch (e) {
      print('LeadOff 数据上云失败: $e');
      return false;
    }
  }
}
