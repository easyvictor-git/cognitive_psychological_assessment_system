import 'package:cognitive_psychological_assessment_system/Pages/mot_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/motor_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/nback_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/pal_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/raven_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/rt_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/stroop_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/wcst_task_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('basic battery presets', () {
    test('preserve the intended research structures', () {
      final stroop = StroopPresets.basicBattery();
      expect(stroop.singleColorCount, 4);
      expect(stroop.formalTrialCount, 96);
      expect(stroop.incongruentRatio, 0.5);

      final nback = NbackPresets.basicBattery();
      expect(nback.resolveDifficultyLevels(), orderedEquals([0, 2]));
      expect(nback.practiceNLevel, 2);
      expect(nback.formalTrialCount, 120);
      expect(nback.estimatedFormalTargetCount, 36);
      expect(nback.trialSoaMs, 2000);

      final pal = PalPresets.basicBattery();
      expect(
        pal.resolveDifficultyLevels(),
        orderedEquals(kPalClassicClinicalStageLoads),
      );
      expect(pal.formalTrialCount, 26);
      expect(pal.maxAttemptsPerStage, 2);
      expect(pal.followsClassicBehavioralStructure, isFalse);

      final mot = MOTPresets.basicBattery();
      expect(mot.totalBalls, 8);
      expect(mot.resolveLoadLevels(), orderedEquals([2, 3, 4]));
      expect(mot.formalTrialCount, 12);
      expect(mot.trackingDurationMs, 8000);

      final wcst = WcstPresets.basicBattery();
      expect(wcst.formalTrialCount, 96);
      expect(wcst.ruleSwitchAfterCorrect, 10);
      expect(wcst.feedbackDurationMs, 600);

      final raven = RavenPresets.basicBattery();
      expect(raven.protocolMode, RavenProtocolMode.generated);
      expect(raven.formalTrialCount, 15);
      expect(raven.generatedSeed, kRavenBasicBatterySeed);
      expect(
        raven
            .buildFullSchedule()
            .where((trial) => !trial.isPractice)
            .map((trial) => trial.item.setLabel)
            .toSet(),
        equals({'A', 'B', 'C', 'D', 'E'}),
      );

      expect(RtPresets.basicBattery().formalTrialCount, 40);
      expect(MotorPresets.basicBattery().formalTrialCount, 12);
    });

    test('core planned duration is approximately twenty four minutes', () {
      final stroop = StroopPresets.basicBattery();
      final nback = NbackPresets.basicBattery();
      final pal = PalPresets.basicBattery();
      final mot = MOTPresets.basicBattery();
      final wcst = WcstPresets.basicBattery();
      final raven = RavenPresets.basicBattery();

      const wcstResponseEstimateMs = 1500;
      const ravenResponseEstimateMs = 8000;
      final wcstMinutes = (wcst.formalTrialCount + wcst.practiceTrialCount) *
          (wcstResponseEstimateMs + wcst.feedbackDurationMs) /
          60000.0;
      final ravenMinutes = (raven.formalTrialCount + raven.practiceTrials) *
          (raven.fixationDurationMs +
              ravenResponseEstimateMs +
              raven.isiDurationMs) /
          60000.0;
      final totalMinutes = stroop.estimatedDurationMinutes() +
          nback.totalTrialCount * nback.trialSoaMs / 60000.0 +
          pal.estimatedDurationMinutes() +
          mot.estimatedDurationMinutes() +
          wcstMinutes +
          ravenMinutes;

      expect(totalMinutes, greaterThanOrEqualTo(22.0));
      expect(totalMinutes, lessThanOrEqualTo(24.5));
    });

    test('each settings screen exposes its basic preset', () {
      expect(StroopPresets.all().first.presetLabel, contains('基础版'));
      expect(NbackPresets.all().first.presetLabel, contains('基础版'));
      expect(PalPresets.all().first.presetLabel, contains('基础版'));
      expect(MOTPresets.all().first.presetLabel, contains('基础版'));
      expect(WcstPresets.all().first.presetLabel, contains('基础版'));
      expect(RavenPresets.all().first.presetLabel, contains('基础版'));
      expect(RtPresets.all().first.presetLabel, contains('基础版'));
      expect(MotorPresets.all().first.presetLabel, contains('基础版'));
    });
  });
}
