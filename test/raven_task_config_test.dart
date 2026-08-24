import 'package:cognitive_psychological_assessment_system/Controller/raven_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/raven_task_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Raven fixed structural research pack', () {
    test('has deterministic A-E 5x12 structure and no duplicate choices', () {
      final first = RavenItemGenerator.buildFixedSpmStructuralPack();
      final second = RavenItemGenerator.buildFixedSpmStructuralPack();

      expect(first, hasLength(60));
      expect(
        first.map((item) => item.stimulusSignature).toList(),
        second.map((item) => item.stimulusSignature).toList(),
      );
      for (final label in const ['A', 'B', 'C', 'D', 'E']) {
        expect(first.where((item) => item.setLabel == label), hasLength(12));
      }

      for (final item in first) {
        final isEarlySet = const {'A', 'B'}.contains(item.setLabel);
        expect(item.matrixDimension, isEarlySet ? 2 : 3);
        expect(item.matrixCells,
            hasLength(item.matrixDimension * item.matrixDimension - 1));
        expect(item.choices, hasLength(isEarlySet ? 6 : 8));
        expect(
            item.correctChoice, inInclusiveRange(0, item.choices.length - 1));
        expect(
          item.choices.map((choice) => choice.visualSignature).toSet(),
          hasLength(item.choices.length),
          reason: '${item.itemId} must have visually distinct answer choices',
        );
        expect(item.logicRules, isNotEmpty);
      }
    });

    test('practice items are separate from the 60 formal items', () {
      final config = RavenPresets.spmStructuralResearch60();
      final schedule = config.buildFullSchedule();
      expect(schedule.where((trial) => trial.isPractice), hasLength(2));
      expect(schedule.where((trial) => !trial.isPractice), hasLength(60));
      expect(
        schedule
            .where((trial) => trial.isPractice)
            .map((trial) => trial.item.itemId),
        everyElement(startsWith('P')),
      );
      expect(config.protocolId, kRavenFixedPackId);
      expect(config.spmAdministrationStructureConformant, isTrue);
    });

    test('migrates the legacy 60-item behavioral preset', () {
      final migrated = RavenTaskConfig.fromJson({
        'presetLabel': '行为学标准(C组)',
        'singleTrialsPerBlock': 60,
        'totalBlocks': 1,
        'responseWindowMs': 0,
      });
      expect(migrated.protocolMode, RavenProtocolMode.spmStructuralResearch60);
      expect(migrated.formalTrialCount, 60);
    });
  });

  group('Raven generated research pack', () {
    test('same seed is reproducible and different seed changes stimuli', () {
      final a = RavenItemGenerator.buildGeneratedPack(
        count: 24,
        seed: 123,
        form: RavenForm.standard,
      );
      final b = RavenItemGenerator.buildGeneratedPack(
        count: 24,
        seed: 123,
        form: RavenForm.standard,
      );
      final c = RavenItemGenerator.buildGeneratedPack(
        count: 24,
        seed: 124,
        form: RavenForm.standard,
      );
      expect(a.map((item) => item.stimulusSignature),
          orderedEquals(b.map((item) => item.stimulusSignature)));
      expect(a.map((item) => item.stimulusSignature).toList(),
          isNot(equals(c.map((item) => item.stimulusSignature).toList())));
    });

    test('basic battery keeps easy items at 15s and extends hard sets under 60s',
        () {
      final config = RavenPresets.basicBattery();
      final formal = config
          .buildFullSchedule()
          .where((trial) => !trial.isPractice)
          .map((trial) => trial.item)
          .toList();
      expect(formal, hasLength(15));
      var extraMs = 0;
      for (final item in formal) {
        final window = config.responseWindowMsForItem(item);
        if (item.setLabel == 'A' || item.setLabel == 'B') {
          expect(window, 15000);
        } else {
          expect(window, greaterThan(15000));
        }
        extraMs += window - config.responseWindowMs;
      }
      expect(extraMs, lessThanOrEqualTo(60000));
      expect(extraMs, 42000);
    });
  });

  test('accuracy includes misses in the formal-trial denominator', () {
    RavenTrialData trial({required bool correct, required bool miss}) =>
        RavenTrialData(
          trialIndex: 1,
          blockIndex: 1,
          isPractice: false,
          itemIndex: 1,
          difficulty: 1,
          correctChoice: 0,
          selectedChoice: miss ? null : 0,
          isCorrect: correct,
          isMiss: miss,
          trialEnd: 1,
          trialSeed: 1,
        );

    final accuracy = RavenBehaviorController.computeAccuracy([
      trial(correct: true, miss: false),
      trial(correct: false, miss: true),
    ]);
    expect(accuracy, 0.5);
  });
}
