import 'package:cognitive_psychological_assessment_system/Controller/mot_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Controller/raven_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Controller/rvp_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Controller/stroop_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Controller/wcst_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/nback_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/pal_task_config.dart';
import 'package:cognitive_psychological_assessment_system/Pages/raven_combined_rpt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/rvp_combined_rpt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Stroop condition RT excludes incorrect responses', () {
    StroopTrialData trial({required bool correct, required int rt}) =>
        StroopTrialData(
          trialIndex: rt,
          blockIndex: 1,
          isPractice: false,
          colorCount: 4,
          condition: 'incongruent',
          word: '红',
          wordColorId: 'red',
          inkColorId: 'blue',
          responseColorId: correct ? 'blue' : 'red',
          isCorrect: correct,
          isMiss: false,
          stimulusOnset: 1000,
          trialEnd: 2000,
          rt: rt,
          trialSeed: 1,
        );

    final summary = StroopBehaviorController.computeSummaryByCondition([
      trial(correct: true, rt: 500),
      trial(correct: false, rt: 100),
    ]).singleWhere((s) => s.condition == 'incongruent');

    expect(summary.trialCount, 2);
    expect(summary.accuracyMean, 0.5);
    expect(summary.rtMean, 500);
  });

  test('N-back schedule persists segment position and lure labels', () {
    final schedule = NbackTaskConfig(
      enablePractice: false,
      singleNLevel: 2,
      singleTrialCountPerBlock: 40,
      totalBlocks: 2,
      targetRatio: 0.25,
    ).buildFullSchedule(shuffleSeed: 20260819);

    expect(schedule.length, 80);
    expect(schedule.take(40).every((t) => t.segmentIndex == 1), isTrue);
    expect(schedule.skip(40).every((t) => t.segmentIndex == 2), isTrue);
    expect(schedule.take(40).map((t) => t.positionInSegment),
        orderedEquals(List.generate(40, (i) => i + 1)));
    expect(schedule.every((t) => t.lureType.isNotEmpty), isTrue);
    expect(
        schedule.where((t) => t.positionInSegment > 2),
        everyElement(predicate<NbackTrialSpec>((t) =>
            t.comparisonLetter != null &&
            (t.isTarget ? t.lureType == 'target' : true))));
  });

  test('PAL visual specification is deterministic and complete', () {
    final stage = PalPresets.behavioralStandard()
        .buildFullSchedule(shuffleSeed: 20260819)
        .last;
    final first = stage.stimulusSpecification;
    final second = stage.stimulusSpecification;

    expect(first, equals(second));
    expect((first['boxes'] as List).length, stage.boxCount);
    expect((first['patterns'] as List).length, stage.patternCount);
    final pattern = (first['patterns'] as List).first as Map<String, dynamic>;
    expect(pattern['elements'], isNotEmpty);
    expect(first['recallPatternIds'], stage.recallPatternIds);
  });

  test('WCST serializes rule transition and full card context', () {
    final json = WcstTrialData(
      trialIndex: 1,
      blockIndex: 1,
      isPractice: false,
      cardIndex: 8,
      rule: 'color',
      keyIndex: 2,
      isCorrect: true,
      isPerseverative: false,
      cardOnset: 1000,
      responseOnset: 1400,
      feedbackOnset: 1417,
      feedbackOffset: 2167,
      trialEnd: 2167,
      previousRule: 'number',
      nextRule: 'shape',
      ruleSwitched: true,
      categoryIndexBefore: 2,
      categoriesCompletedAfter: 2,
      consecutiveCorrectBefore: 5,
      consecutiveCorrectAfter: 0,
      responseCard: const {'color': 1, 'shape': 2, 'number': 3},
      selectedKeyCard: const {'color': 1, 'shape': 0, 'number': 1},
      matchingDimensions: const ['color'],
      deckSeed: 42,
      phaseMarkers: const [
        WcstPhaseMarker(phase: 'rule_switch', onsetMs: 1400),
      ],
    ).toJson();

    expect(json['rule'], 'color');
    expect(json['nextRule'], 'shape');
    expect(json['ruleSwitched'], isTrue);
    expect(json['responseCard'], isNotEmpty);
    expect(json['matchingDimensions'], ['color']);
    expect(json['phaseMarkers'], isNotEmpty);
  });

  test('MOT serializes sampled positions independently of seed replay', () {
    final json = MOTTrialData(
      trialIndex: 1,
      targetLoad: 2,
      isPractice: false,
      targetBallIds: const [0, 1],
      selectedBallIds: const [0, 1],
      correctCount: 2,
      accuracy: 1,
      cueOnset: 1000,
      cueOffset: 2000,
      motionOnset: 2000,
      motionOffset: 10000,
      trialEnd: 11000,
      trialSeed: 7,
      clicks: const [],
      physicsVersion: 'mot_elastic_2d_v1',
      playArea: const {'coordinateSystem': 'play_area_normalized'},
      trajectory: const [
        MOTTrajectoryFrameData(
          epochMs: 2000,
          timeFromMotionOnsetMs: 0,
          balls: [
            MOTBallStateData(
              ballId: 0,
              xNorm: 0.2,
              yNorm: 0.3,
              vxNormPerSec: 0.1,
              vyNormPerSec: -0.1,
            ),
          ],
        ),
      ],
    ).toJson();

    expect(json['physicsVersion'], 'mot_elastic_2d_v1');
    expect(json['trajectory'], isNotEmpty);
    expect((json['trajectory'] as List).first['balls'], isNotEmpty);
  });

  test('RVP report counts explicit CR and ERP locks every target anchor', () {
    RvpTrialData digit(int index, String outcome, {required bool anchor}) =>
        RvpTrialData(
          trialIndex: index + 1,
          blockIndex: 1,
          isPractice: false,
          trialType: outcome,
          anchorDigit: anchor ? 6 : 4,
          digitOnset: 1000 + index * 1000,
          globalDigitIndex: index,
          targetSequenceHit: anchor ? 3 : 0,
          isTargetAnchor: anchor,
          soaMs: 1000,
        );

    final trials = [
      digit(0, 'correct_rejection', anchor: false),
      digit(1, 'false_alarm', anchor: false),
      digit(2, 'hit', anchor: true),
      digit(3, 'miss', anchor: true),
    ];
    final report = RvpBehaviorController().buildReport(
      sessionId: 's',
      totalBlocks: 1,
      trials: trials,
      sessionMeta: const {'startTime': 1},
      totalDigits: 4,
    );
    final onsets = rvpTrialsToOnsets(trials);

    expect(report.anchorCount, 2);
    expect(report.correctRejectionCount, 1);
    expect(report.falseAlarmCount, 1);
    expect(onsets.length, 3);
    expect(onsets.where((e) => e.isFocus).length, 2);
  });

  test('Raven keeps full item snapshot and uses matrix onset for ERP', () {
    final trial = RavenTrialData(
      trialIndex: 1,
      blockIndex: 1,
      isPractice: false,
      itemIndex: 49,
      difficulty: 50,
      correctChoice: 2,
      selectedChoice: 1,
      isCorrect: false,
      isMiss: false,
      stimulusOnset: 1000,
      responseOnset: 9000,
      trialEnd: 9000,
      trialSeed: 8,
      setLabel: 'E',
      itemSpecification: const {
        'matrixCells': [
          {'shape': 1}
        ],
        'choices': [
          {'shape': 2}
        ],
      },
    );

    expect(trial.toJson()['itemSpecification'], isNotEmpty);
    final onset = ravenTrialsToOnsets([trial]).single;
    expect(onset.stimulusOnset, 1000);
    expect(onset.isFocus, isTrue);
    expect(onset.isCorrect, isFalse);
  });
}
