import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';

import '../../../../Common/Algorithms/eeg_analyzer.dart';
import '../../../../Common/Algorithms/paradigm_analyzer.dart';
import '../../../../Routers/router.dart';
import '../CommonChartsGroup/common_charts_group.dart';

// 1. 定义通用配置类
class ScaleReportConfig {
  final String paradigmId;
  final String scaleName;
  final String defaultDesc;
  final Color themeColor;
  final String? level;
  final Widget? disclaimerWidget; // 自定义免责声明

  const ScaleReportConfig({
    required this.paradigmId,
    required this.scaleName,
    required this.defaultDesc,
    required this.themeColor,
    this.level,
    this.disclaimerWidget,
  });
}

// 2. 通用报告内容组件
class ScaleReportContent extends StatefulWidget {
  final int score;
  final int maxScore;
  final int? optionMinScore;
  final int optionMaxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;
  final ScaleReportConfig config;

  const ScaleReportContent({
    super.key,
    required this.score,
    required this.maxScore,
    this.optionMinScore,
    required this.optionMaxScore,
    required this.resultData,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,
    required this.config,
  });

  @override
  State<ScaleReportContent> createState() => _ScaleReportContentState();
}

class _ScaleReportContentState extends State<ScaleReportContent> {
  String? analysisContent;
  bool isLoading = true;
  StroopEEGResult? _eegResult;

  @override
  void initState() {
    super.initState();

    // 从 resultData 读取已有数据
    String AIDesc = widget.resultData['AIDesc'] ?? '';
    Map<String, dynamic>? eegResult = widget.resultData['eegResult'] as Map<String, dynamic>?;

    if (AIDesc.isNotEmpty) {
      analysisContent = AIDesc;
      isLoading = false;
    } else {
      _fetchAnalysisResult();
    }

    if (eegResult != null) {
      _eegResult = StroopEEGResult.fromJson(eegResult);
    } else {
      _initEEGAnalysis();
    }
  }

  // AI 分析
  Future<void> _fetchAnalysisResult() async {
    try {
      final scoresDetail = widget.questionScores.join('、');
      final analyzer = CognitiveParadigmAnalyzer();
      final result = await analyzer.analyze(
        paradigmId: widget.config.paradigmId,
        indexList: ['scoresDetail'],
        rawData: {
          'scoresDetail': scoresDetail,
          'totalScore': widget.score,
          'paScore': widget.resultData['paScore'],
          'naScore': widget.resultData['naScore'],
          'scoreBis': widget.resultData['scoreBis'],
          'scoreBasDrive': widget.resultData['scoreBasDrive'],
          'scoreBasFun': widget.resultData['scoreBasFun'],
          'scoreBasReward': widget.resultData['scoreBasReward'],
          'educationLevel': widget.resultData['educationLevel'],
          'educationYears': widget.resultData['educationYears'],
        },
        participantInfo: '',
        clinicalContext: '',
      );

      final jsonResult = result.toJson();
      if (jsonResult.containsKey('analysis') && jsonResult['analysis'] is Map) {
        final analysis = jsonResult['analysis'] as Map;
        if (analysis.containsKey('content')) {
          final content = analysis['content'] as String;
          if (mounted) {
            setState(() => analysisContent = content);
          }
          await _updateReportData({'AIDesc': content});
        }
      }
    } catch (e) {
      print('${widget.config.scaleName} AI分析失败: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
          // 如果 AI 分析失败，使用默认描述
          analysisContent ??= widget.config.defaultDesc;
        });
      }
    }
  }

  // EEG 分析
  Future<void> _initEEGAnalysis() async {
    if (widget.answerTimestamps == null || widget.answerTimestamps!.isEmpty) {
      print('=== ${widget.config.scaleName} answerTimestamps 为空，跳过 EEG 分析 ===');
      return;
    }

    try {
      final recordId = globalState.recordId ?? "";

      // 构建 EEGTrial 数组
      final trials = widget.answerTimestamps!.entries.map((entry) {
        return EEGTrial(
          timestamp: entry.value,
          isCorrect: true,
          isMatchColor: true,
        );
      }).toList();

      final result = await EEGAnalyzer().calculateEEG(recordId, trials);

      if (mounted) {
        setState(() => _eegResult = result);
        await _updateReportData({'eegResult': result.toJson()});
      }
    } catch (e) {
      print('${widget.config.scaleName} EEG分析失败: $e');
    }
  }

  // 更新数据
  Future<void> _updateReportData(Map<String, dynamic> data) async {
    try {
      final existingData = widget.resultData ?? {};
      final mergedData = {...existingData, ...data};

      final recordsVO = EvaluationRecordsVO(
        id: widget.id,
        reportData: mergedData,
      );
      await EPStudioCtl.instance.supabaseCtl.updateEvaluationRecord(recordsVO);
    } catch (e) {
      print('更新 ${widget.config.scaleName} 数据失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final description = analysisContent ?? widget.config.defaultDesc;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 20),

        // 分数卡片
        CommonChartsGroup(
          score: widget.score,
          totalMaxScore: widget.maxScore,
          optionMinScore: widget.optionMinScore ?? 0,
          optionMaxScore: widget.optionMaxScore,
          resultData: widget.resultData,
          questionScores: widget.questionScores,
          id: widget.id,
          eegResult: _eegResult,
        ),

        const SizedBox(height: 32),

        // 结果解读
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.analytics_outlined, color: Colors.grey[700]),
                  const SizedBox(width: 8),
                  Text(
                    "结果解读",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 加载状态
              if (isLoading)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: widget.config.themeColor),
                    const SizedBox(width: 12),
                    const Text("正在生成专业分析...", style: TextStyle(color: Colors.grey)),
                  ],
                )
              else
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: Colors.grey[800],
                  ),
                ),

              const SizedBox(height: 24),

              // 自定义免责声明
              widget.config.disclaimerWidget ?? const SizedBox.shrink(),
            ],
          ),
        ),

        const SizedBox(height: 32),
      ],
    );
  }
}
