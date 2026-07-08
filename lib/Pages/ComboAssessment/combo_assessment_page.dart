import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../../States/combo_assessment_manager.dart';
import '../ClinicalScale/scale_ad8.dart';
import '../ClinicalScale/scale_aq10.dart';
import '../ClinicalScale/scale_aq50.dart';
import '../ClinicalScale/scale_bis.dart';
import '../ClinicalScale/scale_dars.dart';
import '../ClinicalScale/scale_gad7.dart';
import '../ClinicalScale/scale_hama.dart';
import '../ClinicalScale/scale_hamd.dart';
import '../ClinicalScale/scale_mchatr.dart';
import '../ClinicalScale/scale_mmse.dart';
import '../ClinicalScale/scale_moca.dart';
import '../ClinicalScale/scale_panas.dart';
import '../ClinicalScale/scale_phq9.dart';
import '../ClinicalScale/scale_qids.dart';
import '../ClinicalScale/scale_sai.dart';
import '../config.dart';
import 'Components/lead_off.dart';
import 'Components/resting_collection.dart';
import 'combo_assessment_complete_page.dart';
import 'combo_report_page.dart';

// ==========================================
// 导航项数据模型（放在类外部作为顶层类）
// ==========================================
class ComboNavItem {
  final String title;       // 显示标题
  final String type;        // 'scale' 或 'game'
  final int index;          // 在各自列表中的索引
  final int? gameId;        // 游戏ID（如果是游戏）
  bool completed;           // 标记是否已完成

  ComboNavItem({
    required this.title,
    required this.type,
    required this.index,
    this.gameId,
    this.completed = false,
  });
}

// ==========================================
// 组合评估页面
// ==========================================
class ComboAssessmentPage extends StatefulWidget {
  final ComboSetupData comboData;
  // 单个范式模式下接收参数
  final Map<String, dynamic> params;

  const ComboAssessmentPage({
    super.key,
    required this.comboData,
    this.params = const {},
  });

  @override
  State<ComboAssessmentPage> createState() => _ComboAssessmentPageState();
}

class _ComboAssessmentPageState extends State<ComboAssessmentPage> {
  List<ComboNavItem> _navItems = [];
  int _selectedIndex = 0;
  final ComboAssessmentManager _comboManager = ComboAssessmentManager();

  bool _inited = false;

  @override
  void initState() {
    super.initState();
    _buildNavItems();
    // 默认选中第一项
    if (_navItems.isNotEmpty) {
      updateSelectedIndex(0);
    }
  }

  @override
  void dispose() {
    // 退出时停止录制并重置状态
    _comboManager.endComboAssessment();
    _comboManager.reset();
    super.dispose();
  }

  void updateSelectedIndex(int index) {
    setState(() {
      _selectedIndex = index;

      if (!_inited) {
        bool isLeadOff = _navItems[index].type == 'component' && _navItems[index].index == 0;

        if (!isLeadOff) {
          _inited = true;
          _initComboAssessment();
        }
      }
    });
  }

  // 初始化组合评估
  Future<void> _initComboAssessment() async {
    await _comboManager.startComboAssessment(
      protocolId: widget.comboData.id,
      protocolName: widget.comboData.title,
      totalItems: _navItems.length,
    );
  }

  // 检查某个索引是否可点击（解锁状态）
  bool _isItemEnabled(int index) {
    return _comboManager.isItemAccessible(index);
  }

  // 标记当前项完成，并自动处理后续逻辑
  void _markCurrentItemCompleted([Map<String, dynamic>? detailedData]) async {
    print('=== _markCurrentItemCompleted ===');
    print('detailedData: $detailedData');
    print('_selectedIndex: $_selectedIndex');
    print('_navItems.length: ${_navItems.length}');
    print('_comboManager.totalItems: ${_comboManager.totalItems}');
    print('_comboManager.currentIndex: ${_comboManager.currentIndex}');

    // 检查组合评估管理器是否已初始化，如果没有则先初始化
    if (_comboManager.totalItems == 0) {
      print('组合评估管理器未初始化，先初始化...');
      await _initComboAssessment();
      // 设置 _inited 为 true
      if (mounted) {
        setState(() {
          _inited = true;
        });
      }
    }

    if (_selectedIndex < _navItems.length) {
      // 创建结果对象
      ComboNavItem currentItem = _navItems[_selectedIndex];
      // 合并基础数据和详细数据
      Map<String, dynamic> resultData = {
        'completedAt': DateTime.now().toIso8601String(),
        'itemIndex': _selectedIndex,
      };
      // 调试打印：检查 detailedData 是否包含 radarParams
      print('=== _markCurrentItemCompleted ===');
      print('detailedData: $detailedData');
      print('detailedData keys: ${detailedData?.keys}');
      print('radarParams in detailedData: ${detailedData?['radarParams']}');
      if (detailedData != null) {
        resultData.addAll(detailedData);
      }
      print('resultData after merge: $resultData');
      print('radarParams in resultData: ${resultData['radarParams']}');
      ComboResult result = ComboResult(
        type: currentItem.type,
        name: currentItem.title,
        scaleId: currentItem.type == 'scale' ? currentItem.index.toString() : null,
        gameId: currentItem.type == 'game' ? currentItem.gameId : null,
        data: resultData,
      );

      // 使用管理器完成当前项
      _comboManager.completeCurrentItem(result);

      // 检查页面是否仍然 mounted，避免 setState() called after dispose() 错误
      if (mounted) {
        setState(() {
          _navItems[_selectedIndex].completed = true;
          // 更新选中索引为管理器的当前索引
          updateSelectedIndex(_comboManager.currentIndex);
        });
      }

      // 检查是否所有项都已完成（不在 setState 中执行导航）
      print('=== 完成检查 ===');
      print('completedIndices.length: ${_comboManager.completedIndices.length}');
      print('_navItems.length: ${_navItems.length}');
      print('completedIndices: ${_comboManager.completedIndices}');
      print('_navItems: ${_navItems.map((e) => e.title).toList()}');
      if (_comboManager.completedIndices.length == _navItems.length) {
        // 所有项完成，显示综合报告
        // print('所有项已完成，跳转到综合报告');
        // _showComboReport();
        print('所有项已完成，退出综合评估');
        _showCompleteDialog();
      }
    }
  }

  // 显示完成页
  void _showCompleteDialog() async {
    // 在显示报告之前停止录制
    await _comboManager.endComboAssessment();

    // 确保 EasyLoading 弹窗已经关闭（可能因为路由切换导致之前的 dismiss 失效）
    if (EasyLoading.isShow) {
      EasyLoading.dismiss(animation: false);
    }

    // 添加一个短暂的延迟确保弹窗完全关闭
    await Future.delayed(const Duration(milliseconds: 100));
    // 跳转到完成页面
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ComboAssessmentCompletePage(
          title: widget.comboData.title,
          onConfirm: () {
            // 可以在这里执行返回首页或其他操作
            Navigator.of(context).pop(); // 如果是从弹窗调用的
            // 或者使用 Navigator.pushReplacementNamed(context, '/home');
          },
        ),
      ),
    );
  }

  // 显示综合报告
  void _showComboReport() async {
    // 在显示报告之前停止录制
    await _comboManager.endComboAssessment();

    // 确保 EasyLoading 弹窗已经关闭（可能因为路由切换导致之前的 dismiss 失效）
    if (EasyLoading.isShow) {
      EasyLoading.dismiss(animation: false);
    }

    // 添加一个短暂的延迟确保弹窗完全关闭
    await Future.delayed(const Duration(milliseconds: 100));

    // 使用 Navigator.push 导航到报告页面，避免路由栈问题
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ComboReportPage(report: _comboManager.generateReport()),
      ),
    );
  }

  void _buildNavItems() {
    _navItems = [];

    // 获取游戏列表
    List<GameData> games = generateMockGames();

    if (widget.comboData.enableLeadOff) {
      String name = '阻抗检测';
      // 简化量表名称（去除括号内的内容和单独的括号）
      String displayName = name.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');
      _navItems.add(ComboNavItem(
        title: displayName,
        type: 'component',
        index: 0,
      ));
    }

    if (widget.comboData.enableRestingCollection) {
      String name = '静息测评';
      // 简化量表名称（去除括号内的内容和单独的括号）
      String displayName = name.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');
      _navItems.add(ComboNavItem(
        title: displayName,
        type: 'component',
        index: 1,
      ));
    }

    // 添加量表
    for (int i = 0; i < widget.comboData.selectedScales.length; i++) {
      String scaleName = widget.comboData.selectedScales[i];
      // 简化量表名称（去除括号内的内容和单独的括号）
      String displayName = scaleName.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');
      _navItems.add(ComboNavItem(
        title: displayName,
        type: 'scale',
        index: i,
      ));
    }

    // 添加游戏
    widget.comboData.selectedGameIds.forEach((gameId, isSelected) {
      if (isSelected) {
        String gameTitle = '未知游戏';
        for (var game in games) {
          if (game.id == gameId) {
            gameTitle = game.title;
            break;
          }
        }
        _navItems.add(ComboNavItem(
          title: gameTitle,
          type: 'game',
          index: gameId,
          gameId: gameId,
        ));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.comboData.title),
        backgroundColor: widget.comboData.color,
        foregroundColor: Colors.white,
      ),
      body: Row(
        children: [
          // 左侧导航列表
          if (_navItems.length > 1) Container(
            width: 200,
            color: Colors.grey[100],
            child: ListView.builder(
              itemCount: _navItems.length,
              itemBuilder: (context, index) {
                ComboNavItem item = _navItems[index];
                bool isSelected = (_selectedIndex == index);
                bool isEnabled = _isItemEnabled(index);
                bool isCompleted = item.completed;

                IconData? icon;

                switch (item.type) {
                  case 'component':
                    icon = Icons.play_arrow;
                    break;
                  case 'scale':
                    icon = Icons.assignment;
                    break;
                  case 'game':
                    icon = Icons.games;
                    break;
                }

                return GestureDetector(
                  onTap: isEnabled ? () {
                    setState(() {
                      updateSelectedIndex(index);
                    });
                  } : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? widget.comboData.color.withOpacity(0.1) : Colors.transparent,
                      border: Border(
                        left: BorderSide(
                          color: isSelected ? widget.comboData.color : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        // 完成标记
                        if (isCompleted)
                          const Icon(
                            Icons.check_circle,
                            size: 16,
                            color: Colors.green,
                          )
                        else
                          const SizedBox(width: 16),
                        const SizedBox(width: 4),
                        Icon(
                          icon,
                          size: 18,
                          color: isEnabled
                              ? (isSelected ? widget.comboData.color : Colors.grey[600])
                              : Colors.grey[400],
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isEnabled
                                  ? (isSelected ? widget.comboData.color : Colors.grey[800])
                                  : Colors.grey[400],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // 右侧内容区域
          Expanded(
            child: Container(
              color: Colors.white,
              child: _navItems.isNotEmpty
                  ? Column(
                children: [
                  Expanded(
                    child: _buildContent(_navItems[_selectedIndex]),
                  ),
                  // 已完成状态指示器
                  // Container(
                  //   padding: const EdgeInsets.all(16),
                  //   decoration: BoxDecoration(
                  //     border: Border(top: BorderSide(color: Colors.grey[200]!)),
                  //   ),
                  //   child: Row(
                  //     mainAxisAlignment: MainAxisAlignment.end,
                  //     children: [
                  //       Container(
                  //         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  //         decoration: BoxDecoration(
                  //           color: _navItems[_selectedIndex].completed ? Colors.green : Colors.grey[200],
                  //           borderRadius: BorderRadius.circular(20),
                  //         ),
                  //         child: Text(
                  //           _navItems[_selectedIndex].completed ? '已完成' : '进行中',
                  //           style: TextStyle(
                  //             color: _navItems[_selectedIndex].completed ? Colors.white : Colors.grey[600],
                  //             fontSize: 14,
                  //           ),
                  //         ),
                  //       ),
                  //     ],
                  //   ),
                  // ),
                ],
              )
                  : Center(
                child: Text(
                  '请在综合测评管理中选择量表或游戏',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(ComboNavItem item) {
    switch (item.type) {
      case 'component':
      // 显示组件内容
        return _buildComponentContent(item.index);
      case 'scale':
      // 显示量表内容
        String scaleName = widget.comboData.selectedScales[item.index];
        return _buildScaleContent(scaleName);
      case 'game':
      // 显示游戏内容
        return _buildGameContent(item.gameId!);
      default:
        return Container();
    }
  }

  Widget _buildComponentContent(int id) {
    switch (id) {
      case 0:
        return LeadOff(
          onSuccess: _markCurrentItemCompleted,
        );
      case 1:
        return RestingCollection(
          path: '',
          onCollectOver: _markCurrentItemCompleted,
        );
      default:
        return const Center(
          child: Text('页面开发中'),
        );
    }
  }

  Widget _buildScaleContent(String scaleName) {
    // 打印量表参数
    print('========== 量表选择参数 ==========');
    print('原始量表名称: "$scaleName"');

    // 简化量表名称（去除括号内的内容和单独的括号）
    String simplifiedName = scaleName.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');

    print('简化后量表名称: "$simplifiedName"');
    print('==================================');

    // 根据量表名称返回对应的量表页面，传入isInComboMode参数和onCompleted回调
    switch (simplifiedName) {
      case 'PHQ-9':
        return PHQ9AssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'GAD-7':
        return GAD7AssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'MMSE':
        return MMSEAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'MoCA':
        return MoCAAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'M-CHAT':
        return MChatAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'AQ10':
      case 'AQ10 孤独症谱系评估':
      case 'AQ10 孤独症谱系评估(简版)':
        return AQ10AssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'AQ50':
        return AQ50AssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'AD8':
        return AD8AssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'HAMD':
        return HAMDAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'HAMA':
        return HAMAAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'PANAS':
        return PANASAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'S-AI':
        return SAIAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'QIDS':
      case 'QIDS-SR16':
        return QIDSAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'DARS':
        return DARSAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case 'BIS':
      case 'BIS/BAS':
        return BisBasAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      default:
        return Center(
          child: Text('量表页面开发中: $simplifiedName'),
        );
    }
  }

  Widget _buildGameContent(int gameId) {
    // 打印游戏参数
    print('========== 游戏选择参数 ==========');
    print('游戏ID: $gameId');
    print('==================================');

    // 根据游戏ID返回对应的游戏页面
    Widget gamePage = widget.params.isNotEmpty ? _getGamePageWithParams(gameId) : _getGamePage(gameId);

    return gamePage;
  }

  Widget _getGamePage(int gameId) {
    switch (gameId) {
      // case 0:
      // // 颜色密码 - 返回任务说明页面（使用修改后的默认参数）
      //   return StroopInstructionPage(
      //     timeDifficultyLevel: 3, // 对应 1500ms
      //     colorCount: 4,          // 4种颜色
      //     conflictRate: 0.5,      // 50% 字色不一致概率
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //   );
      // case 1:
      // // 闪电定位器 - 返回任务说明页面
      //   return DotProbeInstructionPage(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     config: DotProbeGameConfig(
      //       maxDurationSeconds: 300,
      //       maxTrials: 20,
      //       adaptiveEnabled: false,
      //       startParams: DotProbeDifficultyParams(level: 1, stimDuration: 500, probeOpacity: 1.0, isDiscrimination: false, responseWindow: 2000,),
      //     ),
      //   );
      // case 2:
      // // 记忆寻宝图 - 返回任务说明页面
      //   return CardInstructionPage(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     params: const {},
      //   );
      // case 3:
      // // 幸运挑战 - 返回任务说明页面
      //   return InstructionPage(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     config: IgtGameConfig(
      //       maxDuration: 300,
      //       maxTrials: 20,
      //       isAdaptive: false,
      //       startPenaltyClarity: 2.0,
      //       startLevelDisplay: 3,
      //     ),
      //   );
      // case 4:
      // // 信号守卫 - 返回任务说明页面
      //   return GonogoTutorialView(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //   );
      // case 5:
      // // 时空回响 - 返回任务说明页面
      //   return TutorialView(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     maxDuration: 300,
      //     maxTrials: 20,
      //     isAdaptive: false,
      //     startParams: NBackParams(nValue: 1, interStimulusIntervalMs: 1500, type: StimulusType.positions),
      //   );
      // case 6:
      // // 数字字母迷宫 - 返回任务说明页面
      //   TMTGameConfig config = TMTGameConfig(
      //     maxDurationSeconds: 120,
      //     maxTrials: 20,
      //     adaptiveEnabled: true,
      //     startLevel: 1,
      //   );
      //
      //   return TMTInstructionPage(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     config: config,
      //   );
      // case 7:
      // // 情绪识别 - 返回任务说明页面
      //   return FertInstructionPage(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     config: AppConfig(),
      //   );
      // case 8:
      // // 秘密规则 - 返回任务说明页面
      //   return WelcomeScreen(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     onStart: () {},
      //   );
      // case 9:
      // // 拾光拼图 - 返回任务说明页面
      //   return const PuzzleGamePage();
      // case 10:
      // // 打地鼠 - 返回任务说明页面
      //   return const MoleConfigPage();
      default:
        return Center(
          child: Text(
            '游戏任务说明页面开发中...',
            style: TextStyle(color: Colors.grey[600]),
          ),
        );
    }
  }

  Widget _getGamePageWithParams(int gameId) {
    Map<String, dynamic> parameter = widget.params;
    switch (gameId) {
      // case 0:
      // // 颜色密码 - 返回任务说明页面
      //   return StroopInstructionPage(
      //     timeDifficultyLevel: parameter["startLevel"] as int? ?? 1,
      //     colorCount: parameter["colorCount"] as int? ?? 2,
      //     conflictRate: parameter["conflictRate"] as double? ?? 0.25,
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //   );
      // case 1:
      // // 闪电定位器 - 返回任务说明页面
      //   DotProbeDifficultyParams params = DotProbeDifficultyParams(
      //     level: parameter['selectedLevel'] as int? ?? 3,
      //     stimDuration: parameter['stimDuration'] as int? ?? 500,
      //     responseWindow: parameter['responseWindow'] as int? ?? 1500,
      //     probeOpacity: (parameter['opacityVal'] as num?)?.toDouble() ?? 0.6,
      //     isDiscrimination: parameter['isDiscrTask'] as bool? ?? false,
      //   );
      //
      //   DotProbeGameConfig config = DotProbeGameConfig(
      //     maxDurationSeconds: (parameter['maxDuration'] as num?)?.toInt() ?? 300,
      //     maxTrials: (parameter['maxTrials'] as num?)?.toInt() ?? 40,
      //     adaptiveEnabled: parameter['adaptiveEnabled'] as bool? ?? true,
      //     startParams: params,
      //   );
      //
      //   return DotProbeInstructionPage(
      //     config: config,
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //   );
      // case 2:
      // // 记忆寻宝图 - 返回任务说明页面
      //   return CardInstructionPage(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     params: parameter,
      //   );
      // case 3:
      // // 幸运挑战 - 返回任务说明页面
      // // 处理预设索引：-1 表示自定义
      //   int? savedIdx = parameter['selectedPresetIndex'] as int?;
      //   int? _selectedPresetIndex = (savedIdx == -1) ? null : (savedIdx ?? 2);
      //
      //   double _customClarity = (parameter['customClarity'] as num?)?.toDouble() ?? 2.0;
      //
      //   final List<DifficultyPreset> kPresets = [
      //     const DifficultyPreset(1, "Level 1: 入门 (黑白分明)", 4.0), // 坏牌惩罚极大，容易识别
      //     const DifficultyPreset(2, "Level 2: 简单 (明显陷阱)", 3.0),
      //     const DifficultyPreset(3, "Level 3: 普通 (标准IGT)", 2.0),
      //     const DifficultyPreset(4, "Level 4: 困难 (模糊边界)", 1.5),
      //     const DifficultyPreset(5, "Level 5: 专家 (极难分辨)", 1.1), // 坏牌只比好牌稍微差一点点
      //   ];
      //
      //   // 如果有预设索引，按预设覆盖自定义值
      //   if (_selectedPresetIndex != null &&
      //       _selectedPresetIndex >= 0 &&
      //       _selectedPresetIndex < kPresets.length) {
      //     _customClarity = kPresets[_selectedPresetIndex].penaltyClarity;
      //   }
      //
      //   final config = IgtGameConfig(
      //     maxDuration: 0, // 取消时间限制
      //     maxTrials: 100, // 固定100题
      //     isAdaptive: parameter['useAdaptive'] as bool? ?? true,
      //     startPenaltyClarity: _customClarity,
      //     startLevelDisplay: _selectedPresetIndex != null ? kPresets[_selectedPresetIndex].level : -1,
      //   );
      //   return InstructionPage(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     config: config,
      //   );
      // case 4:
      // // 信号守卫 - 返回任务说明页面
      //   return GonogoTutorialView(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //   );
      // case 5:
      // // 时空回响 - 返回任务说明页面
      //   NBackParams startParams;
      //   StimulusType type = StimulusType.values[parameter['stimulusTypeIdx'] as int? ?? 0];
      //   startParams = NBackParams(
      //     nValue: ((parameter['customNValue'] as num?)?.toDouble() ?? 1.0).toInt(),
      //     interStimulusIntervalMs: ((parameter['customISI'] as num?)?.toDouble() ?? 2000.0).toInt(),
      //     type: type,
      //   );
      //   return TutorialView(
      //       isInComboMode: true,
      //       onCompleted: _markCurrentItemCompleted,
      //       maxDuration: (parameter['maxDuration'] as num?)?.toInt() ?? 120,
      //       maxTrials: (parameter['maxTrials'] as num?)?.toInt() ?? 40,
      //       isAdaptive: parameter['isAdaptive'] as bool? ?? true,
      //       startParams: startParams);
      // case 6:
      // // 数字字母迷宫 - 返回任务说明页面
      //   TMTGameConfig config = TMTGameConfig(
      //     maxDurationSeconds: (parameter['maxDuration'] as num?)?.toInt() ?? 120,
      //     maxTrials: (parameter['maxTrials'] as num?)?.toInt() ?? 20,
      //     adaptiveEnabled: parameter['adaptiveEnabled'] as bool? ?? true,
      //     startLevel: parameter['selectedLevel'] as int? ?? 1,
      //   );
      //
      //   return TMTInstructionPage(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     config: config,
      //   );
      // case 7:
      // // 情绪识别 - 返回任务说明页面
      //   final AppConfig config = AppConfig();
      //   config.maxDuration = parameter['maxDuration'] as int? ?? 120;
      //   config.maxTrials = parameter['maxTrials'] as int? ?? 20;
      //   config.isAdaptive = parameter['isAdaptive'] as bool? ?? true;
      //   config.startLevel = parameter['startLevel'] as int? ?? 3;
      //   config.difficultyFactor = (parameter['difficultyFactor'] as num?)?.toDouble() ?? 0.5;
      //   bool _usePresetLevel = parameter['usePresetLevel'] as bool? ?? true;
      //
      //   if (_usePresetLevel) {
      //     config.difficultyFactor = (config.startLevel - 1) / 4.0;
      //   }
      //
      //   return FertInstructionPage(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     config: config,
      //   );
      // case 8:
      // // 秘密规则 - 返回任务说明页面
      //   return WCSTMainController(
      //     isInComboMode: true,
      //     onCompleted: _markCurrentItemCompleted,
      //     fromSetting: false,
      //   );
      // case 9:
      // // 拾光拼图 - 返回任务说明页面
      //   return const PuzzleGamePage();
      // case 10:
      // // 打地鼠 - 返回任务说明页面
      //   return const MoleConfigPage();
      default:
        return Center(
          child: Text(
            '游戏任务说明页面开发中...',
            style: TextStyle(color: Colors.grey[600]),
          ),
        );
    }
  }
}
