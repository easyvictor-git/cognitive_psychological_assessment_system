import 'package:flutter/material.dart';

import '../../../../Common/Algorithms/eeg_analyzer.dart';
import '../ReportComponents/BrainTopographyGridCard/brain_topography_grid_card.dart';
import '../ReportComponents/QuestionScoreDistributionCard/question_score_distribution_card.dart';
import '../ReportComponents/TotalScoreCard/total_score_card.dart';
import '../ReportComponents/ERPOverlayCard/erp_overlay_card.dart';
import '../ReportComponents/ThetaStackCard/theta_stack_card.dart';

class CommonChartsGroup extends StatelessWidget {
  const CommonChartsGroup({
    super.key,
    required this.score,
    required this.totalMaxScore,
    this.optionMinScore = 0,
    required this.optionMaxScore,
    required this.resultData,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,  // 可选参数
    this.eegResult,
  });

  final int score;
  final int totalMaxScore;
  final int optionMinScore;
  final int optionMaxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;  // 答题时间戳（可选）
  final StroopEEGResult? eegResult;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 分数展示卡片
        Container(
          width: double.infinity,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 左侧分数展示卡片
              Expanded(
                flex: 1,
                child: TotalScoreCard(
                  score: score,
                  maxScore: totalMaxScore,
                  resultData: resultData,
                ),
              ),
              const SizedBox(width: 20),
              // 右侧坐标图
              Expanded(
                flex: 1,
                child: QuestionScoreDistributionCard(
                  resultData: resultData,
                  questionScores: questionScores,
                  minScore: optionMinScore,
                  maxScore: optionMaxScore,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Container(
          width: double.infinity,
          height: 450,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: BrainTopographyGridCard(eegResult: eegResult)),
              SizedBox(width: 16),
              Expanded(child: ERPOverlayCard(eegResult: eegResult)),
              SizedBox(width: 16),
              Expanded(child: ThetaStackCard(eegResult: eegResult)),
            ],
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}
