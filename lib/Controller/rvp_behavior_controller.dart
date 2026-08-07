import 'dart:convert';
import 'dart:io';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';

class RvpTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final String trialType; // hit, miss, false_alarm
  final String? targetSequenceKey;
  final int anchorDigit;
  final int? digitOnset;
  final int? digitOffset;
  final int? responseOnset;
  final int? trialEnd;
  final int? rt;
  final int globalDigitIndex;

  RvpTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.trialType,
    this.targetSequenceKey,
    required this.anchorDigit,
    this.digitOnset,
    this.digitOffset,
    this.responseOnset,
    this.trialEnd,
    this.rt,
    required this.globalDigitIndex,
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'trialType': trialType,
        if (targetSequenceKey != null) 'targetSequenceKey': targetSequenceKey,
        'anchorDigit': anchorDigit,
        if (digitOnset != null) 'digitOnset': digitOnset,
        if (digitOffset != null) 'digitOffset': digitOffset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        if (trialEnd != null) 'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'globalDigitIndex': globalDigitIndex,
      };
}

class RvpReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalDigits;
  final int anchorCount;
  final int hitCount;
  final int missCount;
  final int falseAlarmCount;
  final int totalBlocks;
  final Map<String, dynamic> sessionMeta;
  final List<RvpTrialData> trials;

  RvpReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalDigits,
    required this.anchorCount,
    required this.hitCount,
    required this.missCount,
    required this.falseAlarmCount,
    required this.totalBlocks,
    required this.sessionMeta,
    required this.trials,
  });
}

class RvpBehaviorController {
  static const _cloudTable = 't_behavioral_records';
  static const _localDir = 'rvp_behavioral_records';

  /// 非参数灵敏度 A′（Stanislaw & Todorov, 1999）
  static double? computeAPrime(int hits, int misses, int fa, int cr) {
    final n = hits + misses;
    final f = fa + cr;
    if (n == 0 || f == 0) return null;
    final h = (hits / n).clamp(0.0, 1.0);
    final falseAlarm = (fa / f).clamp(0.0, 1.0);
    if (h >= falseAlarm) {
      final denom = 4 * h * (1 - falseAlarm);
      if (denom <= 0) return h == falseAlarm ? 0.5 : 1.0;
      return (0.5 + ((h - falseAlarm) * (1 + h - falseAlarm)) / denom)
          .clamp(0.0, 1.0);
    }
    final denom = 4 * falseAlarm * (1 - h);
    if (denom <= 0) return 0.0;
    return (0.5 - ((falseAlarm - h) * (1 + falseAlarm - h)) / denom)
        .clamp(0.0, 1.0);
  }

  RvpReportData buildReport({
    required String sessionId,
    required int totalBlocks,
    required List<RvpTrialData> trials,
    required Map<String, dynamic> sessionMeta,
    required int totalDigits,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final hits = trials.where((t) => t.trialType == 'hit').length;
    final misses = trials.where((t) => t.trialType == 'miss').length;
    final fa = trials.where((t) => t.trialType == 'false_alarm').length;
    final anchors = trials.where((t) => t.trialType == 'hit' || t.trialType == 'miss').length;
    return RvpReportData(
      recordId: now.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: sessionId,
      startTime: (sessionMeta['startTime'] as num?)?.toInt() ?? now,
      endTime: now,
      totalDigits: totalDigits,
      anchorCount: anchors,
      hitCount: hits,
      missCount: misses,
      falseAlarmCount: fa,
      totalBlocks: totalBlocks,
      sessionMeta: sessionMeta,
      trials: trials,
    );
  }

  Future<String> _dir() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/$_localDir');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(RvpReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final path = '${await _dir()}/$id.json';
    final data = {
      'id': id,
      'record_id': report.recordId,
      'guinea_pig_id': report.guineaPigId,
      'session_id': report.sessionId,
      'start_time': report.startTime,
      'end_time': report.endTime,
      'total_digits': report.totalDigits,
      'hit_count': report.hitCount,
      'miss_count': report.missCount,
      'false_alarm_count': report.falseAlarmCount,
      'total_blocks': report.totalBlocks,
      'session_meta': report.sessionMeta,
      'trial_data': report.trials.map((t) => t.toJson()).toList(),
      'sync_status': 0,
      'cloud_table': _cloudTable,
    };
    await File(path).writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    RvpReportData report,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    final safe = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final path = '$recordingFolderPath/RVP_$safe.json';
    await File(path).writeAsString(jsonEncode({
      'paradigm': 'RVP',
      'version': '1.0',
      'subject': patientName,
      'trials': report.trials.map((t) => t.toJson()).toList(),
      'meta': {
        'recordId': report.recordId,
        'sessionId': report.sessionId,
        ...report.sessionMeta,
        if (eegSessionMeta != null) ...eegSessionMeta,
      },
    }));
    return path;
  }

  Future<bool> uploadToCloud(String localId, {Map<String, dynamic>? eegSessionMeta}) async {
    final file = File('${await _dir()}/$localId.json');
    if (!await file.exists()) return false;
    final local = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final trialsData = {
      'trials': local['trial_data'],
      'meta': {
        'totalDigits': local['total_digits'],
        'hitCount': local['hit_count'],
        'missCount': local['miss_count'],
        'falseAlarmCount': local['false_alarm_count'],
        'totalBlocks': local['total_blocks'],
        'recordId': local['record_id'],
        if (local['session_meta'] != null) ...(local['session_meta'] as Map<String, dynamic>),
        if (eegSessionMeta != null) ...eegSessionMeta,
      },
    };
    final res = await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTable, {
      'subjectId': local['guinea_pig_id']?.toString() ?? '',
      'sessionId': local['session_id']?.toString() ?? '',
      'paradigmName': 'RVP',
      'paradigmVersion': '1.0',
      'trialsData': trialsData,
    });
    if (res.result) {
      local['sync_status'] = 1;
      await file.writeAsString(jsonEncode(local));
    }
    return res.result;
  }
}
