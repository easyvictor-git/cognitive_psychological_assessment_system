import 'package:cognitive_psychological_assessment_system/Common/ComboConfigManager/combo_config_manager.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/research_combo_protocols.dart';
import 'package:cognitive_psychological_assessment_system/Enums/Game/game.dart';
import 'package:cognitive_psychological_assessment_system/Enums/Scale/scale.dart';
import 'package:cognitive_psychological_assessment_system/Pages/dotprobe_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/igt_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/nback_task_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('research combo presets', () {
    final presets = ComboConfigManager.instance.generateComboTests();

    test('memory and decision combo keeps the approved order and calibration',
        () {
      final combo = presets.singleWhere(
        (item) => item.id == kMemoryDecisionAssessmentComboId,
      );

      expect(combo.items, [
        Game.eegEyesOpen,
        Game.eegEyesClosed,
        Game.pal,
        Game.nback,
        Game.igt,
      ]);
      expect(combo.enableLeadOff, isTrue);
      expect(combo.enableInterleavedLeadOff, isTrue);
      expect(combo.enablePersonalEegCalibration, isTrue);
      expect(combo.skipParameterConfig, isTrue);
      expect(combo.autoGenerateReport, isFalse);
      expect(combo.displayDurationMinutes, 50);
      expect(
        ResearchTeachingVideos.assetFor(
          kMemoryDecisionAssessmentComboId,
          Game.igt,
        ),
        ResearchTeachingVideos.igt,
      );
    });

    test('RXWK combo keeps scales, tasks and calibration in the approved order',
        () {
      final combo = presets.singleWhere(
        (item) => item.id == kRxwkBreastStudyComboId,
      );

      expect(combo.items, [
        Scale.phq9,
        Scale.gad7,
        Game.eegEyesClosed,
        Game.rt,
        Game.dotProbe,
        Game.nback,
      ]);
      expect(combo.enableLeadOff, isTrue);
      expect(combo.enableInterleavedLeadOff, isTrue);
      expect(combo.enablePersonalEegCalibration, isTrue);
      expect(combo.skipParameterConfig, isTrue);
      expect(combo.autoGenerateReport, isFalse);
      expect(combo.displayDurationMinutes, 27);
    });
  });

  test('RXWK N-back preset matches the locked study protocol', () {
    final config = NbackPresets.rxwkBreastStudy();

    expect(config.customNLevels, [0, 2]);
    expect(config.trialsPerDifficultyLevel, 36);
    expect(config.totalBlocks, 1);
    expect(config.targetRatio, 0.30);
    expect(config.zeroBackTargetLetter, 'X');
    expect(config.practiceTrials, 12);
    expect(config.practiceNLevel, 2);
    expect(config.practiceShowFeedback, isTrue);
    expect(config.formalShowFeedback, isFalse);
    expect(config.fixationDurationMs, 500);
    expect(config.stimulusDisplayMs, 800);
    expect(config.responseWindowMs, 2000);
    expect(config.isiDurationMs, 1500);
    expect(config.formalTrialCount, 72);
  });

  test('breast Dot-Probe schedule is balanced within every pair type', () {
    final config = DotProbePresets.breastCancerStudy();
    final schedule = config.buildFullSchedule(shuffleSeed: 20261030);
    final formal = schedule.where((trial) => !trial.isPractice).toList();

    expect(config.stimulusSetId, kBreastCancerStimulusSetV1);
    expect(formal, hasLength(80));
    expect(formal.map((trial) => trial.pairId).toSet(), hasLength(40));

    for (final type in DotProbePairType.values) {
      final trials =
          formal.where((trial) => trial.pairType == type.code).toList();
      expect(trials, hasLength(16), reason: type.code);
      expect(trials.where((trial) => trial.isCongruent), hasLength(8),
          reason: '${type.code}: congruency');
      expect(
        trials.where((trial) => trial.emotionalSide == DotProbeSide.left),
        hasLength(8),
        reason: '${type.code}: target side',
      );
      expect(
        trials.where((trial) => trial.probeSide == DotProbeSide.left),
        hasLength(8),
        reason: '${type.code}: probe side',
      );
    }
  });

  test('classic IGT preset locks the 100-choice repeated payoff schedule', () {
    final config = IgtPresets.classicResearch();

    expect(config.formalChoiceCount, 100);
    expect(config.practiceChoiceCount, 0);
    expect(config.useClassicPayoffSchedule, isTrue);
    expect(config.hideFormalProgress, isTrue);
    expect(config.maxDrawsPerDeck, 40);

    for (final entry in const {
      'A': (-250, 5),
      'B': (-250, 1),
      'C': (250, 5),
      'D': (250, 1),
    }.entries) {
      final payoffs = [
        for (var draw = 0; draw < 10; draw++)
          config.payoffForDeck(entry.key, draw),
      ];
      expect(
        payoffs.fold<int>(0, (sum, payoff) => sum + payoff.net),
        entry.value.$1,
        reason: '${entry.key}: 10-card net',
      );
      expect(
        payoffs.where((payoff) => payoff.penalty > 0),
        hasLength(entry.value.$2),
        reason: '${entry.key}: penalty frequency',
      );
    }
  });
}
