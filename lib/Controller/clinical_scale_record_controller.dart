import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../Common/Utils/app_offline_mode.dart';

/// RXWK 量表的科研归档镜像。原临床报告 t_evaluation_records 通道保留。
class ClinicalScaleRecordController {
  static const cloudTable = 't_behavioral_records';
  static const schemaVersion = 1;
  static const paradigmVersion = '1.0.0';

  static String directoryFor(String code) =>
      '${code.toLowerCase()}_behavioral_records';

  /// 旧 RXWK 没有独立量表 JSON，但总清单保留了答题回调。仅生成内存视图，
  /// 不改写历史文件，也不将从未记录的时间或题干伪装成实测值。
  static Map<String, dynamic>? recoverFromCompletedItem({
    required Map<String, dynamic> item,
    required Map<String, dynamic> comboManifest,
    required String subjectId,
    required String subjectName,
  }) {
    final scaleId = item['scaleId']?.toString();
    final code = switch (scaleId) {
      'phq_9' => 'PHQ9',
      'gad_7' => 'GAD7',
      _ => null,
    };
    if (code == null || item['data'] is! Map) return null;
    final data = Map<String, dynamic>.from(item['data'] as Map);
    final scoresNode = data['questionScores'];
    if (scoresNode is! List || scoresNode.length != (code == 'PHQ9' ? 9 : 7)) {
      return null;
    }
    if (scoresNode.any((value) => value is! num || value < 0 || value > 3)) {
      return null;
    }
    final scores = scoresNode.map((v) => (v as num).toInt()).toList();
    final timestamps = <int, int>{};
    if (data['answerTimestamps'] is Map) {
      for (final entry in (data['answerTimestamps'] as Map).entries) {
        final index = int.tryParse(entry.key.toString());
        final value = int.tryParse(entry.value.toString());
        if (index != null && value != null) timestamps[index] = value;
      }
    }
    final completed = int.tryParse(item['completedAt']?.toString() ?? '') ??
        DateTime.tryParse(data['completedAt']?.toString() ?? '')
            ?.millisecondsSinceEpoch ??
        0;
    final record = buildRecord(
      code: code,
      recordId:
          data['id']?.toString() ?? '${comboManifest['comboSessionId']}_$code',
      subjectId: subjectId,
      subjectName: subjectName,
      startTimeMs: 0,
      endTimeMs: completed,
      report: data['report'] is Map
          ? Map<String, dynamic>.from(data['report'] as Map)
          : {
              'id': data['id'],
              'name': data['scaleName'] ?? item['name'],
              'totalScore': data['totalScore'],
              'maxScore': data['maxScore'],
              'severityLevel': data['level'],
              'desc': data['interpretation'],
              'questionScores': scores,
            },
      questions: const [],
      optionLabels: const ['完全不会', '好几天', '一半以上的天数', '几乎每天'],
      questionScores: scores,
      answerTimestamps: timestamps,
      comboMeta: {
        'comboProtocolId': comboManifest['comboProtocolId'],
        'comboProtocolName': comboManifest['comboProtocolName'],
        'comboSessionId': comboManifest['comboSessionId'],
      },
      recoveredFrom: 'COGNITIVE_BATTERY.completedItems',
    );
    record['start_time'] = null;
    record['sync_status'] = null; // 总清单同步不代表独立量表镜像已上云。
    (record['session_meta'] as Map)['startTime'] = null;
    return record;
  }

  static Map<String, dynamic> buildRecord({
    required String code,
    required String recordId,
    required String subjectId,
    required String subjectName,
    required int startTimeMs,
    required int endTimeMs,
    required Map<String, dynamic> report,
    required List<String> questions,
    required List<String> optionLabels,
    required List<int> questionScores,
    required Map<int, int> answerTimestamps,
    required Map<String, dynamic> comboMeta,
    String? recoveredFrom,
  }) =>
      {
        'id': recordId,
        'record_id': recordId,
        'guinea_pig_id': subjectId,
        'subject_name': subjectName,
        'session_id': recordId,
        'start_time': startTimeMs,
        'end_time': endTimeMs,
        'create_time': endTimeMs,
        'record_kind': 'clinical_scale',
        'paradigm_name': code,
        'paradigm_version': paradigmVersion,
        'schema_version': schemaVersion,
        'session_meta': {
          'schemaVersion': schemaVersion,
          'recordKind': 'clinical_scale',
          'scaleCode': code,
          'startTime': startTimeMs,
          'endTime': endTimeMs,
          ...comboMeta,
          if (recoveredFrom != null) 'recoveredFrom': recoveredFrom,
        },
        'report': report,
        'answers': {
          for (var i = 0; i < questionScores.length; i++)
            i.toString(): questionScores[i],
        },
        'question_scores': questionScores,
        'answer_timestamps': {
          for (final entry in answerTimestamps.entries)
            entry.key.toString(): entry.value,
        },
        'trial_data': [
          for (var i = 0; i < questionScores.length; i++)
            {
              'questionIndex': i + 1,
              'question': i < questions.length ? questions[i] : '',
              'score': questionScores[i],
              'answerLabel': questionScores[i] >= 0 &&
                      questionScores[i] < optionLabels.length
                  ? optionLabels[questionScores[i]]
                  : '',
              'answeredAtMs': answerTimestamps[i],
            },
        ],
        'sync_status': 0,
        'cloud_table': cloudTable,
      };

  Future<String> saveToLocal(Map<String, dynamic> record) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(
      '${docs.path}/${directoryFor(record['paradigm_name'].toString())}',
    );
    await dir.create(recursive: true);
    final path = '${dir.path}/${record['id']}.json';
    await File(path).writeAsString(jsonEncode(record), flush: true);
    return path;
  }

  static Map<String, dynamic> cloudPayload(Map<String, dynamic> record) => {
        'subjectId': record['guinea_pig_id'],
        'sessionId': record['session_id'],
        'paradigmName': record['paradigm_name'],
        'paradigmVersion': paradigmVersion,
        'trialsData': {
          'meta': {
            ...Map<String, dynamic>.from(record['session_meta'] as Map),
            'recordId': record['record_id'],
          },
          'report': record['report'],
          'answers': record['answers'],
          'questionScores': record['question_scores'],
          'answerTimestamps': record['answer_timestamps'],
          'trials': record['trial_data'],
        },
      };

  /// 联网失败不影响已经落盘的量表；sync_status 保持 0。
  Future<bool> uploadToCloud(Map<String, dynamic> record) async {
    if (!AppOfflineMode.allowCloudUpload) return false;
    try {
      final result = await EPStudioCtl.instance.supabaseCtl.dbInsert(
        cloudTable,
        cloudPayload(record),
      );
      if (!result.result) return false;
      record['sync_status'] = 1;
      await saveToLocal(record);
      return true;
    } catch (_) {
      return false;
    }
  }
}
