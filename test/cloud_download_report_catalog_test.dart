import 'package:cognitive_psychological_assessment_system/Common/Utils/cloud_download_report_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('scan sixth-hospital cloud download root', () async {
    const root = r'F:\denoise\data_for_all\date_cloud_cog';
    final sessions = await CloudDownloadReportCatalog.scan(root);
    expect(sessions, isNotEmpty);
    final codes = sessions.map((s) => s.record.paradigmCode).toSet();
    expect(codes.contains('GONOGO'), isTrue);
    expect(codes.contains('RVP'), isTrue);
    expect(codes.contains('CGT'), isTrue);
    expect(codes.contains('WCST'), isTrue);
    expect(codes.contains('NBACK'), isTrue);
    expect(codes.contains('LEADOFF'), isFalse);
    expect(codes.contains('EEG_EYESCLOSED'), isFalse);
    for (final s in sessions) {
      expect(s.record.hasLocalEeg, isTrue, reason: s.sessionDir);
      expect(s.record.filePath.toLowerCase().endsWith('.json'), isTrue);
    }
  }, skip: false);
}
