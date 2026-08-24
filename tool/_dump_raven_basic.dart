import 'package:cognitive_psychological_assessment_system/Pages/raven_task_config.dart';
void main() {
  final cfg = RavenPresets.basicBattery();
  final schedule = cfg.buildFullSchedule();
  print('formal= practice= seed= limitMs=');
  for (final t in schedule) {
    final i = t.item;
    print('  set= within= dim= ch= rules= cfg=');
  }
}
