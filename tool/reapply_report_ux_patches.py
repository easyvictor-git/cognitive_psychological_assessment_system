# -*- coding: utf-8 -*-
"""Re-apply UX/formula patches and rewrite IGT/CGT/Raven/Motor reports (UTF-8)."""
from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PAGES = ROOT / "lib" / "Pages"
PKG_IMPORT = (
    "import 'package:cognitive_psychological_assessment_system/"
    "Pages/paradigm_display_report.dart';"
)
REL_IMPORT = "import 'paradigm_display_report.dart';"


def write_utf8(path: Path, text: str) -> None:
    path.write_text(text.replace("\r\n", "\n"), encoding="utf-8", newline="\n")


def read_utf8(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def fix_imports() -> list[str]:
    changed: list[str] = []
    targets = list(PAGES.glob("*_combined_rpt.dart")) + [PAGES / "gonogo_rpt.dart"]
    for path in targets:
        if not path.exists():
            continue
        try:
            text = read_utf8(path)
        except UnicodeDecodeError:
            # Corrupted file will be fully rewritten later.
            continue
        if REL_IMPORT in text and PKG_IMPORT not in text:
            text = text.replace(REL_IMPORT, PKG_IMPORT, 1)
            write_utf8(path, text)
            changed.append(str(path.relative_to(ROOT)))
    insight = ROOT / "lib" / "Common" / "Utils" / "paradigm_insight_copy.dart"
    t = read_utf8(insight)
    if REL_IMPORT in t:
        t = t.replace(REL_IMPORT, PKG_IMPORT, 1)
        write_utf8(insight, t)
        changed.append(str(insight.relative_to(ROOT)))
    elif PKG_IMPORT not in t and "paradigm_display_report.dart" in t:
        # already package-like; ensure exact package path
        pass
    return changed


def patch_dms() -> None:
    path = PAGES / "dms_combined_rpt.dart"
    t = read_utf8(path)

    old_recovery_block = """  final retentionGap = shortAcc - longAcc;

  final hit = (matchOk + 0.5) / (match.length + 1);"""
    new_recovery_block = """  final retentionGap = shortAcc - longAcc;

  // Error recovery after previous error; reset across blocks.
  var afterErr = 0;
  var recoverOk = 0;
  for (var i = 1; i < formal.length; i++) {
    if (formal[i].blockIndex != formal[i - 1].blockIndex) continue;
    final prevErr = !(formal[i - 1].isCorrect && !formal[i - 1].isMiss);
    if (!prevErr) continue;
    afterErr++;
    if (formal[i].isCorrect && !formal[i].isMiss) recoverOk++;
  }
  final errorRecovery = afterErr == 0 ? 0.8 : recoverOk / afterErr;

  final hit = (matchOk + 0.5) / (match.length + 1);"""
    if "errorRecovery" not in t:
        t = t.replace(old_recovery_block, new_recovery_block)

    t = t.replace(
        """    DisplayRadarAxis(
      label: '表现稳定',
      score: referencePercentile(
        rtCv <= 0 ? 0.25 : rtCv,
        mean: 0.25,
        sd: 0.08,
        higherIsBetter: false,
      ),
    ),""",
        """    DisplayRadarAxis(
      label: '错误恢复',
      score: referencePercentile(errorRecovery, mean: 0.75, sd: 0.12),
    ),""",
    )
    t = t.replace(
        "        '表现稳定': '反应稳定性',",
        "        '错误恢复': '错误后恢复能力',",
    )
    t = t.replace(
        """    miniMetrics: [
      ('总正确率', '${(overallAcc * 100).toStringAsFixed(1)}%'),
      ('d′', dPrime.toStringAsFixed(2)),
      ('测试 RT', '${medianRt.toStringAsFixed(0)} ms'),
    ],""",
        """    miniMetrics: [
      ('总正确率', '${(overallAcc * 100).toStringAsFixed(1)}%'),
      ('d′', dPrime.toStringAsFixed(2)),
      ('保持差', '${(retentionGap * 100).toStringAsFixed(1)}%'),
      ('错误恢复', '${(errorRecovery * 100).toStringAsFixed(0)}%'),
      ('测试 RT', '${medianRt.toStringAsFixed(0)} ms'),
    ],""",
    )
    t = t.replace(
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          color: !(formal[i].isCorrect && !formal[i].isMiss)
              ? const Color(0xFFF97316)
              : formal[i].isMatch
                  ? const Color(0xFF16A34A)
                  : const Color(0xFF0891B2),
        ),""",
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          nullBand: (formal[i].isMiss || formal[i].rt == null) ? 0.42 : 0.08,
          color: !(formal[i].isCorrect && !formal[i].isMiss)
              ? const Color(0xFFF97316)
              : formal[i].isMatch
                  ? const Color(0xFF16A34A)
                  : const Color(0xFF0891B2),
        ),""",
    )
    write_utf8(path, t)


def patch_pal() -> None:
    path = PAGES / "pal_combined_rpt.dart"
    t = read_utf8(path)
    t = t.replace(
        """    DisplayRadarAxis(
      label: '学习效率',
      score: referencePercentile(stages.toDouble(), mean: 4, sd: 1.5),
    ),""",
        """    DisplayRadarAxis(
      label: '学习效率',
      score: referencePercentile(
        stages.toDouble(),
        mean: 4,
        sd: 1.5,
        higherIsBetter: false,
      ),
    ),""",
    )
    t = t.replace(
        """    rtTrendLegend: '绿：正确回忆　橙：错误/漏答',
    rtPoints: [
      for (var i = 0; i < formal.length; i++)
        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          color: formal[i].isCorrect && !formal[i].isMiss
              ? const Color(0xFF16A34A)
              : const Color(0xFFF97316),
        ),
    ],""",
        """    rtTrendLegend: '绿：低负荷正确　青：高负荷正确　橙：错误/漏答',
    rtPoints: [
      for (var i = 0; i < formal.length; i++)
        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          nullBand: (formal[i].isMiss || formal[i].rt == null) ? 0.42 : 0.08,
          color: !(formal[i].isCorrect && !formal[i].isMiss)
              ? const Color(0xFFF97316)
              : formal[i].pairCount >= 4
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),
    ],""",
    )
    write_utf8(path, t)


def patch_dotprobe() -> None:
    path = PAGES / "dotprobe_combined_rpt.dart"
    t = read_utf8(path)
    t = t.replace("label: '偏向幅度',", "label: '偏向方向',")
    t = t.replace(
        """      radarAbility: const {
        '偏向幅度': '注意偏向程度',
        '定位准确': '探针定位准确性',
        '反应速度': '信息加工速度',
        '注意稳定': '注意稳定性',
        '漏答控制': '漏答控制能力',
      },
      behaviorName: '注意偏向',
      behaviorRaw: bias.abs() <= 0 ? 12 : bias.abs(),
      behaviorMean: 25,
      behaviorSd: 20,
      behaviorHigherIsBetter: false,
      behaviorAbility: '情绪注意偏向控制',
      avoidRadarLabels: const {'偏向幅度'},""",
        """      radarAbility: {
        '偏向方向': bias >= 0 ? '情绪趋向偏向' : '情绪回避偏向',
        '定位准确': '探针定位准确性',
        '反应速度': '信息加工速度',
        '注意稳定': '注意稳定性',
        '漏答控制': '漏答控制能力',
      },
      behaviorName: '偏向方向',
      behaviorRaw: bias,
      behaviorMean: 0,
      behaviorSd: 25,
      behaviorHigherIsBetter: false,
      behaviorAbility: bias >= 0 ? '情绪趋向注意偏向' : '情绪回避注意偏向',
      avoidRadarLabels: const {'偏向方向'},""",
    )
    t = t.replace(
        "      ('偏向分', '${bias.toStringAsFixed(0)} ms'),",
        "      ('偏向方向', '${bias >= 0 ? '+' : ''}${bias.toStringAsFixed(0)} ms'),",
    )
    t = t.replace(
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          color: !(formal[i].isCorrect && !formal[i].isMiss)
              ? const Color(0xFFF97316)
              : formal[i].condition == 'incongruent'
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),""",
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          nullBand: (formal[i].isMiss || formal[i].rt == null) ? 0.42 : 0.08,
          color: !(formal[i].isCorrect && !formal[i].isMiss)
              ? const Color(0xFFF97316)
              : formal[i].condition == 'incongruent'
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),""",
    )
    write_utf8(path, t)


def patch_rvp() -> None:
    path = PAGES / "rvp_combined_rpt.dart"
    t = read_utf8(path)
    t = t.replace(
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          color: formal[i].trialType == 'hit'
              ? const Color(0xFF16A34A)
              : formal[i].trialType == 'miss'
                  ? const Color(0xFFF97316)
                  : const Color(0xFFDC2626),
        ),""",
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          nullBand: (formal[i].trialType == 'miss' || formal[i].rt == null)
              ? 0.42
              : 0.08,
          color: formal[i].trialType == 'hit'
              ? const Color(0xFF16A34A)
              : formal[i].trialType == 'miss'
                  ? const Color(0xFFF97316)
                  : const Color(0xFFDC2626),
        ),""",
    )
    write_utf8(path, t)


def patch_wcst() -> None:
    path = PAGES / "wcst_combined_rpt.dart"
    t = read_utf8(path)
    if "fmsCount" not in t:
        t = t.replace(
            """  // 首类别完成试次：连续正确达到切换前的试次数近似
  var firstCategoryTrials = formal.length.toDouble();
  var streak = 0;
  for (var i = 0; i < formal.length; i++) {
    if (formal[i].isCorrect) {
      streak++;
      if (streak >= 10) {
        firstCategoryTrials = (i + 1).toDouble();
        break;
      }
    } else {
      streak = 0;
    }
  }""",
            """  // 首类别完成试次：连续正确达到切换前的试次数近似
  var firstCategoryTrials = formal.length.toDouble();
  var streak = 0;
  for (var i = 0; i < formal.length; i++) {
    if (formal[i].isCorrect) {
      streak++;
      if (streak >= 10) {
        firstCategoryTrials = (i + 1).toDouble();
        break;
      }
    } else {
      streak = 0;
    }
  }

  // FMS: streak >= 5 and < 10 then error (Failure to Maintain Set).
  var fmsCount = 0;
  streak = 0;
  for (final trial in formal) {
    if (trial.isCorrect) {
      streak++;
    } else {
      if (streak >= 5 && streak < 10) fmsCount++;
      streak = 0;
    }
  }
  final fmsRate = formal.isEmpty ? 0.0 : fmsCount / formal.length;""",
        )
    t = t.replace(
        """    DisplayRadarAxis(
      label: '定势维持',
      score: referencePercentile(accuracy, mean: 0.78, sd: 0.10),
    ),""",
        """    DisplayRadarAxis(
      label: '定势维持',
      score: referencePercentile(
        fmsRate,
        mean: 0.05,
        sd: 0.04,
        higherIsBetter: false,
      ),
    ),""",
    )
    t = t.replace(
        "        '定势维持': '正确定势维持',",
        "        '定势维持': '定势维持失败控制',",
    )
    t = t.replace(
        """      DisplayOutcomeRow(
        label: '固着',
        goodLabel: '非固着错误 $nonPerseErrors',
        badLabel: '固着错误 $perse',
        goodRate: (1 - perseRate).clamp(0.0, 1.0),
        goodColor: const Color(0xFF0891B2),
      ),""",
        """      DisplayOutcomeRow(
        label: '固着错误',
        goodLabel: '非固着错误 $nonPerseErrors',
        badLabel: '固着错误 $perse',
        goodRate: (1 - perseRate).clamp(0.0, 1.0),
        goodColor: const Color(0xFF0891B2),
      ),""",
    )
    t = t.replace(
        """    miniMetrics: [
      ('类别数', '${report.categoriesCompleted}'),
      ('正确率', '${(accuracy * 100).toStringAsFixed(1)}%'),
      ('正确 RT', '${medianRt.toStringAsFixed(0)} ms'),
    ],""",
        """    miniMetrics: [
      ('类别数', '${report.categoriesCompleted}'),
      ('FMS', '$fmsCount'),
      ('正确率', '${(accuracy * 100).toStringAsFixed(1)}%'),
      ('正确 RT', '${medianRt.toStringAsFixed(0)} ms'),
    ],""",
    )
    t = t.replace(
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          color: formal[i].isCorrect
              ? const Color(0xFF16A34A)
              : formal[i].isPerseverative
                  ? const Color(0xFFDC2626)
                  : const Color(0xFFF97316),
        ),""",
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          nullBand: formal[i].rt == null ? 0.42 : 0.08,
          color: formal[i].isCorrect
              ? const Color(0xFF16A34A)
              : formal[i].isPerseverative
                  ? const Color(0xFFDC2626)
                  : const Color(0xFFF97316),
        ),""",
    )
    write_utf8(path, t)


def patch_mot() -> None:
    path = PAGES / "mot_combined_rpt.dart"
    t = read_utf8(path)
    t = t.replace(
        """    outcomeTitle: '负荷表现概览',
    outcomes: [
      for (final s in report.summaryByLoad.take(2))
        DisplayOutcomeRow(
          label: '负荷${s.targetLoad}',
          goodLabel: 'F1 ${(s.accuracyMean * 100).toStringAsFixed(0)}%',
          badLabel:
              '损失 ${((1 - s.accuracyMean).clamp(0.0, 1.0) * 100).toStringAsFixed(0)}%',
          goodRate: s.accuracyMean.clamp(0.0, 1.0),
          goodColor: s.targetLoad >= 4
              ? const Color(0xFF0891B2)
              : const Color(0xFF16A34A),
        ),
      if (report.summaryByLoad.isEmpty)
        DisplayOutcomeRow(
          label: '总体',
          goodLabel: 'F1 ${(f1Mean * 100).toStringAsFixed(0)}%',
          badLabel:
              '损失 ${((1 - f1Mean).clamp(0.0, 1.0) * 100).toStringAsFixed(0)}%',
          goodRate: f1Mean,
          goodColor: const Color(0xFF16A34A),
        ),
    ],
    miniMetrics: [
      ('F1', '${(f1Mean * 100).toStringAsFixed(1)}%'),
      ('Recall', '${(recallMean * 100).toStringAsFixed(1)}%'),
      ('确认 RT', '${medianRt.toStringAsFixed(0)} ms'),
    ],""",
        """    outcomeTitle: '低负荷 / 高负荷 表现',
    outcomes: () {
      final byLoad = List.of(report.summaryByLoad)
        ..sort((a, b) => a.targetLoad.compareTo(b.targetLoad));
      if (byLoad.isEmpty) {
        return [
          DisplayOutcomeRow(
            label: '总体',
            goodLabel: 'F1 ${(f1Mean * 100).toStringAsFixed(0)}%',
            badLabel:
                '损失 ${((1 - f1Mean).clamp(0.0, 1.0) * 100).toStringAsFixed(0)}%',
            goodRate: f1Mean,
            goodColor: const Color(0xFF16A34A),
          ),
        ];
      }
      final low = byLoad.first;
      final high = byLoad.last;
      return [
        DisplayOutcomeRow(
          label: '低负荷${low.targetLoad}',
          goodLabel: 'F1 ${(low.accuracyMean * 100).toStringAsFixed(0)}%',
          badLabel:
              '损失 ${((1 - low.accuracyMean).clamp(0.0, 1.0) * 100).toStringAsFixed(0)}%',
          goodRate: low.accuracyMean.clamp(0.0, 1.0),
          goodColor: const Color(0xFF16A34A),
        ),
        DisplayOutcomeRow(
          label: '高负荷${high.targetLoad}',
          goodLabel: 'F1 ${(high.accuracyMean * 100).toStringAsFixed(0)}%',
          badLabel:
              '损失 ${((1 - high.accuracyMean).clamp(0.0, 1.0) * 100).toStringAsFixed(0)}%',
          goodRate: high.accuracyMean.clamp(0.0, 1.0),
          goodColor: const Color(0xFF0891B2),
        ),
      ];
    }(),
    miniMetrics: [
      ('F1', '${(f1Mean * 100).toStringAsFixed(1)}%'),
      ('负荷斜率', loadSlope.toStringAsFixed(2)),
      ('确认 RT', '${medianRt.toStringAsFixed(0)} ms'),
    ],""",
    )
    t = t.replace(
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          color: formal[i].accuracy < 0.5
              ? const Color(0xFFF97316)
              : formal[i].targetLoad >= 4
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),""",
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          nullBand: formal[i].rt == null ? 0.42 : 0.08,
          color: formal[i].accuracy < 0.5
              ? const Color(0xFFF97316)
              : formal[i].targetLoad >= 4
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),""",
    )
    write_utf8(path, t)


def patch_soc() -> None:
    path = PAGES / "soc_combined_rpt.dart"
    t = read_utf8(path)
    t = t.replace(
        """  final optimal = solved.where((t) => t.excessMoves == 0).length;
  final optimalRate = solved.isEmpty ? 0.0 : optimal / solved.length;
  final illegal = formal.fold<int>(0, (a, t) => a + t.illegalMoveAttempts);
  final moveAttempts =
      formal.fold<int>(0, (a, t) => a + t.moveCount + t.illegalMoveAttempts);
  final illegalInhib =
      moveAttempts == 0 ? 1.0 : 1 - (illegal / moveAttempts);""",
        """  final optimal = solved.where((t) => t.excessMoves == 0).length;
  final optimalRate = solved.isEmpty ? 0.0 : optimal / solved.length;
  final planningEff = solved.isEmpty
      ? 0.0
      : solved
              .map((t) => t.moveCount <= 0
                  ? 0.0
                  : (t.minMoves / t.moveCount).clamp(0.0, 1.0))
              .reduce((a, b) => a + b) /
          solved.length;
  final illegal = formal.fold<int>(0, (a, t) => a + t.illegalMoveAttempts);
  final validMoves = formal.fold<int>(0, (a, t) => a + t.moveCount);
  final illegalInhib =
      validMoves == 0 ? 1.0 : 1 / (1 + illegal / validMoves);""",
    )
    t = t.replace(
        "      score: referencePercentile(optimalRate, mean: 0.45, sd: 0.18),",
        "      score: referencePercentile(planningEff, mean: 0.70, sd: 0.15),",
    )
    t = t.replace(
        """    miniMetrics: [
      ('额外步', meanExcess.toStringAsFixed(1)),
      ('非法抑制', '${(illegalInhib * 100).toStringAsFixed(0)}%'),
      ('难题解决', '${(hardSolve * 100).toStringAsFixed(0)}%'),
    ],""",
        """    miniMetrics: [
      ('规划效率', '${(planningEff * 100).toStringAsFixed(0)}%'),
      ('额外步', meanExcess.toStringAsFixed(1)),
      ('非法抑制', '${(illegalInhib * 100).toStringAsFixed(0)}%'),
      ('难题解决', '${(hardSolve * 100).toStringAsFixed(0)}%'),
    ],""",
    )
    t = t.replace(
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].solveTimeMs?.toDouble(),
          color: !(formal[i].solved && !formal[i].timedOut)
              ? const Color(0xFFF97316)
              : formal[i].minMoves >= 4
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),""",
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].solveTimeMs?.toDouble(),
          nullBand: (formal[i].solveTimeMs == null ||
                  !(formal[i].solved && !formal[i].timedOut))
              ? 0.42
              : 0.08,
          color: !(formal[i].solved && !formal[i].timedOut)
              ? const Color(0xFFF97316)
              : formal[i].minMoves >= 4
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),""",
    )
    write_utf8(path, t)


def patch_swm() -> None:
    path = PAGES / "swm_combined_rpt.dart"
    t = read_utf8(path)
    t = t.replace(
        """  final excessTouches = formal.isEmpty
      ? 0.0
      : formal
              .map((t) => (t.touches.length - t.tokensRequired).clamp(0, 99))
              .reduce((a, b) => a + b) /
          formal.length;
  final durations = formal
      .where((t) => t.durationMs != null)
      .map((t) => t.durationMs!.toDouble())
      .toList();
  final medianDur = medianOf(durations);""",
        """  final totalTouches = formal.fold<int>(0, (a, t) => a + t.touches.length);
  final minTouches = formal.fold<int>(0, (a, t) => a + t.tokensRequired);
  final excessRatio = totalTouches <= 0
      ? 0.0
      : ((totalTouches - minTouches).clamp(0, totalTouches)) / totalTouches;
  final tokensFound = formal.fold<int>(0, (a, t) => a + t.tokensFound);
  final totalMs = formal.fold<int>(0, (a, t) => a + (t.durationMs ?? 0));
  final tokensPerMin =
      totalMs <= 0 ? 0.0 : tokensFound / (totalMs / 60000.0);
  final completionEff = completion * tokensPerMin;
  final durations = formal
      .where((t) => t.durationMs != null)
      .map((t) => t.durationMs!.toDouble())
      .toList();
  final medianDur = medianOf(durations);""",
    )
    t = t.replace(
        """    DisplayRadarAxis(
      label: '搜索效率',
      score: referencePercentile(
        excessTouches,
        mean: 3.0,
        sd: 2.0,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '完成效能',
      score: referencePercentile(completion, mean: 0.90, sd: 0.10),
    ),""",
        """    DisplayRadarAxis(
      label: '搜索效率',
      score: referencePercentile(
        excessRatio,
        mean: 0.25,
        sd: 0.15,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '完成效能',
      score: referencePercentile(completionEff, mean: 8.0, sd: 3.0),
    ),""",
    )
    t = t.replace(
        """    miniMetrics: [
      ('策略分', meanStrategy.toStringAsFixed(1)),
      ('Within', meanWithin.toStringAsFixed(1)),
      ('Between', meanBetween.toStringAsFixed(1)),
      ('题时', '${medianDur.toStringAsFixed(0)} ms'),
    ],""",
        """    miniMetrics: [
      ('多余点击比', excessRatio.toStringAsFixed(2)),
      ('完成效能', completionEff.toStringAsFixed(1)),
      ('Within', meanWithin.toStringAsFixed(1)),
      ('Between', meanBetween.toStringAsFixed(1)),
      ('题时', '${medianDur.toStringAsFixed(0)} ms'),
    ],""",
    )
    t = t.replace(
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].durationMs?.toDouble(),
          color: formal[i].completed
              ? (formal[i].boxCount >= 6
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A))
              : const Color(0xFFF97316),
        ),""",
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].durationMs?.toDouble(),
          nullBand: (formal[i].durationMs == null || !formal[i].completed)
              ? 0.42
              : 0.08,
          color: formal[i].completed
              ? (formal[i].boxCount >= 6
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A))
              : const Color(0xFFF97316),
        ),""",
    )
    write_utf8(path, t)


def patch_rt() -> None:
    path = PAGES / "rt_combined_rpt.dart"
    t = read_utf8(path)
    t = t.replace(
        """    DisplayRadarAxis(
      label: '等待控制',
      score: referencePercentile(
        prematureRate,
        mean: 0.05,
        sd: 0.04,
        higherIsBetter: false,
      ),
    ),""",
        """    DisplayRadarAxis(
      label: '等待控制',
      score: referencePercentile(
        1 - prematureRate,
        mean: 0.95,
        sd: 0.04,
      ),
    ),""",
    )
    t = t.replace(
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          color: !_rtIsCorrect(formal[i])
              ? const Color(0xFFF97316)
              : formal[i].difficultyLevel >= 2
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),""",
        """        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          nullBand: (formal[i].isMiss ||
                  formal[i].isPremature ||
                  formal[i].rt == null)
              ? 0.42
              : 0.08,
          color: !_rtIsCorrect(formal[i])
              ? const Color(0xFFF97316)
              : formal[i].difficultyLevel >= 2
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),""",
    )
    write_utf8(path, t)


def patch_tmt() -> None:
    path = PAGES / "tmt_combined_rpt.dart"
    t = read_utf8(path)
    if "baRatio" not in t:
        t = t.replace(
            """  final switchCost = (partA.isEmpty || partB.isEmpty)
      ? 0.0
      : meanOf(partB.map((t) => t.totalDurationMs.toDouble()).toList()) -
          meanOf(partA.map((t) => t.totalDurationMs.toDouble()).toList());""",
            """  final meanA = partA.isEmpty
      ? 0.0
      : meanOf(partA.map((t) => t.totalDurationMs.toDouble()).toList());
  final meanB = partB.isEmpty
      ? 0.0
      : meanOf(partB.map((t) => t.totalDurationMs.toDouble()).toList());
  final switchCost =
      (partA.isEmpty || partB.isEmpty) ? 0.0 : meanB - meanA;
  final baRatio = meanA <= 0 ? 0.0 : meanB / meanA;""",
        )
    if "('B/A'" not in t:
        t = t.replace(
            """    miniMetrics: [
      ('A 速度', '${aSpl.toStringAsFixed(2)} s/连'),
      ('B 速度', '${bSpl.toStringAsFixed(2)} s/连'),
      ('B−A', '${(switchCost / 1000).toStringAsFixed(1)} s'),
    ],""",
            """    miniMetrics: [
      ('A 速度', '${aSpl.toStringAsFixed(2)} s/连'),
      ('B 速度', '${bSpl.toStringAsFixed(2)} s/连'),
      ('B−A', '${(switchCost / 1000).toStringAsFixed(1)} s'),
      ('B/A', baRatio.toStringAsFixed(2)),
    ],""",
        )
    write_utf8(path, t)


def patch_aprime() -> None:
    path = ROOT / "lib" / "Controller" / "rvp_behavior_controller.dart"
    t = read_utf8(path)
    # Ensure Stanislaw & Todorov piecewise A'; drop unused dart:math if unused.
    desired = """  /// \u975e\u53c2\u6570\u7075\u654f\u5ea6 A\u2032\uff08Stanislaw & Todorov, 1999\uff09
  static double? computeAPrime(int hits, int misses, int fa, int cr) {
    final n = hits + misses;
    final f = fa + cr;
    if (n == 0 || f == 0) return null;
    final h = (hits / n).clamp(0.0, 1.0);
    final falseAlarm = (fa / f).clamp(0.0, 1.0);
    if (h >= falseAlarm) {
      final denom = 4 * h * (1 - falseAlarm);
      if (denom <= 0) return h == falseAlarm ? 0.5 : 1.0;
      return (0.5 + ((h - falseAlarm) * (1 + h - falseAlarm)) / denom)
          .clamp(0.0, 1.0);
    }
    final denom = 4 * falseAlarm * (1 - h);
    if (denom <= 0) return 0.0;
    return (0.5 - ((falseAlarm - h) * (1 + falseAlarm - h)) / denom)
        .clamp(0.0, 1.0);
  }"""
    # Replace existing computeAPrime body via marker
    start = t.find("static double? computeAPrime")
    if start < 0:
        raise RuntimeError("computeAPrime not found")
    # include preceding doc comment if present
    doc = t.rfind("///", 0, start)
    if doc < 0 or start - doc > 120:
        doc = start
    end = t.find("\n  RvpReportData buildReport", start)
    if end < 0:
        raise RuntimeError("buildReport marker not found")
    t = t[:doc] + desired + "\n\n" + t[end + 1 :]
    if "import 'dart:math';" in t:
        # unused after removing any _z helper
        t = t.replace("import 'dart:math';\n", "")
    write_utf8(path, t)


def rewrite_four_reports() -> list[str]:
    extract = ROOT / "tool" / "_extract"
    written: list[str] = []
    for name in [
        "igt_combined_rpt.dart",
        "cgt_combined_rpt.dart",
        "raven_combined_rpt.dart",
        "motor_combined_rpt.dart",
    ]:
        src = extract / name
        if not src.exists():
            raise FileNotFoundError(src)
        t = read_utf8(src)
        t = t.replace(REL_IMPORT, PKG_IMPORT)
        # Ensure behaviorHigherIsBetter on IGT/CGT/Raven if missing
        if name == "igt_combined_rpt.dart" and "behaviorHigherIsBetter" not in t:
            t = t.replace(
                """      behaviorMean: 10,
      behaviorSd: 20,
      behaviorAbility:""",
                """      behaviorMean: 10,
      behaviorSd: 20,
      behaviorHigherIsBetter: true,
      behaviorAbility:""",
            )
        if name == "cgt_combined_rpt.dart" and "behaviorHigherIsBetter" not in t:
            t = t.replace(
                """      behaviorMean: 0.75,
      behaviorSd: 0.12,
      behaviorAbility:""",
                """      behaviorMean: 0.75,
      behaviorSd: 0.12,
      behaviorHigherIsBetter: true,
      behaviorAbility:""",
            )
        if name == "raven_combined_rpt.dart" and "behaviorHigherIsBetter" not in t:
            t = t.replace(
                """      behaviorMean: 0.70,
      behaviorSd: 0.15,
      behaviorAbility:""",
                """      behaviorMean: 0.70,
      behaviorSd: 0.15,
      behaviorHigherIsBetter: true,
      behaviorAbility:""",
            )
        dest = PAGES / name
        write_utf8(dest, t)
        written.append(str(dest.relative_to(ROOT)))
    return written


def fix_game_imports() -> list[str]:
    changed: list[str] = []
    mapping = {
        "igt_game.dart": "igt_combined_rpt.dart",
        "cgt_game.dart": "cgt_combined_rpt.dart",
        "raven_game.dart": "raven_combined_rpt.dart",
        "motor_game.dart": "motor_combined_rpt.dart",
    }
    for game, rpt in mapping.items():
        path = PAGES / game
        if not path.exists():
            continue
        t = read_utf8(path)
        pkg = (
            "import 'package:cognitive_psychological_assessment_system/"
            f"Pages/{rpt}';"
        )
        rel = f"import '{rpt}';"
        if rel in t:
            t = t.replace(rel, pkg)
            write_utf8(path, t)
            changed.append(str(path.relative_to(ROOT)))
        elif pkg not in t and rpt in t:
            # leave as-is if already package
            pass
    return changed


def main() -> None:
    changed_imports = fix_imports()
    patch_dms()
    patch_pal()
    patch_dotprobe()
    patch_rvp()
    patch_wcst()
    patch_mot()
    patch_soc()
    patch_swm()
    patch_rt()
    patch_tmt()
    patch_aprime()
    rewritten = rewrite_four_reports()
    game_imports = fix_game_imports()
    # re-run import fix after rewrite (four files may still need package)
    changed_imports2 = fix_imports()
    print("IMPORTS:", changed_imports + changed_imports2)
    print("REWRITTEN:", rewritten)
    print("GAME_IMPORTS:", game_imports)
    # sanity
    igt = read_utf8(PAGES / "igt_combined_rpt.dart")
    assert "\u957f\u671f\u51b3\u7b56" in igt  # 长期决策
    assert PKG_IMPORT in igt
    dms = read_utf8(PAGES / "dms_combined_rpt.dart")
    assert "errorRecovery" in dms
    assert "\u9519\u8bef\u6062\u590d" in dms  # 错误恢复
    print("OK")


if __name__ == "__main__":
    main()
