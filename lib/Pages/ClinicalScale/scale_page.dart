// ==========================================
// 量表整合页面
// ==========================================
import 'dart:convert';

import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_ad8.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_aq10.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_aq50.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_bis.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_dars.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_gad7.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_hama.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_hamd.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_mchatr.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_mmse.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_moca.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_panas.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_phq9.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_qids.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/scale_sai.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../States/scale_assessment_manager.dart';
import '../scale_report_page.dart';


// [新增] 组合测试配置模型
class ComboSetupData {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  // 配置项
  List<String> availableScales; // 可选量表库
  List<String> selectedScales;  // 已选量表

  // 游戏配置：Key是游戏ID
  Map<int, bool> selectedGameIds;      // 是否选中该游戏
  Map<int, int> gameDurations;         // 该游戏在这个组合里的时长
  Map<int, bool> gameShowInstructions; // 该游戏在这个组合里是否显示说明

  bool enableLeadOff;
  bool enableRestingCollection;
  bool autoGenerateReport; // 是否出报告

  ComboSetupData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.availableScales,
    this.enableLeadOff = false,
    this.enableRestingCollection = false,
    this.autoGenerateReport = true,
  }) : selectedScales = [],
        selectedGameIds = {},
        gameDurations = {},
        gameShowInstructions = {};

  // 保存配置到本地存储
  Future<void> saveConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // 将整数键转换为字符串键以便 JSON 序列化
      final config = {
        'selectedScales': selectedScales,
        'selectedGameIds': selectedGameIds.map((k, v) => MapEntry(k.toString(), v)),
        'gameDurations': gameDurations.map((k, v) => MapEntry(k.toString(), v)),
        'gameShowInstructions': gameShowInstructions.map((k, v) => MapEntry(k.toString(), v)),
        'enableLeadOff': enableLeadOff,
        'enableRestingCollection': enableRestingCollection,
        'autoGenerateReport': autoGenerateReport,
      };
      await prefs.setString('combo_${id}_config', jsonEncode(config));
      debugPrint('保存评估方案配置成功: $id');
    } catch (e) {
      debugPrint('保存评估方案配置失败: $e');
    }
  }

  // 从本地存储加载配置
  Future<void> loadConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('combo_${id}_config');
      if (jsonString != null && jsonString.isNotEmpty) {
        final config = jsonDecode(jsonString) as Map<String, dynamic>;
        selectedScales = (config['selectedScales'] as List?)?.cast<String>() ?? [];

        // 将字符串键转换回整数键
        final selectedGameIdsMap = config['selectedGameIds'] as Map<String, dynamic>? ?? {};
        selectedGameIds = {
          for (var entry in selectedGameIdsMap.entries)
            int.parse(entry.key): entry.value as bool
        };

        final gameDurationsMap = config['gameDurations'] as Map<String, dynamic>? ?? {};
        gameDurations = {
          for (var entry in gameDurationsMap.entries)
            int.parse(entry.key): entry.value as int
        };

        final gameShowInstructionsMap = config['gameShowInstructions'] as Map<String, dynamic>? ?? {};
        gameShowInstructions = {
          for (var entry in gameShowInstructionsMap.entries)
            int.parse(entry.key): entry.value as bool
        };

        enableLeadOff = config['enableLeadOff'] as bool? ?? false;
        enableRestingCollection = config['enableRestingCollection'] as bool? ?? false;
        autoGenerateReport = config['autoGenerateReport'] as bool? ?? true;
        debugPrint('加载评估方案配置成功: $id');
      }
    } catch (e) {
      debugPrint('加载评估方案配置失败: $e');
    }
  }
}

// ==========================================
// 导航项数据模型（放在类外部作为顶层类）
// ==========================================
class ComboNavItem {
  final String title;       // 显示标题
  final int index;          // 在各自列表中的索引
  bool completed;           // 标记是否已完成

  ComboNavItem({
    required this.title,
    required this.index,
    this.completed = false,
  });
}

class ScalePage extends StatefulWidget {
  final ComboSetupData comboData;
  // 单个范式模式下接收参数
  final Map<String, dynamic> params;

  const ScalePage({
    super.key,
    required this.comboData,
    this.params = const {},
  });

  @override
  State<ScalePage> createState() => _ScalePageState();
}

class _ScalePageState extends State<ScalePage> {
  List<ComboNavItem> _navItems = [];
  int _selectedIndex = 0;
  final ScaleAssessmentManager _comboManager = ScaleAssessmentManager();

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
        _inited = true;
        _initComboAssessment();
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
        name: currentItem.title,
        scaleId: currentItem.index.toString(),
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
        print('所有项已完成，跳转到综合报告');
        _showComboReport();
      }
    }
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
        builder: (context) => ScaleReportPage(report: _comboManager.generateReport()),
      ),
    );
  }

  void _buildNavItems() {
    _navItems = [];

    // 添加量表
    for (int i = 0; i < widget.comboData.selectedScales.length; i++) {
      String scaleName = widget.comboData.selectedScales[i];
      // 简化量表名称（去除括号内的内容和单独的括号）
      String displayName = scaleName.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');
      _navItems.add(ComboNavItem(
        title: displayName,
        index: i,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(
      //   title: Text(widget.comboData.title),
      //   backgroundColor: widget.comboData.color,
      //   foregroundColor: Colors.white,
      // ),
      body: Row(
        children: [
          // 左侧导航列表
          // if (_navItems.length > 1) Container(
          //   width: 200,
          //   color: Colors.grey[100],
          //   child: ListView.builder(
          //     itemCount: _navItems.length,
          //     itemBuilder: (context, index) {
          //       ComboNavItem item = _navItems[index];
          //       bool isSelected = (_selectedIndex == index);
          //       bool isEnabled = _isItemEnabled(index);
          //       bool isCompleted = item.completed;
          //
          //       IconData? icon;
          //
          //       icon = Icons.assignment;
          //
          //       return GestureDetector(
          //         onTap: isEnabled ? () {
          //           setState(() {
          //             updateSelectedIndex(index);
          //           });
          //         } : null,
          //         child: Container(
          //           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          //           decoration: BoxDecoration(
          //             color: isSelected ? widget.comboData.color.withOpacity(0.1) : Colors.transparent,
          //             border: Border(
          //               left: BorderSide(
          //                 color: isSelected ? widget.comboData.color : Colors.transparent,
          //                 width: 3,
          //               ),
          //             ),
          //           ),
          //           child: Row(
          //             children: [
          //               // 完成标记
          //               if (isCompleted)
          //                 const Icon(
          //                   Icons.check_circle,
          //                   size: 16,
          //                   color: Colors.green,
          //                 )
          //               else
          //                 const SizedBox(width: 16),
          //               const SizedBox(width: 4),
          //               Icon(
          //                 icon,
          //                 size: 18,
          //                 color: isEnabled
          //                     ? (isSelected ? widget.comboData.color : Colors.grey[600])
          //                     : Colors.grey[400],
          //               ),
          //               const SizedBox(width: 8),
          //               Expanded(
          //                 child: Text(
          //                   item.title,
          //                   style: TextStyle(
          //                     fontSize: 14,
          //                     fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          //                     color: isEnabled
          //                         ? (isSelected ? widget.comboData.color : Colors.grey[800])
          //                         : Colors.grey[400],
          //                   ),
          //                 ),
          //               ),
          //             ],
          //           ),
          //         ),
          //       );
          //     },
          //   ),
          // ),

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
                  '请在测评总控台中选择量表或游戏',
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
    // 显示量表内容
    String scaleName = widget.comboData.selectedScales[item.index];
    return _buildScaleContent(scaleName);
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
        return PHQ9AssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'GAD-7':
        return GAD7AssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'MMSE':
        return MMSEAssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'MoCA':
        return MoCAAssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'M-CHAT':
        return MChatAssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'AQ10':
        return AQ10AssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'AQ50':
        return AQ50AssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'AD8':
        return AD8AssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'HAMD':
        return HAMDAssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'HAMA':
        return HAMAAssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'PANAS':
        return PANASAssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'S-AI':
        return SAIAssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'QIDS':
      case 'QIDS-SR16':
        return QIDSAssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'DARS':
        return DARSAssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      case 'BIS':
      case 'BIS/BAS':
        return BisBasAssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      default:
        return Center(
          child: Text('量表页面开发中: $simplifiedName'),
        );
    }
  }
}
