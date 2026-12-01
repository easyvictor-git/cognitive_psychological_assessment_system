import 'dart:convert';
import 'dart:io';

import 'package:cognitive_psychological_assessment_system/Common/Algorithms/paradigm_display_eeg.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/session_data_catalog.dart';
import 'package:flutter/material.dart';

import '../../Controller/cgt_behavior_controller.dart';
import '../../Controller/dms_behavior_controller.dart';
import '../../Controller/dotprobe_behavior_controller.dart';
import '../../Controller/flanker_behavior_controller.dart';
import '../../Controller/gonogo_behavior_controller.dart';
import '../../Controller/igt_behavior_controller.dart';
import '../../Controller/mot_behavior_controller.dart';
import '../../Controller/motor_behavior_controller.dart';
import '../../Controller/nback_behavior_controller.dart';
import '../../Controller/pal_behavior_controller.dart';
import '../../Controller/raven_behavior_controller.dart';
import '../../Controller/rt_behavior_controller.dart';
import '../../Controller/rvp_behavior_controller.dart';
import '../../Controller/soc_behavior_controller.dart';
import '../../Controller/sst_behavior_controller.dart';
import '../../Controller/stroop_behavior_controller.dart';
import '../../Controller/swm_behavior_controller.dart';
import '../../Controller/tmt_behavior_controller.dart';
import '../../Controller/wcst_behavior_controller.dart';
import '../../Pages/cgt_combined_rpt.dart';
import '../../Pages/dms_combined_rpt.dart';
import '../../Pages/dotprobe_combined_rpt.dart';
import '../../Pages/flanker_combined_rpt.dart';
import '../../Pages/gonogo_rpt.dart';
import '../../Pages/igt_combined_rpt.dart';
import '../../Pages/mot_combined_rpt.dart';
import '../../Pages/motor_combined_rpt.dart';
import '../../Pages/nback_combined_rpt.dart';
import '../../Pages/pal_combined_rpt.dart';
import '../../Pages/paradigm_display_report.dart';
import '../../Pages/print_report_pages.dart';
import '../../Pages/raven_combined_rpt.dart';
import '../../Pages/rt_combined_rpt.dart';
import '../../Pages/rvp_combined_rpt.dart';
import '../../Pages/soc_combined_rpt.dart';
import '../../Pages/sst_combined_rpt.dart';
import '../../Pages/stroop_combined_rpt.dart';
import '../../Pages/swm_combined_rpt.dart';
import '../../Pages/tmt_combined_rpt.dart';
import '../../Pages/wcst_combined_rpt.dart';

/// 从本地行为学 JSON 重建打印用报告模型，并尽量处理本地 EEG。
class ReportFromLocal {
  ReportFromLocal._();

  static const _endReason = '本地归档';

  static Future<PrintableSession> load(SessionDataRecord record) async {
    final raw = await _readRaw(record);
    ParadigmDisplayEegResult? eeg;
    String? eegErr;
    try {
      final loaded = await _tryLoadEeg(record.paradigmCode, raw, record);
      eeg = loaded.$1;
      eegErr = loaded.$2;
    } catch (e) {
      eegErr = e.toString();
    }
    ParadigmDisplayReportModel model;
    try {
      model = _build(record.paradigmCode, raw, record, eeg, eegErr);
    } catch (_) {
      model = _generic(record, raw, eeg, eegErr);
    }
    if (model.radarAxes.isEmpty && model.miniMetrics.isEmpty) {
      model = _generic(record, raw, eeg, eegErr);
    }
    return PrintableSession(record: record, model: model);
  }

  static Future<Map<String, dynamic>> _readRaw(SessionDataRecord record) async {
    if (record.raw.isNotEmpty) return record.raw;
    final file = File(record.filePath);
    if (!await file.exists()) {
      throw StateError('找不到行为学文件：${record.filePath}');
    }
    return asMap(jsonDecode(await file.readAsString()));
  }

  static Future<(ParadigmDisplayEegResult?, String?)> _tryLoadEeg(
    String code,
    Map<String, dynamic> raw,
    SessionDataRecord record,
  ) async {
    final blocks = [
      for (final b in record.eegBlocks)
        if (b.localExists && (b.storagePath ?? '').isNotEmpty)
          {
            'blockIndex': b.blockIndex ?? 1,
            'storagePath': b.storagePath,
          },
    ];
    if (blocks.isEmpty) {
      return (null, '本地无脑电文件');
    }
    final onsets = _onsetsFor(code, raw, record);
    if (onsets == null || onsets.isEmpty) {
      return (null, '无法从行为学还原试次锁时');
    }
    final profile = _profileFor(code);
    if (profile == null) {
      return (null, '该范式暂无打印用脑电剖面');
    }
    final input = await ParadigmEegCsvLoader.load(
      blocks: blocks,
      trials: onsets,
      recordingPath: blocks.first['storagePath']?.toString(),
      paradigmLabel: record.paradigmTitle,
    );
    final result = await ParadigmDisplayEegProcessor.processForReport(
      input.eeg,
      input.epochs,
      profile,
    );
    return (result, null);
  }

  static ParadigmDisplayEegProfile? _profileFor(String code) {
    return switch (code) {
      'STROOP' => ParadigmDisplayEegProfile.stroop,
      'GONOGO' => ParadigmDisplayEegProfile.sst,
      'SST' => ParadigmDisplayEegProfile.sst,
      'FLANKER' => ParadigmDisplayEegProfile.flanker,
      'WCST' => ParadigmDisplayEegProfile.wcst,
      'NBACK' => ParadigmDisplayEegProfile.nback,
      'SWM' => ParadigmDisplayEegProfile.swm,
      'PAL' => ParadigmDisplayEegProfile.pal,
      'DMS' => ParadigmDisplayEegProfile.dms,
      'RVP' => ParadigmDisplayEegProfile.rvp,
      'MOT' => ParadigmDisplayEegProfile.mot,
      'DOTPROBE' => ParadigmDisplayEegProfile.dotprobe,
      'TMT' => ParadigmDisplayEegProfile.tmt,
      'IGT' => ParadigmDisplayEegProfile.igt,
      'CGT' => ParadigmDisplayEegProfile.cgt,
      'RT' => ParadigmDisplayEegProfile.rt,
      'MOTOR' => ParadigmDisplayEegProfile.motor,
      'SOC' => ParadigmDisplayEegProfile.soc,
      'RAVEN' => ParadigmDisplayEegProfile.raven,
      _ => null,
    };
  }

  static List<ParadigmTrialOnset>? _onsetsFor(
    String code,
    Map<String, dynamic> raw,
    SessionDataRecord record,
  ) {
    switch (code) {
      case 'STROOP':
        return stroopTrialsToOnsets(_stroop(raw, record).trials);
      case 'GONOGO':
        return [
          for (final t in _gonogo(raw, record).trials)
            if (!t.isPractice)
              ParadigmTrialOnset(
                blockIndex: t.blockIndex,
                stimulusOnset: t.stimulusOnset,
                isFocus: !t.isGo,
                isCorrect: t.isCorrect,
                isPractice: false,
              ),
        ];
      case 'SST':
        return sstTrialsToOnsets(_sst(raw, record).trials);
      case 'FLANKER':
        return flankerTrialsToOnsets(_flanker(raw, record).trials);
      case 'WCST':
        return wcstTrialsToOnsets(_wcst(raw, record).trials);
      case 'NBACK':
        return nbackTrialsToOnsets(_nback(raw, record).trials);
      case 'SWM':
        return swmTrialsToOnsets(_swm(raw, record).trials);
      case 'PAL':
        return palTrialsToOnsets(_pal(raw, record).trials);
      case 'DMS':
        return dmsTrialsToOnsets(_dms(raw, record).trials);
      case 'RVP':
        return rvpTrialsToOnsets(_rvp(raw, record).trials);
      case 'MOT':
        return motTrialsToOnsets(_mot(raw, record).trials);
      case 'DOTPROBE':
        return dotProbeTrialsToOnsets(_dotprobe(raw, record).trials);
      case 'TMT':
        return tmtTrialsToOnsets(_tmt(raw, record).trials);
      case 'IGT':
        return igtTrialsToOnsets(_igt(raw, record).trials);
      case 'CGT':
        return cgtTrialsToOnsets(_cgt(raw, record).trials);
      case 'RT':
        return rtTrialsToOnsets(_rt(raw, record).trials);
      case 'MOTOR':
        return motorTrialsToOnsets(_motor(raw, record).trials);
      case 'SOC':
        return socTrialsToOnsets(_soc(raw, record).trials);
      case 'RAVEN':
        return ravenTrialsToOnsets(_raven(raw, record).trials);
      default:
        return null;
    }
  }

  static ParadigmDisplayReportModel _build(
    String code,
    Map<String, dynamic> raw,
    SessionDataRecord record,
    ParadigmDisplayEegResult? eeg,
    String? err,
  ) {
    switch (code) {
      case 'PHQ9':
      case 'GAD7':
        final report = asMap(raw['report']);
        return ParadigmDisplayReportModel(
          title: '${record.paradigmTitle} 报告',
          appBarTitle: record.paradigmTitle,
          startTimeMs: record.startTime?.millisecondsSinceEpoch ??
              record.endTime?.millisecondsSinceEpoch ??
              0,
          endReason: '量表完成',
          subjectName: record.subjectName,
          radarAxes: const [],
          insightPrimary: asStr(report['desc']),
          insightEeg: '自评量表不计算范式正确率、反应时或 ERP。',
          outcomeTitle: '量表结果',
          outcomes: const [],
          miniMetrics: [
            (
              '总分',
              '${report['totalScore'] ?? '—'}/${report['maxScore'] ?? '—'}'
            ),
            ('症状分级', asStr(report['severityLevel'], '—')),
            (
              '已答题数',
              '${(raw['question_scores'] as List? ?? report['questionScores'] as List? ?? const []).length}'
            ),
          ],
          focusErpLabel: '',
          controlErpLabel: '',
          eegResult: null,
          eegProcessingError: null,
        );
      case 'STROOP':
        return buildStroopReportModel(
          report: _stroop(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'GONOGO':
        return buildGonogoReportModel(
          report: _gonogo(raw, record),
          endReason: _endReason,
          eegProcessingError: err,
          eegResult: eeg,
        );
      case 'SST':
        return buildSstReportModel(
          report: _sst(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'FLANKER':
        return buildFlankerReportModel(
          report: _flanker(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'WCST':
        return buildWcstReportModel(
          report: _wcst(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'NBACK':
        return buildNbackReportModel(
          report: _nback(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'SWM':
        return buildSwmReportModel(
          report: _swm(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'PAL':
        return buildPalReportModel(
          report: _pal(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'DMS':
        return buildDmsReportModel(
          report: _dms(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'RVP':
        return buildRvpReportModel(
          report: _rvp(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'MOT':
        return buildMotReportModel(
          report: _mot(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'DOTPROBE':
        return buildDotProbeReportModel(
          report: _dotprobe(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'TMT':
        return buildTmtReportModel(
          report: _tmt(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'IGT':
        return buildIgtReportModel(
          report: _igt(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'CGT':
        return buildCgtReportModel(
          report: _cgt(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'RT':
        return buildRtReportModel(
          report: _rt(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'MOTOR':
        return buildMotorReportModel(
          report: _motor(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'SOC':
        return buildSocReportModel(
          report: _soc(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      case 'RAVEN':
        return buildRavenReportModel(
          report: _raven(raw, record),
          eegResult: eeg,
          eegProcessingError: err,
          endReason: _endReason,
        );
      default:
        return _generic(record, raw, eeg, err);
    }
  }

  static _Hdr _hdr(Map<String, dynamic> raw, SessionDataRecord record) {
    return _Hdr(
      recordId: asStr(raw['record_id'] ?? raw['id'], record.id),
      guineaPigId: asStrN(raw['guinea_pig_id']) ?? record.guineaPigId,
      sessionId: asStrN(raw['session_id']) ?? record.sessionId,
      startTime: asInt(
        raw['start_time'],
        record.startTime?.millisecondsSinceEpoch ?? 0,
      ),
      endTime: asInt(
        raw['end_time'],
        record.endTime?.millisecondsSinceEpoch ?? 0,
      ),
      sessionMeta: asMap(
        raw['session_meta'] ?? raw['sessionMeta'] ?? raw['meta'],
      ),
      trials: trialMaps(raw),
    );
  }

  static StroopReportData _stroop(
      Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_stroopTrial).toList();
    return StroopReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      practiceTrials: asInt(
        raw['practice_trials'],
        trials.where((t) => t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      summaryByCondition:
          StroopBehaviorController.computeSummaryByCondition(trials),
      interferenceRtMs: asDoubleN(raw['interference_rt_ms']) ??
          StroopBehaviorController.computeInterferenceRt(trials),
    );
  }

  static StroopTrialData _stroopTrial(Map<String, dynamic> m) =>
      StroopTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        colorCount: asInt(m['colorCount'], 4),
        condition: asStr(m['condition'], 'congruent'),
        word: asStr(m['word']),
        wordColorId: asStr(m['wordColorId']),
        inkColorId: asStr(m['inkColorId']),
        responseColorId: asStrN(m['responseColorId']),
        isCorrect: asBool(m['isCorrect']),
        isMiss: asBool(m['isMiss']),
        fixationOnset: asIntN(m['fixationOnset']),
        stimulusOnset: asInt(m['stimulusOnset']),
        stimulusOffset: asIntN(m['stimulusOffset']),
        responseOnset: asIntN(m['responseOnset']),
        trialEnd: asInt(m['trialEnd']),
        rt: asIntN(m['rt']),
        trialSeed: asInt(m['trialSeed']),
        outcomeLabel: asStr(m['outcomeLabel']),
        stimulusOffsetSource:
            asStr(m['stimulusOffsetSource'], 'legacy_unknown'),
        actualStimulusDurationMs: asIntN(m['actualStimulusDurationMs']),
        phaseMarkers: asMapList(m['phaseMarkers'])
            .map((e) => StroopPhaseMarker(
                  phase: asStr(e['phase']),
                  onsetMs: asInt(e['onsetMs']),
                  meta: e['meta'] is Map ? asMap(e['meta']) : null,
                ))
            .toList(),
      );

  static GonogoReportData _gonogo(
      Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_gonogoTrial).toList();
    return GonogoReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      practiceTrials: asInt(
        raw['practice_trials'],
        trials.where((t) => t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      summaryByCondition:
          GonogoBehaviorController.computeSummaryByCondition(trials),
    );
  }

  static GonogoTrialData _gonogoTrial(Map<String, dynamic> m) {
    final condition = asStr(m['condition'], 'go');
    final isGo = m.containsKey('isGo')
        ? asBool(m['isGo'])
        : condition.toLowerCase() != 'nogo' && condition != 'no-go';
    return GonogoTrialData(
      trialIndex: asInt(m['trialIndex']),
      blockIndex: asInt(m['blockIndex'], 1),
      isPractice: asBool(m['isPractice']),
      noGoPercent: asInt(m['noGoPercent'], 20),
      condition: condition,
      isGo: isGo,
      userResponded: asBool(m['userResponded']),
      isCorrect: asBool(m['isCorrect']),
      isMiss: asBool(m['isMiss']),
      fixationOnset: asIntN(m['fixationOnset']),
      stimulusOnset: asInt(m['stimulusOnset']),
      stimulusOffset: asIntN(m['stimulusOffset']),
      stimulusOffsetSource: asStr(m['stimulusOffsetSource'], 'legacy_unknown'),
      responseOnset: asIntN(m['responseOnset']),
      trialEnd: asInt(m['trialEnd']),
      rt: asIntN(m['rt']),
      trialSeed: asInt(m['trialSeed']),
      outcomeLabel: asStrN(m['outcomeLabel']),
      responseCount:
          asInt(m['responseCount'], asBool(m['userResponded']) ? 1 : 0),
      actualStimulusDurationMs: asIntN(m['actualStimulusDurationMs']),
      onsetToOnsetMs: asIntN(m['onsetToOnsetMs']),
      phaseMarkers: asMapList(m['phaseMarkers'])
          .map((e) => GonogoPhaseMarker(
                phase: asStr(e['phase']),
                onsetMs: asInt(e['onsetMs']),
                meta: e['meta'] is Map ? asMap(e['meta']) : null,
              ))
          .toList(),
    );
  }

  static SSTReportData _sst(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_sstTrial).toList();
    return SSTBehaviorController().calculateMetrics(
      trials: trials,
      totalBlocks: asInt(raw['total_blocks'], 1),
      initialSsd: asInt(raw['initial_ssd'], 250),
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
    );
  }

  static SSTTrialData _sstTrial(Map<String, dynamic> m) => SSTTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        condition: asStr(m['condition'], 'Go'),
        ssd: asInt(m['ssd']),
        startTime: asInt(m['startTime']),
        triggerTime: asInt(m['triggerTime']),
        rt: asIntN(m['rt']),
        userChoice: asStrN(m['userChoice']),
        isCorrect: asBool(m['isCorrect']),
        outcome: asStr(m['outcome'], 'goCorrect'),
      );

  static FlankerReportData _flanker(
    Map<String, dynamic> raw,
    SessionDataRecord r,
  ) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_flankerTrial).toList();
    return FlankerReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      practiceTrials: asInt(
        raw['practice_trials'],
        trials.where((t) => t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      summaryByCondition:
          FlankerBehaviorController.computeSummaryByCondition(trials),
      interferenceRtMs: asDoubleN(raw['interference_rt_ms']) ??
          FlankerBehaviorController.computeInterferenceRt(trials),
    );
  }

  static FlankerTrialData _flankerTrial(Map<String, dynamic> m) =>
      FlankerTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        soaMs: asInt(m['soaMs']),
        condition: asStr(m['condition'], 'congruent'),
        centerDirection: asStr(m['centerDirection'], 'left'),
        arrowPattern: asStr(m['arrowPattern']),
        responseDirection: asStrN(m['responseDirection']),
        isCorrect: asBool(m['isCorrect']),
        isMiss: asBool(m['isMiss']),
        fixationOnset: asIntN(m['fixationOnset']),
        stimulusOnset: asInt(m['stimulusOnset']),
        responseOnset: asIntN(m['responseOnset']),
        trialEnd: asInt(m['trialEnd']),
        rt: asIntN(m['rt']),
        trialSeed: asInt(m['trialSeed']),
      );

  static WcstReportData _wcst(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_wcstTrial).toList();
    final correct = trials.where((t) => t.isCorrect).length;
    return WcstReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      categoriesCompleted: asInt(raw['categories_completed']),
      perseverativeErrors: asInt(raw['perseverative_errors']),
      accuracy: asDouble(
        raw['accuracy'],
        trials.isEmpty ? 0 : correct / trials.length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
    );
  }

  static WcstTrialData _wcstTrial(Map<String, dynamic> m) => WcstTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        cardIndex: asInt(m['cardIndex']),
        rule: asStr(m['rule']),
        keyIndex: asInt(m['keyIndex']),
        isCorrect: asBool(m['isCorrect']),
        isPerseverative: asBool(m['isPerseverative']),
        cardOnset: asIntN(m['cardOnset']),
        responseOnset: asIntN(m['responseOnset']),
        feedbackOnset: asIntN(m['feedbackOnset']),
        feedbackOffset: asIntN(m['feedbackOffset']),
        feedbackEnd: asIntN(m['feedbackEnd']),
        trialEnd: asIntN(m['trialEnd']),
        rt: asIntN(m['rt']),
        previousRule: asStrN(m['previousRule']),
        nextRule: asStr(m['nextRule'], asStr(m['rule'])),
        ruleSwitched: asBool(m['ruleSwitched']),
        categoryIndexBefore: asInt(m['categoryIndexBefore'], 1),
        categoriesCompletedAfter: asInt(m['categoriesCompletedAfter']),
        consecutiveCorrectBefore: asInt(m['consecutiveCorrectBefore']),
        consecutiveCorrectAfter: asInt(m['consecutiveCorrectAfter']),
        responseCard: asMap(m['responseCard']),
        selectedKeyCard: asMap(m['selectedKeyCard']),
        matchingDimensions: (m['matchingDimensions'] as List?)
                ?.map((e) => e.toString())
                .toList(growable: false) ??
            const [],
        deckSeed: asInt(m['deckSeed']),
        feedbackShown: asBool(m['feedbackShown'], true),
        phaseMarkers: asMapList(m['phaseMarkers'])
            .map((e) => WcstPhaseMarker(
                  phase: asStr(e['phase']),
                  onsetMs: asInt(e['onsetMs']),
                  meta: e['meta'] is Map ? asMap(e['meta']) : null,
                ))
            .toList(),
      );

  static NbackReportData _nback(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_nbackTrial).toList();
    return NbackReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      practiceTrials: asInt(
        raw['practice_trials'],
        trials.where((t) => t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      summaryByCondition:
          NbackBehaviorController.computeSummaryByCondition(trials),
    );
  }

  static NbackTrialData _nbackTrial(Map<String, dynamic> m) => NbackTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        nLevel: asInt(m['nLevel'], 2),
        condition: asStr(m['condition'], 'target'),
        letter: asStr(m['letter'], 'A'),
        isTarget: asBool(m['isTarget']),
        userResponded: asBool(m['userResponded']),
        isCorrect: asBool(m['isCorrect']),
        fixationOnset: asIntN(m['fixationOnset']),
        stimulusOnset: asInt(m['stimulusOnset']),
        stimulusOffset: asIntN(m['stimulusOffset']),
        responseOnset: asIntN(m['responseOnset']),
        trialEnd: asInt(m['trialEnd']),
        rt: asIntN(m['rt']),
        trialSeed: asInt(m['trialSeed']),
        segmentIndex: asInt(m['segmentIndex']),
        positionInSegment: asInt(m['positionInSegment']),
        lureType: asStr(m['lureType'], 'legacy_unknown'),
        lureDistance: asIntN(m['lureDistance']),
        comparisonLetter: asStrN(m['comparisonLetter']),
        outcomeLabel: asStr(m['outcomeLabel']),
        soaFromPreviousMs: asIntN(m['soaFromPreviousMs']),
        scheduledStimulusOnsetIntervalMs:
            asInt(m['scheduledStimulusOnsetIntervalMs']),
        actualStimulusDurationMs: asIntN(m['actualStimulusDurationMs']),
        responseTerminatedTrial: asBool(m['responseTerminatedTrial'], true),
        phaseMarkers: asMapList(m['phaseMarkers'])
            .map((e) => NbackPhaseMarker(
                  phase: asStr(e['phase']),
                  onsetMs: asInt(e['onsetMs']),
                  meta: e['meta'] is Map ? asMap(e['meta']) : null,
                ))
            .toList(),
      );

  static SwmReportData _swm(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_swmTrial).toList();
    return SwmBehaviorController.buildReport(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId ?? '',
      startTime: h.startTime,
      endTime: h.endTime,
      sessionMeta: h.sessionMeta,
      trials: trials,
    );
  }

  static SwmTrialData _swmTrial(Map<String, dynamic> m) => SwmTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        problemIndex: asInt(m['problemIndex']),
        isPractice: asBool(m['isPractice']),
        boxCount: asInt(m['boxCount'], 4),
        tokensRequired: asInt(m['tokensRequired'], 1),
        tokensFound: asInt(m['tokensFound']),
        withinErrors: asInt(m['withinErrors']),
        betweenErrors: asInt(m['betweenErrors']),
        doubleErrors: asInt(m['doubleErrors']),
        totalErrors: asIntN(m['totalErrors']),
        strategyScore: asInt(m['strategyScore']),
        completed: asBool(m['completed']),
        timedOut: asBool(m['timedOut']),
        fixationOnset: asIntN(m['fixationOnset']),
        searchDisplayOnset: asIntN(m['searchDisplayOnset'] ?? m['searchOnset']),
        firstTouchOnset: asIntN(m['firstTouchOnset']),
        trialEnd: asInt(m['trialEnd']),
        durationMs: asIntN(m['durationMs']),
        trialSeed: asInt(m['trialSeed']),
        touches: asMapList(m['touches'])
            .map((e) => SwmTouchRecord(
                  boxIndex: asInt(e['boxIndex']),
                  timestampMs: asInt(e['timestampMs']),
                  outcome: asStr(e['outcome']),
                  searchIndex: asIntN(e['searchIndex']),
                  tokenIndex: asIntN(e['tokenIndex']),
                  isSearchStart: asBool(e['isSearchStart']),
                ))
            .toList(),
        phaseMarkers: asMapList(m['phaseMarkers'])
            .map((e) => SwmPhaseMarker(
                  phase: asStr(e['phase']),
                  onsetMs: asInt(e['onsetMs']),
                  meta: e['meta'] is Map ? asMap(e['meta']) : null,
                ))
            .toList(),
        boxPositions: (m['boxPositions'] as List? ?? const [])
            .whereType<List>()
            .map((e) => e.map((v) => asDouble(v)).toList())
            .toList(),
        boxColorsArgb: asIntList(m['boxColorsArgb']),
        tokenBoxSequence: asIntList(m['tokenBoxSequence']),
        searchStartBoxes: asIntList(m['searchStartBoxes']),
      );

  static PalReportData _pal(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_palTrial).toList();
    final stageAttempts = asMapList(
      raw['stage_attempt_data'] ?? raw['stageAttempts'],
    ).map(PalStageAttemptData.fromJson).toList();
    return PalReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      stageAttempts: stageAttempts,
      summary: asMap(raw['summary']),
      accuracy: asDoubleN(raw['accuracy']) ??
          PalBehaviorController.computeAccuracy(trials),
    );
  }

  static PalTrialData _palTrial(Map<String, dynamic> m) => PalTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        stageId: asStr(m['stageId']),
        stageAttemptId: asStr(m['stageAttemptId']),
        stageIndexInBlock: asInt(m['stageIndexInBlock']),
        patternCount: asInt(m['patternCount'] ?? m['pairCount'], 2),
        boxCount: asInt(
          m['boxCount'],
          asInt(m['pairCount'], 2) * 2,
        ),
        attemptIndex: asInt(m['attemptIndex'], 1),
        recallOrderIndex: asInt(
          m['recallOrderIndex'] ?? m['recallIndexInStage'],
        ),
        patternId: asInt(m['patternId'] ?? m['recallIndexInStage']),
        patternSeed: asInt(m['patternSeed'] ?? m['trialSeed']),
        correctBoxIndex: asInt(m['correctBoxIndex']),
        selectedBoxIndex: asIntN(m['selectedBoxIndex']),
        isCorrect: asBool(m['isCorrect']),
        isMiss: asBool(m['isMiss']),
        fixationOnset: asIntN(m['fixationOnset']),
        encodingOnset: asIntN(m['encodingOnset']),
        encodingEndOnset: asIntN(m['encodingEndOnset']),
        retentionOnset: asIntN(m['retentionOnset']),
        recallOnset: asIntN(m['recallOnset']),
        responseEnabledOnset: asIntN(m['responseEnabledOnset']),
        responseOnset: asIntN(m['responseOnset']),
        feedbackOnset: asIntN(m['feedbackOnset']),
        trialEnd: asInt(m['trialEnd']),
        rt: asIntN(m['rt']),
        decisionRt: asIntN(m['decisionRt']),
        stageSeed: asInt(m['stageSeed'] ?? m['trialSeed']),
        patternVisualSpecification: asMap(m['patternVisualSpecification']),
        phaseMarkers:
            asMapList(m['phaseMarkers']).map(PalPhaseMarker.fromJson).toList(),
      );

  static DmsReportData _dms(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_dmsTrial).toList();
    return DmsReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      practiceTrials: asInt(
        raw['practice_trials'],
        trials.where((t) => t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      summaryByCondition:
          DmsBehaviorController.computeSummaryByCondition(trials),
    );
  }

  static DmsTrialData _dmsTrial(Map<String, dynamic> m) => DmsTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        delaySec: asInt(m['delaySec']),
        condition: asStr(m['condition'], 'match'),
        gridMode: asStr(m['gridMode']),
        nonMatchDifficulty: asStr(m['nonMatchDifficulty']),
        sampleCells: asMapList(m['sampleCells']),
        testCells: asMapList(m['testCells']),
        sampleShape: asStr(m['sampleShape']),
        sampleColor: asInt(m['sampleColor']),
        testShape: asStr(m['testShape']),
        testColor: asInt(m['testColor']),
        isMatch: asBool(m['isMatch']),
        userSaidMatch:
            m['userSaidMatch'] == null ? null : asBool(m['userSaidMatch']),
        isCorrect: asBool(m['isCorrect']),
        isMiss: asBool(m['isMiss']),
        fixationOnset: asIntN(m['fixationOnset']),
        sampleOnset: asIntN(m['sampleOnset']),
        sampleOffset: asIntN(m['sampleOffset']),
        testOnset: asIntN(m['testOnset']),
        responseOnset: asIntN(m['responseOnset']),
        trialEnd: asInt(m['trialEnd']),
        rt: asIntN(m['rt']),
        trialSeed: asInt(m['trialSeed']),
      );

  static RvpReportData _rvp(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_rvpTrial).toList();
    final hits = asInt(
      raw['hit_count'],
      trials.where((t) => t.trialType == 'hit').length,
    );
    final misses = asInt(
      raw['miss_count'],
      trials.where((t) => t.trialType == 'miss').length,
    );
    final fa = asInt(
      raw['false_alarm_count'],
      trials.where((t) => t.trialType == 'false_alarm').length,
    );
    return RvpReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalDigits: asInt(raw['total_digits'], trials.length),
      anchorCount: hits + misses,
      hitCount: hits,
      missCount: misses,
      falseAlarmCount: fa,
      correctRejectionCount: asInt(
        raw['correct_rejection_count'],
        trials.where((t) => t.trialType == 'correct_rejection').length,
      ),
      totalBlocks: asInt(raw['total_blocks'], 1),
      sessionMeta: h.sessionMeta,
      trials: trials,
    );
  }

  static RvpTrialData _rvpTrial(Map<String, dynamic> m) => RvpTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        trialType: asStr(m['trialType'], 'hit'),
        targetSequenceKey: asStrN(m['targetSequenceKey']),
        anchorDigit: asInt(m['anchorDigit']),
        digitOnset: asIntN(m['digitOnset']),
        digitOffset: asIntN(m['digitOffset']),
        responseOnset: asIntN(m['responseOnset']),
        trialEnd: asIntN(m['trialEnd']),
        rt: asIntN(m['rt']),
        globalDigitIndex: asInt(m['globalDigitIndex']),
        segmentIndex: asInt(m['segmentIndex']),
        positionInSegment: asInt(m['positionInSegment']),
        sequenceWindowKey: asStrN(m['sequenceWindowKey']),
        isScorableSequence: m.containsKey('isScorableSequence')
            ? asBool(m['isScorableSequence'])
            : null,
        digit: asIntN(m['digit']),
        targetSequenceHit: asInt(m['targetSequenceHit']),
        isTargetAnchor: m.containsKey('isTargetAnchor')
            ? asBool(m['isTargetAnchor'])
            : null,
        soaMs: asInt(m['soaMs']),
        digitDisplayMs: asInt(m['digitDisplayMs']),
        isiDurationMs: asInt(m['isiDurationMs']),
        streamSeed: asInt(m['streamSeed']),
        actualSoaMs: asIntN(m['actualSoaMs']),
        responseOnsets: asIntList(m['responseOnsets']),
        phaseMarkers: asMapList(m['phaseMarkers'])
            .map((e) => RvpPhaseMarker(
                  phase: asStr(e['phase']),
                  onsetMs: asInt(e['onsetMs']),
                  meta: e['meta'] is Map ? asMap(e['meta']) : null,
                ))
            .toList(),
      );

  static MOTReportData _mot(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_motTrial).toList();
    return MOTReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      practiceTrials: asInt(
        raw['practice_trials'],
        trials.where((t) => t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      summaryByLoad: MOTBehaviorController.computeSummaryByLoad(trials),
    );
  }

  static MOTTrialData _motTrial(Map<String, dynamic> m) => MOTTrialData(
        trialIndex: asInt(m['trialIndex']),
        targetLoad: asInt(m['targetLoad'], 2),
        isPractice: asBool(m['isPractice']),
        targetBallIds: asIntList(m['targetBallIds']),
        selectedBallIds: asIntList(m['selectedBallIds']),
        correctCount: asInt(m['correctCount']),
        accuracy: asDouble(m['accuracy']),
        fixationOnset: asIntN(m['fixationOnset']),
        fixationOffset: asIntN(m['fixationOffset']),
        cueOnset: asInt(m['cueOnset']),
        cueOffset: asInt(m['cueOffset']),
        motionOnset: asInt(m['motionOnset']),
        motionOffset: asInt(m['motionOffset']),
        firstClickOnset: asIntN(m['firstClickOnset']),
        confirmOnset: asIntN(m['confirmOnset']),
        trialEnd: asInt(m['trialEnd']),
        rt: asIntN(m['rt']),
        trialSeed: asInt(m['trialSeed']),
        clicks: asMapList(m['clicks'])
            .map((e) => MOTTrialClickData(
                  time: asInt(e['time']),
                  ballId: asInt(e['ballId']),
                  selected: asBool(e['selected']),
                ))
            .toList(),
        trajectorySampleIntervalMs: asInt(m['trajectorySampleIntervalMs'], 50),
        physicsVersion: asStr(m['physicsVersion'], 'legacy_unknown'),
        playArea: asMap(m['playArea']),
        trajectory: asMapList(m['trajectory'])
            .map((frame) => MOTTrajectoryFrameData(
                  epochMs: asInt(frame['epochMs']),
                  timeFromMotionOnsetMs: asInt(frame['timeFromMotionOnsetMs']),
                  balls: asMapList(frame['balls'])
                      .map((ball) => MOTBallStateData(
                            ballId: asInt(ball['ballId']),
                            xNorm: asDouble(ball['xNorm']),
                            yNorm: asDouble(ball['yNorm']),
                            vxNormPerSec: asDouble(ball['vxNormPerSec']),
                            vyNormPerSec: asDouble(ball['vyNormPerSec']),
                          ))
                      .toList(),
                ))
            .toList(),
      );

  static DotProbeReportData _dotprobe(
    Map<String, dynamic> raw,
    SessionDataRecord r,
  ) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_dotprobeTrial).toList();
    return DotProbeReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      practiceTrials: asInt(
        raw['practice_trials'],
        trials.where((t) => t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      summaryByCondition:
          DotProbeBehaviorController.computeSummaryByCondition(trials),
      attentionBiasRtMs: asDoubleN(raw['attention_bias_rt_ms']) ??
          DotProbeBehaviorController.computeAttentionBiasRt(trials),
      attentionBiasByPairType:
          DotProbeBehaviorController.computeAttentionBiasByPairType(trials),
    );
  }

  static DotProbeTrialData _dotprobeTrial(Map<String, dynamic> m) =>
      DotProbeTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        stimDurationMs: asInt(m['stimDurationMs'], 500),
        condition: asStr(m['condition'], 'congruent'),
        emotionalWord: asStr(m['emotionalWord']),
        neutralWord: asStr(m['neutralWord']),
        emotionalSide: asStr(m['emotionalSide'], 'left'),
        probeSide: asStr(m['probeSide'], 'left'),
        responseSide: asStrN(m['responseSide']),
        isCorrect: asBool(m['isCorrect']),
        isMiss: asBool(m['isMiss']),
        fixationOnset: asIntN(m['fixationOnset']),
        stimulusOnset: asIntN(m['stimulusOnset']),
        stimulusOffset: asIntN(m['stimulusOffset']),
        probeOnset: asIntN(m['probeOnset']),
        probeOffset: asIntN(m['probeOffset']),
        responseOnset: asIntN(m['responseOnset']),
        trialEnd: asInt(m['trialEnd']),
        rt: asIntN(m['rt']),
        trialSeed: asInt(m['trialSeed']),
        pairId: asStr(m['pairId'], 'generic'),
        pairType: asStr(m['pairType'], 'generic_emotional'),
        stimulusSetId: asStr(m['stimulusSetId'], 'generic_v1'),
      );

  static TmtReportData _tmt(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_tmtTrial).toList();
    return TmtReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      sessionMeta: h.sessionMeta,
      trials: trials,
    );
  }

  static TmtTrialData _tmtTrial(Map<String, dynamic> m) => TmtTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        part: asStr(m['part'], 'A'),
        nodeCount: asInt(m['nodeCount'], 25),
        errorCount: asInt(m['errorCount']),
        totalDurationMs: asInt(m['totalDurationMs']),
        trialStartMs: asInt(m['trialStartMs']),
        trialEndMs: asInt(m['trialEndMs']),
        layoutSeed: asInt(m['layoutSeed']),
        clicks: const [],
      );

  static IgtReportData _igt(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_igtTrial).toList();
    final good = trials.where((t) => !t.isBadDeck).length;
    final bad = trials.where((t) => t.isBadDeck).length;
    return IgtReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalChoices: asInt(raw['total_choices'], trials.length),
      finalBalance: asInt(raw['final_balance']),
      badDeckChoices: asInt(raw['bad_deck_choices'], bad),
      goodDeckChoices: asInt(raw['good_deck_choices'], good),
      sessionMeta: h.sessionMeta,
      trials: trials,
    );
  }

  static IgtTrialData _igtTrial(Map<String, dynamic> m) => IgtTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        deckId: asStr(m['deckId'], 'A'),
        isBadDeck: asBool(m['isBadDeck']),
        netChange: asInt(m['netChange']),
        balanceAfter: asInt(m['balanceAfter']),
        penaltyClarity: asDouble(m['penaltyClarity']),
        rewardAmount: asInt(m['rewardAmount']),
        penaltyAmount: asInt(m['penaltyAmount']),
        deckDrawIndex: asInt(m['deckDrawIndex']),
        choiceOnset: asIntN(m['choiceOnset']),
        feedbackOnset: asIntN(m['feedbackOnset']),
        feedbackEnd: asIntN(m['feedbackEnd']),
      );

  static CgtReportData _cgt(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_cgtTrial).toList();
    return CgtReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      finalPoints: asInt(
        raw['final_points'],
        trials.isEmpty ? 0 : trials.last.pointsAfter,
      ),
      assessmentBlockFinalPoints: asMap(raw['assessment_block_final_points'])
          .map((key, value) => MapEntry(asInt(key), asInt(value))),
    );
  }

  static CgtTrialData _cgtTrial(Map<String, dynamic> m) => CgtTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        assessmentBlockIndex: asInt(m['assessmentBlockIndex']),
        isPractice: asBool(m['isPractice']),
        redCount: asInt(m['redCount']),
        blueCount: asInt(m['blueCount']),
        tokenBoxIndex: asInt(m['tokenBoxIndex'], -1),
        winningColor: asStr(m['winningColor'], 'red'),
        betAmount: asIntN(m['betAmount']),
        betPercent: asIntN(m['betPercent']),
        betOptionIndex: asIntN(m['betOptionIndex']),
        betAscending: asBool(m['betAscending'], true),
        autoSelectedBet: asBool(m['autoSelectedBet']),
        availableBetPercents: asIntList(m['availableBetPercents']),
        chosenColor: asStrN(m['chosenColor']),
        won: m['won'] == null ? null : asBool(m['won']),
        pointsAfter: asInt(m['pointsAfter']),
        pointsBefore: asInt(m['pointsBefore']),
        isMiss: asBool(m['isMiss']),
        fixationOnset: asIntN(m['fixationOnset']),
        decisionOnset: asIntN(m['decisionOnset']),
        colorResponseOnset: asIntN(m['colorResponseOnset']),
        bettingOnset: asIntN(m['bettingOnset']),
        responseOnset: asIntN(m['responseOnset']),
        outcomeOnset: asIntN(m['outcomeOnset']),
        outcomeOffset: asIntN(m['outcomeOffset']),
        trialEnd: asInt(m['trialEnd']),
        rt: asIntN(m['rt']),
        colorDecisionRt: asIntN(m['colorDecisionRt']),
        betDecisionRt: asIntN(m['betDecisionRt']),
        trialSeed: asInt(m['trialSeed']),
        majorityColor: asStrN(m['majorityColor']),
        choseMajority:
            m['choseMajority'] == null ? null : asBool(m['choseMajority']),
        chosenProbability: asDoubleN(m['chosenProbability']),
        phaseMarkers: asMapList(m['phaseMarkers'])
            .map((e) => CgtPhaseMarker(
                  phase: asStr(e['phase']),
                  onsetMs: asInt(e['onsetMs']),
                  meta: e['meta'] is Map ? asMap(e['meta']) : null,
                ))
            .toList(),
      );

  static RtReportData _rt(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_rtTrial).toList();
    return RtReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      rtMeanMs: asDoubleN(raw['rt_mean_ms']) ??
          RtBehaviorController.computeRtMean(trials),
    );
  }

  static RtTrialData _rtTrial(Map<String, dynamic> m) => RtTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        foreperiodMs: asInt(m['foreperiodMs']),
        fixationOnset: asIntN(m['fixationOnset']),
        stimulusOnset: asIntN(m['stimulusOnset']),
        responseOnset: asIntN(m['responseOnset']),
        trialEnd: asInt(m['trialEnd']),
        rt: asIntN(m['rt']),
        isMiss: asBool(m['isMiss']),
        isPremature: asBool(m['isPremature']),
        difficultyLevel: asInt(m['difficultyLevel'], 1),
        stimulusSlot: asIntN(m['stimulusSlot']),
        responseSlot: asIntN(m['responseSlot']),
        trialSeed: asInt(m['trialSeed']),
      );

  static MotorReportData _motor(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_motorTrial).toList();
    return MotorReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      hitRate: MotorBehaviorController.hitRate(trials),
      rtMeanMs: MotorBehaviorController.rtMean(trials),
      meanSpatialErrorPx: MotorBehaviorController.meanSpatialErrorPx(trials),
    );
  }

  static MotorTrialData _motorTrial(Map<String, dynamic> m) => MotorTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        difficultyLevel: asInt(m['difficultyLevel'], 1),
        targetNormX: asDouble(m['targetNormX']),
        targetNormY: asDouble(m['targetNormY']),
        targetDiameterDp: asDouble(m['targetDiameterDp'], 24),
        touchNormX: asDoubleN(m['touchNormX']),
        touchNormY: asDoubleN(m['touchNormY']),
        distancePx: asDoubleN(m['distancePx']),
        isHit: asBool(m['isHit']),
        fixationOnset: asIntN(m['fixationOnset']),
        stimulusOnset: asIntN(m['stimulusOnset']),
        responseOnset: asIntN(m['responseOnset']),
        trialEnd: asInt(m['trialEnd']),
        rt: asIntN(m['rt']),
        trialSeed: asInt(m['trialSeed']),
      );

  static SocReportData _soc(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_socTrial).toList();
    return SocReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      meanExcessMoves: asDoubleN(raw['mean_excess_moves']) ??
          SocBehaviorController.computeMeanExcessMoves(trials),
    );
  }

  static SocTrialData _socTrial(Map<String, dynamic> m) => SocTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        problemIndex: asInt(m['problemIndex']),
        minMoves: asInt(m['minMoves'], 2),
        moveCount: asInt(m['moveCount']),
        illegalMoveAttempts: asInt(m['illegalMoveAttempts']),
        excessMoves: asIntN(m['excessMoves']),
        solved: asBool(m['solved']),
        timedOut: asBool(m['timedOut']),
        fixationOnset: asIntN(m['fixationOnset']),
        problemOnset: asIntN(m['problemOnset']),
        firstMoveOnset: asIntN(m['firstMoveOnset']),
        solveOnset: asIntN(m['solveOnset']),
        trialEnd: asInt(m['trialEnd']),
        solveTimeMs: asIntN(m['solveTimeMs']),
        trialSeed: asInt(m['trialSeed']),
      );

  static RavenReportData _raven(Map<String, dynamic> raw, SessionDataRecord r) {
    final h = _hdr(raw, r);
    final trials = h.trials.map(_ravenTrial).toList();
    return RavenReportData(
      recordId: h.recordId,
      guineaPigId: h.guineaPigId,
      sessionId: h.sessionId,
      startTime: h.startTime,
      endTime: h.endTime,
      totalTrials: asInt(raw['total_trials'], trials.length),
      formalTrials: asInt(
        raw['formal_trials'],
        trials.where((t) => !t.isPractice).length,
      ),
      sessionMeta: h.sessionMeta,
      trials: trials,
      accuracy: asDoubleN(raw['accuracy']) ??
          RavenBehaviorController.computeAccuracy(trials),
    );
  }

  static RavenTrialData _ravenTrial(Map<String, dynamic> m) => RavenTrialData(
        trialIndex: asInt(m['trialIndex']),
        blockIndex: asInt(m['blockIndex'], 1),
        isPractice: asBool(m['isPractice']),
        itemIndex: asInt(m['itemIndex']),
        difficulty: asInt(m['difficulty']),
        correctChoice: asInt(m['correctChoice']),
        selectedChoice: asIntN(m['selectedChoice']),
        isCorrect: asBool(m['isCorrect']),
        isMiss: asBool(m['isMiss']),
        fixationOnset: asIntN(m['fixationOnset']),
        stimulusOnset: asIntN(m['stimulusOnset']),
        responseOnset: asIntN(m['responseOnset']),
        trialEnd: asInt(m['trialEnd']),
        rt: asIntN(m['rt']),
        trialSeed: asInt(m['trialSeed']),
        protocolId: m['protocolId']?.toString() ?? 'legacy_unknown',
        generatorVersion: m['generatorVersion']?.toString() ?? 'legacy_unknown',
        itemId: m['itemId']?.toString() ?? '',
        setLabel: m['setLabel']?.toString() ?? '',
        withinSetIndex: asInt(m['withinSetIndex']),
        matrixDimension: asInt(m['matrixDimension'], 3),
        choiceCount: asInt(m['choiceCount'], 6),
        logicRules: (m['logicRules'] as List?)
                ?.map((e) => e.toString())
                .toList(growable: false) ??
            const [],
        activeAttributes: (m['activeAttributes'] as List?)
                ?.map((e) => e.toString())
                .toList(growable: false) ??
            const [],
        configuration: m['configuration']?.toString() ?? 'legacy_unknown',
        itemSeed: asInt(m['itemSeed'], asInt(m['trialSeed'])),
        stimulusSignature: m['stimulusSignature']?.toString() ?? '',
        itemSpecification: asMap(m['itemSpecification']),
        phaseMarkers: asMapList(m['phaseMarkers'])
            .map((e) => RavenPhaseMarker(
                  phase: asStr(e['phase']),
                  onsetMs: asInt(e['onsetMs']),
                  meta: e['meta'] is Map ? asMap(e['meta']) : null,
                ))
            .toList(),
      );

  static ParadigmDisplayReportModel _generic(
    SessionDataRecord record,
    Map<String, dynamic> raw, [
    ParadigmDisplayEegResult? eeg,
    String? eegErr,
  ]) {
    final trials = trialMaps(raw);
    final formal = trials.where((t) => !asBool(t['isPractice'])).toList();
    final pool = formal.isEmpty ? trials : formal;
    final correct = pool.where((t) => asBool(t['isCorrect'])).length;
    final acc = pool.isEmpty ? 0.0 : correct / pool.length;
    final rts = pool
        .map((t) => asDoubleN(t['rt']))
        .whereType<double>()
        .where((v) => v > 0)
        .toList();
    final med = medianOf(rts);
    final cv = cvOf(rts);
    final missRate = pool.isEmpty
        ? 0.0
        : pool.where((t) => asBool(t['isMiss'])).length / pool.length;
    final omissionControl = 1.0 - missRate;
    final axes = [
      DisplayRadarAxis(
        label: '反应准确',
        score: referencePercentile(acc, mean: 0.85, sd: 0.10),
      ),
      DisplayRadarAxis(
        label: '处理速度',
        score: referencePercentile(
          med <= 0 ? 500 : med,
          mean: 500,
          sd: 120,
          higherIsBetter: false,
        ),
      ),
      DisplayRadarAxis(
        label: '表现稳定',
        score: referencePercentile(
          cv <= 0 ? 0.22 : cv,
          mean: 0.22,
          sd: 0.07,
          higherIsBetter: false,
        ),
      ),
      DisplayRadarAxis(
        label: '漏答控制',
        score: referencePercentile(omissionControl, mean: 0.95, sd: 0.05),
      ),
      DisplayRadarAxis(
        label: '综合效率',
        score: referencePercentile(
          acc <= 0 ? 800 : (med <= 0 ? 500 : med) / acc,
          mean: 600,
          sd: 150,
          higherIsBetter: false,
        ),
      ),
    ];
    return ParadigmDisplayReportModel(
      title: '${record.paradigmTitle} 评估报告',
      appBarTitle: '${record.paradigmTitle} 行为报告',
      startTimeMs: asInt(
        raw['start_time'],
        record.startTime?.millisecondsSinceEpoch ?? 0,
      ),
      endReason: _endReason,
      subjectName: record.subjectName,
      radarAxes: axes,
      insightPrimary:
          '本范式暂用通用行为摘要。正式试次 ${pool.length}，正确率 ${(acc * 100).toStringAsFixed(1)}%。',
      insightEeg:
          eeg == null ? (eegErr ?? '本地无脑电或未能处理。') : '已纳入脑电地形图、ERP 与时频功率。',
      outcomeTitle: '反应结局',
      outcomes: [
        DisplayOutcomeRow(
          label: '正式试次',
          goodLabel: '正确 $correct',
          badLabel: '其余 ${pool.length - correct}',
          goodRate: acc,
          goodColor: const Color(0xFF16A34A),
        ),
      ],
      miniMetrics: [
        ('试次数', '${pool.length}'),
        ('正确率', '${(acc * 100).toStringAsFixed(1)}%'),
        ('RT 中位数', med <= 0 ? '—' : '${med.toStringAsFixed(0)} ms'),
      ],
      rtTrendTitle: '反应时过程',
      rtTrendLegend: '绿：正确　橙：错误/无反应',
      rtPoints: [
        for (var i = 0; i < pool.length; i++)
          DisplayRtPoint(
            index: i,
            rt: asDoubleN(pool[i]['rt']),
            color: asBool(pool[i]['isCorrect'])
                ? const Color(0xFF16A34A)
                : const Color(0xFFF97316),
          ),
      ],
      focusErpLabel: '目标',
      controlErpLabel: '对照',
      eegResult: eeg,
      eegProcessingError: eegErr,
    );
  }
}

class _Hdr {
  const _Hdr({
    required this.recordId,
    required this.guineaPigId,
    required this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.sessionMeta,
    required this.trials,
  });

  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final Map<String, dynamic> sessionMeta;
  final List<Map<String, dynamic>> trials;
}

Map<String, dynamic> asMap(dynamic v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return Map<String, dynamic>.from(v);
  return {};
}

List<Map<String, dynamic>> asMapList(dynamic v) {
  if (v is! List) return const [];
  return v.map(asMap).toList();
}

List<Map<String, dynamic>> trialMaps(Map<String, dynamic> raw) {
  final td = raw['trial_data'] ?? raw['trials'];
  return asMapList(td);
}

int asInt(dynamic v, [int d = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? d;
}

int? asIntN(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('$v');
}

double asDouble(dynamic v, [double d = 0]) {
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? d;
}

double? asDoubleN(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse('$v');
}

bool asBool(dynamic v, [bool d = false]) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final s = v.toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
  }
  return d;
}

String asStr(dynamic v, [String d = '']) {
  if (v == null) return d;
  final s = v.toString();
  return s.isEmpty ? d : s;
}

String? asStrN(dynamic v) {
  if (v == null) return null;
  final s = v.toString();
  return s.isEmpty ? null : s;
}

List<int> asIntList(dynamic v) {
  if (v is! List) return const [];
  return v.map((e) => asInt(e)).toList();
}
