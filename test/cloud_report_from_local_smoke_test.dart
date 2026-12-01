import 'package:cognitive_psychological_assessment_system/Common/Utils/cloud_download_report_catalog.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/report_from_local.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ReportFromLocal builds GONOGO model from cloud download', () async {
    const root = r'F:\denoise\data_for_all\date_cloud_cog';
    final sessions = await CloudDownloadReportCatalog.scan(root);
    final gonogo = sessions.firstWhere((s) => s.record.paradigmCode == 'GONOGO');
    final printable = await ReportFromLocal.load(gonogo.record);
    expect(printable.model.radarAxes, isNotEmpty);
    expect(printable.subjectName, isNotEmpty);
    // EEG may fail on timing edge cases; still accept behavior-only model.
    expect(printable.model.miniMetrics, isNotEmpty);
  });
}
