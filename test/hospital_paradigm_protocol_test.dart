import 'package:cognitive_psychological_assessment_system/Controller/swm_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/cgt_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/gonogo_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/rvp_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/swm_task_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('hospital public-method presets', () {
    test('Go/No-Go preserves the 75/25 ratio and dominant Go stream', () {
      final config = GonogoPresets.behavioralStandard();
      final schedule = config
          .buildFullSchedule(shuffleSeed: 20260819)
          .where((trial) => !trial.isPractice)
          .toList();

      expect(schedule, hasLength(80));
      expect(schedule.where((trial) => trial.isGo), hasLength(60));
      expect(schedule.where((trial) => !trial.isGo), hasLength(20));
      expect(schedule.first.isGo, isTrue);

      var run = 0;
      var maxRun = 0;
      for (final trial in schedule) {
        run = trial.isGo ? 0 : run + 1;
        if (run > maxRun) maxRun = run;
      }
      expect(maxRun, lessThanOrEqualTo(config.maxConsecutiveNoGo));
      expect(config.fixationDurationMs, 0);
      expect(config.stimulusDisplayMs + config.isiDurationMs, 1000);
    });

    test('SWM has four assessed problems at each 4/6/8-box level', () {
      final config = SwmPresets.behavioralStandard();
      final formal = config
          .buildFullSchedule(shuffleSeed: 20260819)
          .where((trial) => !trial.isPractice)
          .toList();

      expect(config.resolveDifficultyLevels(), [4, 6, 8]);
      expect(formal, hasLength(12));
      for (final level in const [4, 6, 8]) {
        expect(formal.where((trial) => trial.boxCount == level), hasLength(4));
      }
      expect(config.useCantabFixedBoxLayout, isFalse);
      expect(
        swmTotalErrors(
          withinErrors: 2,
          betweenErrors: 3,
          doubleErrors: 1,
        ),
        4,
      );
      expect(swmStrategyDistinctStartCount([2, 2, 5, 2]), 2);
    });

    test('RVP uses 100 digits/min and labels every exact target window', () {
      final config = RvpPresets.behavioralStandard();
      expect(config.singleSoaMs, 600);
      expect(config.formalDigitCountTotal, 700);
      expect(config.targetSequenceCount, 3);

      for (final seed in [7, 19, 2026, 20260819]) {
        final formal = config
            .buildFullDigitStream(shuffleSeed: seed)
            .where((event) => !event.isPractice)
            .toList();
        final targets = config
            .activeTargetSequences()
            .map((sequence) => sequence.join('-'))
            .toSet();
        var exactTargetWindows = 0;
        for (final event in formal) {
          final exact = targets.contains(event.sequenceWindowKey);
          if (exact) exactTargetWindows++;
          expect(event.isResponseAnchor, exact,
              reason: 'seed=$seed index=${event.positionInSegment}');
        }
        expect(exactTargetWindows, greaterThanOrEqualTo(20));
      }
    });

    test('CGT has eight nine-ratio betting blocks with balanced directions',
        () {
      final config = CgtPresets.behavioralStandard();
      final formal = config
          .buildFullSchedule(shuffleSeed: 20260819)
          .where((trial) => !trial.isPractice)
          .toList();

      expect(formal, hasLength(72));
      final ascendingBlocks = <int>{};
      final descendingBlocks = <int>{};
      for (var block = 1; block <= 8; block++) {
        final trials = formal
            .where((trial) => trial.assessmentBlockIndex == block)
            .toList();
        expect(trials, hasLength(9));
        expect(
          trials.map((trial) => '${trial.redCount}:${trial.blueCount}').toSet(),
          kCgtCantabRatioPairs.map((pair) => '${pair[0]}:${pair[1]}').toSet(),
        );
        final ascending = trials.first.betAscending;
        expect(
            trials.every((trial) => trial.betAscending == ascending), isTrue);
        for (final trial in trials) {
          expect(trial.tokenBoxIndex, inInclusiveRange(0, 9));
          expect(
            trial.winningColor,
            trial.tokenBoxIndex < trial.redCount ? 'red' : 'blue',
          );
        }
        if (ascending) {
          ascendingBlocks.add(block);
          expect(trials.first.betOptions, kCgtCantabBetPercents);
        } else {
          descendingBlocks.add(block);
          expect(trials.first.betOptions, kCgtCantabBetPercents.reversed);
        }
      }
      expect(ascendingBlocks, hasLength(4));
      expect(descendingBlocks, hasLength(4));
    });
  });
}
