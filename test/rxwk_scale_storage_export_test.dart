import 'dart:convert';
import 'dart:io';

import 'package:cognitive_psychological_assessment_system/Common/Utils/research_combo_protocols.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/session_data_catalog.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/report_from_local.dart';
import 'package:cognitive_psychological_assessment_system/Controller/clinical_scale_record_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/clinical_scale_print_report.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory docs;
  const comboId = 'combo_rxwk_breast_study_123';
  const meta = {
    'comboProtocolId': kRxwkBreastStudyComboId,
    'comboProtocolName': 'RXWK课题测试评估',
    'comboSessionId': comboId,
  };

  Map<String, dynamic> scaleRecord(String code) {
    final count = code == 'PHQ9' ? 9 : 7;
    return ClinicalScaleRecordController.buildRecord(
      code: code,
      recordId: '${code}_1',
      subjectId: 'subject1',
      subjectName: '测试被试',
      startTimeMs: 1000,
      endTimeMs: 2000,
      report: {
        'name': code,
        'totalScore': count,
        'maxScore': count * 3,
        'severityLevel': '轻度症状',
        'desc': '已保存的报告解读',
        'questionScores': List.filled(count, 1),
      },
      questions: List.generate(count, (i) => '第${i + 1}题题干'),
      optionLabels: const ['完全不会', '好几天', '一半以上的天数', '几乎每天'],
      questionScores: List.filled(count, 1),
      answerTimestamps: {for (var i = 0; i < count; i++) i: 1100 + i},
      comboMeta: meta,
    );
  }

  Future<File> writeJson(
      String relativePath, Map<String, dynamic> value) async {
    final file = File('${docs.path}/$relativePath');
    await file.parent.create(recursive: true);
    return file.writeAsString(jsonEncode(value));
  }

  Future<File> writeLegacyCombo({bool includeIncomplete = false}) async {
    return writeJson('combo_battery_records/$comboId.json', {
      'id': comboId,
      'guinea_pig_id': 'subject1',
      'session_id': comboId,
      'start_time': 1000,
      'manifest': {
        ...meta,
        'completedItems': [
          for (final code in ['PHQ9', 'GAD7'])
            {
              'type': 'scale',
              'scaleId': code == 'PHQ9' ? 'phq_9' : 'gad_7',
              'completedAt': 2000,
              'data': {
                'id': '${code}_legacy',
                'scaleName': code,
                'questionScores': List.filled(code == 'PHQ9' ? 9 : 7, 1),
                'answerTimestamps': {'0': 1200},
                'totalScore': code == 'PHQ9' ? 9 : 7,
                'maxScore': code == 'PHQ9' ? 27 : 21,
                'level': '轻度症状',
                'interpretation': '旧版已保存解读',
              },
            },
          if (includeIncomplete)
            {
              'type': 'scale',
              'scaleId': 'phq_9',
              'data': {
                'questionScores': [1, 2]
              },
            },
        ],
      },
    });
  }

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('rxwk_scale_export_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async {
        if (call.method == 'getApplicationDocumentsDirectory') return docs.path;
        return null;
      },
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'), null);
    await docs.delete(recursive: true);
  });

  test('new RXWK scale saves complete answers and report in unified catalog',
      () async {
    final raw = scaleRecord('PHQ9');
    final path = await ClinicalScaleRecordController().saveToLocal(raw);
    expect(path, contains('phq9_behavioral_records'));
    final saved = jsonDecode(await File(path).readAsString()) as Map;
    expect(saved['question_scores'], hasLength(9));
    expect((saved['trial_data'] as List).first['question'], '第1题题干');
    expect((saved['trial_data'] as List).first['answeredAtMs'], 1100);
    final records = await SessionDataCatalog.scan();
    expect(records.single.paradigmCode, 'PHQ9');
    expect(records.single.subjectName, '测试被试');
    expect(records.single.comboSessionId, comboId);
    expect(records.single.eegBlocks, isEmpty);
    final cloud = ClinicalScaleRecordController.cloudPayload(raw);
    expect(cloud['paradigmName'], 'PHQ9');
    expect((cloud['trialsData'] as Map)['report'], raw['report']);
    expect(((cloud['trialsData'] as Map)['meta'] as Map)['comboSessionId'],
        comboId);
  });

  test('legacy total manifest restores scales read-only without duplication',
      () async {
    final manifest = await writeLegacyCombo(includeIncomplete: true);
    final original = await manifest.readAsString();
    var records = await SessionDataCatalog.scan();
    expect(records.where((r) => r.isClinicalScale), hasLength(2));
    final recovered = records.firstWhere((r) => r.paradigmCode == 'PHQ9');
    expect(recovered.raw['question_scores'], hasLength(9));
    expect(recovered.startTime, isNull);
    expect(recovered.syncStatus, isNull);
    expect(recovered.sessionMeta['recoveredFrom'],
        'COGNITIVE_BATTERY.completedItems');
    expect(await manifest.readAsString(), original);
    expect(await Directory('${docs.path}/phq9_behavioral_records').exists(),
        isFalse);

    await ClinicalScaleRecordController().saveToLocal(scaleRecord('PHQ9'));
    records = await SessionDataCatalog.scan();
    expect(records.where((r) => r.paradigmCode == 'PHQ9'), hasLength(1));
    expect(records.firstWhere((r) => r.paradigmCode == 'PHQ9').id, 'PHQ9_1');
  });

  test('selecting RXWK total exports both legacy scales and same-session tasks',
      () async {
    await writeLegacyCombo();
    await writeJson('rt_behavioral_records/rt1.json', {
      'id': 'rt1',
      'session_id': 'rt1',
      'guinea_pig_id': 'subject1',
      'session_meta': meta,
      'trial_data': [],
    });
    final records = await SessionDataCatalog.scan();
    final total =
        records.singleWhere((r) => r.paradigmCode == 'COGNITIVE_BATTERY');
    final batch = await SessionDataCatalog.exportBatch([total]);
    final exported =
        await batch.list(recursive: true).where((f) => f is File).toList();
    expect(exported.where((f) => f.path.endsWith('behavioral_PHQ9.json')),
        hasLength(1));
    expect(exported.where((f) => f.path.endsWith('behavioral_GAD7.json')),
        hasLength(1));
    expect(exported.where((f) => f.path.endsWith('behavioral_RT.json')),
        hasLength(1));
    final reportText =
        exported.singleWhere((f) => f.path.endsWith('report_PHQ9.txt')) as File;
    expect(await reportText.readAsString(), contains('9/27'));
    final batchMeta = jsonDecode(
        await File('${batch.path}/batch_manifest.json').readAsString()) as Map;
    expect(batchMeta['count'], 4);
    final exportedScale = exported
        .singleWhere((f) => f.path.endsWith('behavioral_PHQ9.json')) as File;
    final scale = jsonDecode(await exportedScale.readAsString()) as Map;
    expect(scale['paradigm_name'], 'PHQ9');
    expect(scale['question_scores'], hasLength(9));
  });

  test('other combo manifests do not acquire RXWK records', () async {
    await writeLegacyCombo();
    final records = await SessionDataCatalog.scan();
    final task = records.firstWhere((r) => r.isClinicalScale);
    expect(SessionDataCatalog.expandRxwkExportRecords([task], records), [task]);
    final other = {
      ...records.firstWhere((r) => r.paradigmCode == 'COGNITIVE_BATTERY').raw
    };
    other['manifest'] = {
      ...meta,
      'comboProtocolId': 'combo_sixth_hospital_battery'
    };
    await writeJson(
        'combo_battery_records/other.json', {...other, 'id': 'other'});
    final all = await SessionDataCatalog.scan();
    final otherRecord = all.firstWhere((r) => r.id == 'other');
    expect(SessionDataCatalog.expandRxwkExportRecords([otherRecord], all),
        [otherRecord]);
  });

  testWidgets('scale report uses true scores and a dedicated printable page',
      (tester) async {
    final printable = (await tester.runAsync(() async {
      await ClinicalScaleRecordController().saveToLocal(scaleRecord('PHQ9'));
      final record = (await SessionDataCatalog.scan()).single;
      return ReportFromLocal.load(record);
    }))!;
    expect(printable.model.radarAxes, isEmpty);
    expect(printable.model.eegResult, isNull);
    expect(printable.model.miniMetrics.first.$2, '9/27');
    await tester.binding.setSurfaceSize(const Size(650, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: Center(child: ClinicalScalePrintReport(session: printable))),
    ));
    await tester.pump();
    expect(find.text('逐题回答'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
