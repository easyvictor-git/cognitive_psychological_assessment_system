import 'package:cognitive_psychological_assessment_system/Pages/pal_task_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PalTaskConfig classic schedule', () {
    test('uses one unique pattern per learned location', () {
      final config = PalPresets.behavioralStandard();
      final schedule = config.buildFullSchedule(shuffleSeed: 20260818);

      expect(config.followsClassicBehavioralStructure, isTrue);
      expect(schedule.where((s) => !s.isPractice).length, 8);
      expect(
        schedule.where((s) => !s.isPractice).map((s) => s.patternCount),
        orderedEquals(kPalClassicClinicalStageLoads),
      );
      expect(config.maxAttemptsPerStage, 10);
      expect(config.formalTrialCount, 26);

      for (final stage in schedule) {
        expect(stage.boxPatternIds.length, stage.boxCount);
        final learned = stage.boxPatternIds.whereType<int>().toList()..sort();
        expect(
          learned,
          orderedEquals(List<int>.generate(stage.patternCount, (i) => i)),
        );
        expect(stage.recallPatternIds.toSet().length, stage.patternCount);
        for (final patternId in stage.recallPatternIds) {
          expect(stage.boxIndexForPattern(patternId), greaterThanOrEqualTo(0));
        }
      }
    });

    test('is deterministic for a supplied seed', () {
      final config = PalPresets.behavioralStandard();
      final a = config.buildFullSchedule(shuffleSeed: 42);
      final b = config.buildFullSchedule(shuffleSeed: 42);

      expect(
          a.map((s) => s.stageSeed), orderedEquals(b.map((s) => s.stageSeed)));
      for (var i = 0; i < a.length; i++) {
        expect(a[i].boxPatternIds, orderedEquals(b[i].boxPatternIds));
        expect(a[i].recallPatternIds, orderedEquals(b[i].recallPatternIds));
      }
    });

    test('migrates schema 1 retry fields to attempt count', () {
      final migrated = PalTaskConfig.fromJson({
        'practicePairCount': 3,
        'practiceTrials': 2,
        'maxRetriesPerStage': 5,
      });

      expect(migrated.practicePatternCount, 3);
      expect(migrated.practiceStages, 2);
      expect(migrated.maxAttemptsPerStage, 6);
    });

    test('upgrades the legacy behavioral preset to the eight-stage protocol',
        () {
      final migrated = PalTaskConfig.fromJson({
        'difficultyScheduleMode': 'customList',
        'customDifficultyLevels': [1, 2, 3, 6, 8],
        'trialsPerDifficultyLevel': 1,
        'totalBlocks': 1,
        'encodingMsPerBox': 3000,
        'maxRetriesPerStage': 5,
        'presetLabel': '行为学标准(C组)',
      });

      expect(
        migrated.resolveDifficultyLevels(),
        orderedEquals(kPalClassicClinicalStageLoads),
      );
      expect(migrated.maxAttemptsPerStage, 10);
      expect(migrated.followsClassicBehavioralStructure, isTrue);
    });
  });
}
