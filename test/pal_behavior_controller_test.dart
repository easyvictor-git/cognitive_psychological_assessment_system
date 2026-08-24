import 'package:cognitive_psychological_assessment_system/Controller/pal_behavior_controller.dart';
import 'package:flutter_test/flutter_test.dart';

PalTrialData trial({
  required int index,
  required int attempt,
  required int pattern,
  required bool correct,
}) {
  return PalTrialData(
    trialIndex: index,
    blockIndex: 1,
    isPractice: false,
    stageId: 'stage_2',
    stageAttemptId: 'stage_2_a$attempt',
    stageIndexInBlock: 1,
    patternCount: 2,
    boxCount: 6,
    attemptIndex: attempt,
    recallOrderIndex: pattern,
    patternId: pattern,
    patternSeed: pattern + 100,
    correctBoxIndex: pattern,
    selectedBoxIndex: correct ? pattern : pattern + 1,
    isCorrect: correct,
    isMiss: false,
    trialEnd: 1000 + index,
    stageSeed: 99,
  );
}

PalStageAttemptData stageAttempt({
  required int attempt,
  required int errors,
  required bool completed,
}) {
  return PalStageAttemptData(
    stageAttemptId: 'stage_2_a$attempt',
    stageId: 'stage_2',
    blockIndex: 1,
    isPractice: false,
    stageIndexInBlock: 1,
    patternCount: 2,
    boxCount: 6,
    attemptIndex: attempt,
    maxAttempts: 4,
    stageSeed: 99,
    boxPatternIds: const [0, null, 1, null, null, null],
    recallPatternIds: const [0, 1],
    stageAttemptEnd: 2000 + attempt,
    errorCount: errors,
    completed: completed,
    willRetry: !completed,
    taskDiscontinued: false,
    recallTrialIndexes: attempt == 1 ? const [1, 2] : const [3, 4],
    encodingEvents: const [],
    phaseMarkers: const [],
  );
}

void main() {
  test('PAL summary separates first-attempt memory from relearning', () {
    final trials = [
      trial(index: 1, attempt: 1, pattern: 0, correct: true),
      trial(index: 2, attempt: 1, pattern: 1, correct: false),
      trial(index: 3, attempt: 2, pattern: 0, correct: true),
      trial(index: 4, attempt: 2, pattern: 1, correct: true),
    ];
    final summary = computePalSummary(
      trials,
      [
        stageAttempt(attempt: 1, errors: 1, completed: false),
        stageAttempt(attempt: 2, errors: 0, completed: true),
      ],
    );

    expect(summary['totalErrors'], 1);
    expect(summary['firstAttemptMemoryScore'], 1);
    expect(summary['firstAttemptOpportunities'], 2);
    expect(summary['firstAttemptAccuracy'], 0.5);
    expect(summary['stagesCompleted'], 1);
    expect(summary['stagesCompletedOnFirstAttempt'], 0);
    expect(summary['totalStagePresentations'], 2);
    expect(summary['maxPatternCountCompleted'], 2);
    expect(summary['meanAttemptsToSuccess'], 2.0);
    expect(summary['totalErrorsAdjusted'], isNull);
    expect(summary['normativeComparisonEligible'], isFalse);
  });
}
