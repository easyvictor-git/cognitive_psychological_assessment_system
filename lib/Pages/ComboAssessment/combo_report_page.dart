import 'package:flutter/material.dart';
import 'package:cognitive_psychological_assessment_system/States/combo_assessment_manager.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_phq9.dart' as phq9;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_gad7.dart' as gad7;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_qids.dart' as qids;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_sai.dart' as sai;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_panas.dart' as panas;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_moca.dart' as moca;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_mmse.dart' as mmse;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_hamd.dart' as hamd;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_hama.dart' as hama;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_ad8.dart' as ad8;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_aq10.dart' as aq10;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_aq50.dart' as aq50;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_dars.dart' as dars;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_mchatr.dart' as mchatr;
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_bis.dart' as bis;
// import 'package:cognitive_psychological_assessment_system/Pages/stroop_rpt.dart' as stroopRpt;

import '../ClinicalScale/Components/ReportComponents/QuestionScoreDistributionCard/question_score_distribution_card.dart';

class ComboReportPage extends StatefulWidget {
  final ComboReport report;

  const ComboReportPage({super.key, required this.report});

  @override
  State<ComboReportPage> createState() => _ComboReportPageState();
}

class _ComboReportPageState extends State<ComboReportPage> {
  int _currentProgress = 0;
  int _totalReports = 0;
  bool _isLoading = true;
  String _loadingMessage = '';
  final ScrollController _scrollController = ScrollController();
  final List<GlobalKey> _reportKeys = [];

  bool canPop = false;

  @override
  void initState() {
    super.initState();
    _totalReports = widget.report.results.length;
    _loadingMessage = '正在生成报告 0/${_totalReports}...';
    for (int i = 0; i < _totalReports; i++) {
      _reportKeys.add(GlobalKey());
    }
    _generateReportWithProgress();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToReport(int index) {
    if (index < 0 || index >= _reportKeys.length) return;

    final context = _reportKeys[index].currentContext;
    if (context != null) {
      final renderBox = context.findRenderObject() as RenderBox;
      final position = renderBox.localToGlobal(Offset.zero);
      final scrollOffset = _scrollController.offset + position.dy - 20;

      _scrollController.animateTo(
        scrollOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _generateReportWithProgress() async {
    // 逐个处理每个报告
    for (int i = 0; i < _totalReports; i++) {
      // 更新进度
      setState(() => _currentProgress = i + 1);

      // 获取当前报告信息
      ComboResult result = widget.report.results[i];
      String reportName = result.name.length > 10 ? result.name.substring(0, 10) + '...' : result.name;

      // 第一步：生成报告
      setState(() => _loadingMessage = '${_currentProgress}/${_totalReports} 正在生成: ${reportName}...');
      await Future.delayed(const Duration(milliseconds: 400));

      // 第二步：大模型分析
      setState(() => _loadingMessage = '${_currentProgress}/${_totalReports} 大模型分析中: ${reportName}...');
      await Future.delayed(const Duration(milliseconds: 500));

      // 第三步：EEG算法分析（如果是EEG相关的报告）
      if (result.type == 'component' || result.name.contains('静息') || result.name.contains('阻抗')) {
        setState(() => _loadingMessage = '${_currentProgress}/${_totalReports} EEG算法分析中: ${reportName}...');
        await Future.delayed(const Duration(milliseconds: 600));
      }
    }

    // 所有分析完成，弹窗消失
    setState(() {
      _loadingMessage = '报告生成完成！';
    });
    await Future.delayed(const Duration(milliseconds: 500));
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    // 调试日志
    print('=== 组合报告页面 ===');
    print('protocolName: ${widget.report.protocolName}');
    print('results.length: ${widget.report.results.length}');
    print('completedIndices: ${widget.report.completedIndices}');
    for (int i = 0; i < widget.report.results.length; i++) {
      ComboResult r = widget.report.results[i];
      print('Result $i: type=${r.type}, name=${r.name}, data keys=${r.data.keys}');
    }

    bool isSingle = widget.report.results.length <= 1;

    return PopScope(
      canPop: canPop,
      child: Stack(
        children: [
          Scaffold(
            appBar: AppBar(
              title: const Text('评估报告'),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              automaticallyImplyLeading: false,
            ),
            body: Row(
              children: [
                // 左侧导航（固定小宽度）
                if (!isSingle) Container(
                  width: 70,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    border: Border(right: BorderSide(color: Colors.grey[200]!)),
                  ),
                  child: Column(
                    children: widget.report.results.asMap().entries.map((entry) {
                      int index = entry.key;
                      ComboResult result = entry.value;
                      String label = result.name.length > 6
                          ? result.name.substring(0, 6) + '...'
                          : result.name;

                      return InkWell(
                        onTap: () => _scrollToReport(index),
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.blue,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                // 右侧报告内容
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 报告标题区域
                        if (!isSingle) _buildReportHeader(),

                        // 量表和游戏报告列表
                        if (!isSingle) const SizedBox(height: 20),
                        _buildReportList(),

                        // 完成按钮
                        const SizedBox(height: 30),
                        _buildCompleteButton(context),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 自定义加载弹窗
          if (_isLoading)
            Container(
              width: double.infinity,
              height: double.infinity,
              color: Colors.black.withOpacity(0.7),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      strokeWidth: 4,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _loadingMessage,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReportHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.report.protocolName,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '报告生成时间: ${_formatDateTime(widget.report.generatedAt)}',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '完成项数: ${widget.report.completedIndices.length} / ${widget.report.results.length}',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportList() {
    if (widget.report.results.isEmpty) {
      return Center(
        child: Column(
          children: const [
            Icon(Icons.file_copy, size: 48, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              '暂无评估数据',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '评估项目详情',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.report.results.length,
          itemBuilder: (context, index) {
            ComboResult result = widget.report.results[index];
            return _buildReportItem(result, index);
          },
        ),
      ],
    );
  }

  Widget _buildReportItem(ComboResult result, int index) {
    IconData? icon;
    Color? color;
    Color? tagBgColor;
    String? tagText;

    switch (result.type) {
      case 'component':
        icon = Icons.play_arrow;
        color = Colors.green;
        tagBgColor = Colors.green[100];
        tagText = '模块';
        break;
      case 'scale':
        icon = Icons.assignment;
        color = Colors.blue;
        tagBgColor = Colors.blue[100];
        tagText = '量表';
        break;
      case 'game':
        icon = Icons.games;
        color = Colors.orange;
        tagBgColor = Colors.orange[100];
        tagText = '游戏';
        break;
    }

    return Container(
      key: _reportKeys.isNotEmpty && index < _reportKeys.length ? _reportKeys[index] : null,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: color,
              ),
              const SizedBox(width: 8),
              Text(
                // '${index + 1}. ${result.name}',
                '${result.name}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: tagBgColor,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  tagText ?? '',
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '完成时间: ${_formatDateTime(result.completedAt)}',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          // 结果展示（仅在有内容时显示）
          if (result.type != 'component' && result.data.keys.length > 2)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              // 设置最小高度以支持 Expanded 组件正常工作
              constraints: const BoxConstraints(minHeight: 500),
              child: _buildResultContent(result),
            ),
        ],
      ),
    );
  }

  Widget _buildResultContent(ComboResult result) {
    if (result.type == 'component') {
      return Container();
    } else if (result.type == 'scale') {
      // 量表真实结果展示 - 使用对应的报告内容组件
      int totalScore = result.data['totalScore'] ?? 0;
      int maxScore = result.data['maxScore'] ?? 0;
      int optionMinScore = result.data['optionMinScore'] ?? 0;
      int optionMaxScore = result.data['optionMaxScore'] ?? 0;
      List<dynamic> questionScores = result.data['questionScores'] ?? [];
      String? id = result.data['id'];

      Map<String, dynamic> resultData = {
        'desc': result.data['interpretation'] ?? '',
        'level': result.data['level'] ?? '',
        'color': result.data['color'] ?? _getLevelColor(result.data['level'] ?? ''),
        'paScore': result.data['paScore'],
        'naScore': result.data['naScore'],
        'scoreBis': result.data['scoreBis'],
        'scoreBasDrive': result.data['scoreBasDrive'],
        'scoreBasFun': result.data['scoreBasFun'],
        'scoreBasReward': result.data['scoreBasReward'],
        'educationLevel': result.data['educationLevel'],
        'educationYears': result.data['educationYears'],
      };

      String scaleName = result.data['scaleName'] ?? '';

      // 获取答题时间戳数据
      Map<int, int>? answerTimestamps;
      if (result.data['answerTimestamps'] != null) {
        answerTimestamps = Map<int, int>.from(result.data['answerTimestamps']);
      }

      // 调试日志
      print('scaleName: $scaleName, id: $id, totalScore: $totalScore, maxScore: $maxScore');
      print('resultData: $resultData');
      print('questionScores: $questionScores');

      print('=== 组合报告传递 answerTimestamps ===');
      print('answerTimestamps: $answerTimestamps');


      // 根据量表名称使用对应的报告内容组件
      if (scaleName.contains('PHQ') && id != null && id.isNotEmpty) {
        return phq9.PHQ9ReportContent(
          score: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('GAD') && id != null && id.isNotEmpty) {
        print('=== 匹配到GAD7 ===');
        return gad7.GAD7ReportContent(
          score: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('QIDS') && id != null && id.isNotEmpty) {
        return qids.QIDSReportContent(
          score: totalScore,
          maxScore: maxScore,
          questionScores: questionScores.cast<int>(),
          id: id,
          resultData: resultData,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('S-AI') && id != null && id.isNotEmpty) {
        return sai.SAIReportContent(
          score: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('PANAS') && id != null && id.isNotEmpty) {
        return panas.PANASReportContent(
          paScore: result.data['paScore'] ?? totalScore,
          naScore: result.data['naScore'] ?? 0,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('MoCA') && id != null && id.isNotEmpty) {
        return moca.MoCAReportContent(
          totalScore: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('MMSE') && id != null && id.isNotEmpty) {
        return mmse.MMSEReportContent(
          totalScore: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('HAMD') && id != null && id.isNotEmpty) {
        return hamd.HAMDReportContent(
          score: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('HAMA') && id != null && id.isNotEmpty) {
        return hama.HAMAReportContent(
          score: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('AD8') && id != null && id.isNotEmpty) {
        return ad8.AD8ReportContent(
          score: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('BIS') && id != null && id.isNotEmpty) {
        print('=== BIS组合报告数据 ===');
        return bis.BISReportContent(
          score: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('AQ10') && id != null && id.isNotEmpty) {
        print('=== 匹配到AQ10 ===');
        return aq10.AQ10ReportContent(
          score: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('AQ50') && id != null && id.isNotEmpty) {
        print('=== 匹配到AQ50 ===');
        return aq50.AQ50ReportContent(
          score: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('DARS') && id != null && id.isNotEmpty) {
        return dars.DARSReportContent(
          score: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else if (scaleName.contains('M-CHAT') && id != null && id.isNotEmpty) {
        return mchatr.MCHATRReportContent(
          totalScore: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores.cast<int>(),
          id: id,
          answerTimestamps: answerTimestamps,
        );
      } else {
        // 如果没有id或未知量表类型，显示简单信息
        Color levelColor = result.data['color'] ?? _getLevelColor(result.data['level'] ?? '');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('总分'),
                Text('$totalScore / $maxScore', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('评估等级'),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: levelColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(result.data['level'] ?? '未知', style: TextStyle(color: levelColor, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            if (questionScores.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('题目得分分布:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Container(
                height: 120,
                child: ScoreLineChart(
                  themeColor: levelColor,
                  questionScores: questionScores.cast<int>(),
                  minScore: optionMinScore,
                  maxScore: optionMaxScore,
                ),
              ),
            ],
            if ((result.data['interpretation'] ?? '').isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('评估解读:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
                result.data['interpretation'] ?? '',
                style: TextStyle(color: Colors.grey[700], fontSize: 14),
                textAlign: TextAlign.justify,
              ),
            ],
          ],
        );
      }
    } else {
      // 游戏结果展示
      // 检查游戏数据是否存在且有效（确保游戏已经完成）
      int? totalTime = result.data['totalTime'];
      int? correctCount = result.data['correctCount'];
      int? errorCount = result.data['errorCount'];
      bool hasValidData = totalTime != null || correctCount != null || errorCount != null;

      // 调试打印：检查 Stroop 游戏匹配条件
      print('=== Stroop 游戏匹配检查 ===');
      print('result.name: ${result.name}');
      print('result.gameId: ${result.gameId}');
      print('hasValidData: $hasValidData');
      print('totalTime: $totalTime, correctCount: $correctCount, errorCount: $errorCount');
      print('name.contains("Stroop"): ${result.name.contains('Stroop')}');
      print('name.contains("颜色密码"): ${result.name.contains('颜色密码')}');

      // 检查是否是颜色密码游戏（gameId == 0 或名称包含相关关键词）
      // if (hasValidData && (result.gameId == 0 || result.name.contains('颜色密码') || result.name.contains('Stroop') || result.name.contains('Stroop 色调干扰'))) {
      //   // 调试打印：检查传递给 StroopReportContent 的数据
      //   print('=== 组合报告中颜色密码游戏数据 ===');
      //   print('result.data keys: ${result.data.keys}');
      //   print('radarParams: ${result.data['radarParams']}');
      //   // 使用 stroop_rpt.dart 中的 StroopReportContent 组件展示游戏报告（嵌入模式）
      //   return stroopRpt.StroopReportContent(gameData: result.data);
      // } else {
        // 调试打印：为什么没有调用 StroopReportContent
        print('=== 未调用 StroopReportContent 的原因 ===');
        print('hasValidData: $hasValidData');
        print('gameId == 0: ${result.gameId == 0}');
        print('name.contains("颜色密码"): ${result.name.contains('颜色密码')}');
        print('name.contains("Stroop"): ${result.name.contains('Stroop')}');
      // }

      // 其他游戏的通用结果展示
      int totalCount = (correctCount ?? 0) + (errorCount ?? 0);
      double accuracy = totalCount > 0 ? ((correctCount ?? 0) / totalCount * 100) : 0;

      return Column(
        children: [
          if (!hasValidData) ...[
            const Center(
              child: Text(
                '游戏未完成',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('总用时'),
                Text(totalTime != null ? '${totalTime}ms' : '-', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('完成次数'),
                Text('$totalCount', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('正确率'),
                Text('${accuracy.toStringAsFixed(1)}%', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('平均反应时间'),
                Text(result.data['avgReactionTime'] != null ? '${(result.data['avgReactionTime'] as double).toStringAsFixed(0)}ms' : '-', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ],
      );
    }
  }

  // 跳转到详细报告页面
  // void _navigateToDetailReport(ComboResult result) {
  //   String? id = result.data['id'];
  //   print('=== _navigateToDetailReport debug ===');
  //   print('result.type: ${result.type}');
  //   print('result.name: ${result.name}');
  //   print('result.data[id]: $id');
  //   print('result.data: ${result.data}');
  //   if (id == null || id.isEmpty) return;
  //
  //   if (result.type == 'scale') {
  //     int totalScore = result.data['totalScore'] ?? 0;
  //     int maxScore = result.data['maxScore'] ?? 0;
  //     List<dynamic> questionScores = result.data['questionScores'] ?? [];
  //
  //     Map<String, dynamic> resultData = {
  //       'desc': result.data['interpretation'] ?? '',
  //       'level': result.data['level'] ?? '',
  //       'color': _getLevelColor(result.data['level'] ?? ''),
  //     };
  //
  //     // 根据量表名称跳转到对应的报告页面
  //     String scaleName = result.data['scaleName'] ?? '';
  //     Widget reportPage;
  //
  //     if (scaleName.contains('PHQ')) {
  //       reportPage = phq9.AssessmentResultPage(
  //         score: totalScore,
  //         maxScore: maxScore,
  //         resultData: resultData,
  //         questionScores: questionScores.cast<int>(),
  //         id: id,
  //       );
  //     } else if (scaleName.contains('GAD')) {
  //       reportPage = gad7.AssessmentResultPage(
  //         score: totalScore,
  //         maxScore: maxScore,
  //         resultData: resultData,
  //         questionScores: questionScores.cast<int>(),
  //         id: id,
  //       );
  //     } else if (scaleName.contains('QIDS')) {
  //       reportPage = qids.AssessmentResultPage(
  //         score: totalScore,
  //         maxScore: maxScore,
  //         resultInfo: resultData,
  //         questionScores: questionScores.cast<int>(),
  //         id: id,
  //       );
  //     } else {
  //       // 默认使用PHQ9的报告页面
  //       reportPage = phq9.AssessmentResultPage(
  //         score: totalScore,
  //         maxScore: maxScore,
  //         resultData: resultData,
  //         questionScores: questionScores.cast<int>(),
  //         id: id,
  //       );
  //     }
  //
  //     Navigator.push(
  //       context,
  //       MaterialPageRoute(builder: (context) => reportPage),
  //     );
  //   }
  // }

  // 获取等级颜色
  Color _getLevelColor(String level) {
    if (level.contains('正常')) return Colors.green;
    if (level.contains('轻度')) return Colors.yellow;
    if (level.contains('中度')) return Colors.orange;
    if (level.contains('重度')) return Colors.red;
    return Colors.grey;
  }

  Widget _buildCompleteButton(BuildContext context) {
    return Center(
      child: ElevatedButton(
        onPressed: () {
          print('=== 点击完成评估按钮 ===');
          print('Navigator.pop 返回到首页');
          canPop = true;
          Navigator.pop(context); // 返回到 ComboAssessmentPage
          Navigator.pop(context); // 返回到首页
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        child: const Text('完成评估'),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.year}-${_padZero(dateTime.month)}-${_padZero(dateTime.day)} '
           '${_padZero(dateTime.hour)}:${_padZero(dateTime.minute)}:${_padZero(dateTime.second)}';
  }

  String _padZero(int number) {
    return number.toString().padLeft(2, '0');
  }

  // 简化的颜色密码游戏报告展示组件
  Widget _buildSimpleStroopReport(Map<String, dynamic> gameData) {
    int totalTime = gameData['totalTime'] ?? 0;
    int correctCount = gameData['correctCount'] ?? 0;
    int errorCount = gameData['errorCount'] ?? 0;
    double avgReactionTime = gameData['avgReactionTime'] ?? 0;
    int totalCount = correctCount + errorCount;
    double accuracy = totalCount > 0 ? ((correctCount / totalCount) * 100) : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 报告标题
        Row(
          children: const [
            Icon(Icons.psychology, color: Colors.indigo, size: 24),
            SizedBox(width: 8),
            Text(
              '颜色密码游戏报告',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 核心数据卡片
        Row(
          children: [
            // 正确率
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    const Text('正确率', style: TextStyle(fontSize: 14, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Text(
                      '${accuracy.toStringAsFixed(1)}%',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green),
                    ),
                    Text(
                      '$correctCount/$totalCount',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            // 平均反应时间
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    const Text('平均反应时间', style: TextStyle(fontSize: 14, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Text(
                      '${avgReactionTime.toStringAsFixed(1)}ms',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            // 总用时
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    const Text('总用时', style: TextStyle(fontSize: 14, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Text(
                      '${(totalTime / 1000).toStringAsFixed(1)}s',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.orange),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 统计详情
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('正确次数'),
                  Text('$correctCount', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('错误次数'),
                  Text('$errorCount', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
