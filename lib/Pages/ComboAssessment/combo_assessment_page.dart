import 'package:cognitive_psychological_assessment_system/States/global_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../../Enums/Game/game.dart';
import '../../Enums/Scale/scale.dart';
import '../../Model/combo_config_model.dart';
import '../../States/combo_assessment_manager.dart';
import '../../Utils/game_utils.dart';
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
import '../cgt_game.dart';
import '../cgt_task_config.dart';
import '../dotprobe_game.dart';
import '../dotprobe_task_config.dart';
import '../eeg_baseline_game.dart';
import '../gonogo_game.dart';
import '../gonogo_task_config.dart';
import '../mot_game.dart';
import '../mot_task_config.dart';
import '../nback_game.dart';
import '../nback_task_config.dart';
import '../personal_eeg_calib_game.dart';
import '../igt_game.dart';
import '../igt_task_config.dart';
import '../pal_game.dart';
import '../pal_task_config.dart';
import '../rt_game.dart';
import '../rt_task_config.dart';
import '../rvp_game.dart';
import '../rvp_task_config.dart';
import '../stroop_game.dart';
import '../stroop_task_config.dart';
import '../swm_game.dart';
import '../swm_task_config.dart';
import '../wcst_game.dart';
import '../wcst_task_config.dart';
import '../../Common/ComboConfigManager/combo_config_manager.dart';
import '../../Common/Utils/sixth_hospital_teaching_videos.dart';
import '../../Common/Utils/research_combo_protocols.dart';
import '../../Common/Utils/video_record_prefs.dart';
import '../../Widget/lead_off_checkpoint_card.dart';
import 'Components/resting_collection.dart';
import 'combo_assessment_complete_page.dart';
import 'combo_report_page.dart';

// ==========================================
// 导航项数据模型（放在类外部作为顶层类）
// ==========================================
class ComboNavItem {
  final String title; // 显示标题
  final String type; // 'scale' 或 'game'
  final int index; // 在各自列表中的索引
  bool completed; // 标记是否已完成
  dynamic value;

  ComboNavItem({
    required this.title,
    required this.type,
    required this.index,
    this.completed = false,
    this.value,
  });
}

// ==========================================
// 组合评估页面
// ==========================================
class ComboAssessmentPage extends StatefulWidget {
  final ComboSetupData comboData;

  const ComboAssessmentPage({
    super.key,
    required this.comboData,
  });

  @override
  State<ComboAssessmentPage> createState() => _ComboAssessmentPageState();
}

class _ComboAssessmentPageState extends State<ComboAssessmentPage> {
  static const _preLeadOffComponent = 0;
  static const _restingCollectionComponent = 1;
  static const _personalCalibComponent = 2;
  static const _postLeadOffComponent = 3;

  List<ComboNavItem> _navItems = [];
  int _selectedIndex = 0;
  final ComboAssessmentManager _comboManager = ComboAssessmentManager();

  bool _comboReady = false;
  bool _completionPageShown = false;
  final Set<int> _completionClaims = <int>{};

  bool get _isSixthHospitalProtocol =>
      widget.comboData.id == 'combo_sixth_hospital_battery' ||
      widget.comboData.id == kSixthHospitalSpeedTestComboId;

  bool get _isHighAltitudeProtocol =>
      widget.comboData.id == kHighAltitudeAssessmentComboId;

  bool get _isMemoryDecisionProtocol =>
      widget.comboData.id == kMemoryDecisionAssessmentComboId;

  bool get _isRxwkProtocol => widget.comboData.id == kRxwkBreastStudyComboId;

  bool get _usesResearchTeachingFlow =>
      _isSixthHospitalProtocol ||
      _isHighAltitudeProtocol ||
      _isMemoryDecisionProtocol ||
      _isRxwkProtocol;

  @override
  void initState() {
    super.initState();
    // 组合运行设置优先于系统总开关；关闭时可确保医院场景绝不误录。
    VideoRecordPrefs.instance.beginSessionOverride(
      widget.comboData.id,
      enabled: widget.comboData.enableVideoRecording,
    );
    _buildNavItems();
    _initComboAssessment();
    // 默认选中第一项
    if (_navItems.isNotEmpty) {
      updateSelectedIndex(0);
    }
  }

  @override
  void dispose() {
    VideoRecordPrefs.instance.endSessionOverride();
    // 退出时停止录制并重置状态
    _comboManager.endComboAssessment();
    _comboManager.reset();
    super.dispose();
  }

  void updateSelectedIndex(int index) {
    setState(() {
      _selectedIndex = index;
    });
    if (index >= 0 && index < _navItems.length) {
      final item = _navItems[index];
      _comboManager.setCurrentItemContext(
        position: index,
        title: item.title,
        code: _itemCode(item),
      );
    }
  }

  // 初始化组合评估
  Future<void> _initComboAssessment() async {
    if (_comboReady || _comboManager.totalItems > 0) return;
    await _comboManager.startComboAssessment(
      protocolId: widget.comboData.id,
      protocolName: widget.comboData.title,
      totalItems: _navItems.length,
      // LeadOff 会临时停采；含首次检测的组合不能在它之前开启连续记录。
      startRecord: !widget.comboData.skipParameterConfig &&
          !widget.comboData.enableLeadOff,
      enableInterleavedLeadOff: widget.comboData.enableInterleavedLeadOff,
      previewOnly: widget.comboData.isSpeedTest,
      plannedItems: _navItems
          .asMap()
          .entries
          .map((entry) => {
                'itemIndex': entry.key,
                'type': entry.value.type,
                'title': entry.value.title,
                'code': _itemCode(entry.value),
              })
          .toList(),
    );
    if (mounted) setState(() => _comboReady = true);
  }

  String? _itemCode(ComboNavItem item) {
    if (item.type == 'game') return (item.value as Game).code;
    if (item.type == 'scale') return (item.value as Scale).code;
    if (item.index == _personalCalibComponent) return 'EEG_PERSONAL_CALIB';
    if (item.index == _preLeadOffComponent) return 'LEADOFF_PRE';
    if (item.index == _postLeadOffComponent) return 'LEADOFF_POST';
    if (item.index == _restingCollectionComponent) return 'RESTING';
    return null;
  }

  // 检查某个索引是否可点击（解锁状态）
  bool _isItemEnabled(int index) {
    return _comboManager.isItemAccessible(index);
  }

  VoidCallback _voidCompletionFor(int itemIndex) =>
      () => _markItemCompleted(itemIndex);

  void Function(Map<String, dynamic> data) _dataCompletionFor(int itemIndex) =>
      (data) => _markItemCompleted(itemIndex, data);

  // 按回调创建时绑定的项目索引完成任务；拒绝重复、过期和越级回调。
  void _markItemCompleted(
    int expectedIndex, [
    Map<String, dynamic>? detailedData,
  ]) async {
    print('=== _markCurrentItemCompleted ===');
    print('detailedData: $detailedData');
    print('expectedIndex: $expectedIndex');
    print('_selectedIndex: $_selectedIndex');
    print('_navItems.length: ${_navItems.length}');
    print('_comboManager.totalItems: ${_comboManager.totalItems}');
    print('_comboManager.currentIndex: ${_comboManager.currentIndex}');

    if (!_completionClaims.add(expectedIndex)) {
      debugPrint('忽略正在处理的重复完成回调: itemIndex=$expectedIndex');
      return;
    }

    try {
      if (!_comboReady) await _initComboAssessment();
      if (!mounted || expectedIndex < 0 || expectedIndex >= _navItems.length) {
        return;
      }
      if (_completionPageShown ||
          _comboManager.isItemCompleted(expectedIndex) ||
          _navItems[expectedIndex].completed ||
          _comboManager.currentIndex != expectedIndex) {
        debugPrint(
          '忽略过期/重复完成回调: expected=$expectedIndex, '
          'current=${_comboManager.currentIndex}, '
          'completed=${_comboManager.completedIndices}',
        );
        return;
      }

      // 创建结果对象
      ComboNavItem currentItem = _navItems[expectedIndex];
      // 合并基础数据和详细数据
      Map<String, dynamic> resultData = {
        'completedAt': DateTime.now().toIso8601String(),
        'itemIndex': expectedIndex,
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
        scaleId: currentItem.type == 'scale'
            ? (currentItem.value as Scale).code
            : null,
        gameId: currentItem.type == 'game'
            ? (currentItem.value as Game).code
            : null,
        data: resultData,
      );

      // 使用管理器完成当前项
      final accepted = _comboManager.completeCurrentItem(
        result,
        expectedIndex: expectedIndex,
      );
      if (!accepted) return;

      if (mounted) {
        setState(() {
          _navItems[expectedIndex].completed = true;
          _selectedIndex = _comboManager.currentIndex;
        });
        final nextItem = _navItems[_selectedIndex];
        _comboManager.setCurrentItemContext(
          position: _selectedIndex,
          title: nextItem.title,
          code: _itemCode(nextItem),
        );
      }

      // 检查是否所有项都已完成（不在 setState 中执行导航）
      print('=== 完成检查 ===');
      print(
          'completedIndices.length: ${_comboManager.completedIndices.length}');
      print('_navItems.length: ${_navItems.length}');
      print('completedIndices: ${_comboManager.completedIndices}');
      print('_navItems: ${_navItems.map((e) => e.title).toList()}');
      if (_comboManager.completedIndices.length == _navItems.length) {
        // 所有项完成，显示综合报告
        // print('所有项已完成，跳转到综合报告');
        // _showComboReport();
        print('所有项已完成，退出综合评估');
        await _showCompleteDialog();
      }
    } finally {
      _completionClaims.remove(expectedIndex);
    }
  }

  // 显示完成页
  Future<void> _showCompleteDialog() async {
    if (_completionPageShown) return;
    _completionPageShown = true;
    // 在显示报告之前停止录制
    await _comboManager.endComboAssessment();
    if (!mounted) return;

    // 确保 EasyLoading 弹窗已经关闭（可能因为路由切换导致之前的 dismiss 失效）
    if (EasyLoading.isShow) {
      EasyLoading.dismiss(animation: false);
    }

    // 添加一个短暂的延迟确保弹窗完全关闭
    await Future.delayed(const Duration(milliseconds: 100));
    if (!mounted) return;
    // 跳转到完成页面
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ComboAssessmentCompletePage(
          title: widget.comboData.title,
          onConfirm: () {
            Navigator.of(context).popUntil((route) => route.isFirst);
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
        builder: (context) =>
            ComboReportPage(report: _comboManager.generateReport()),
      ),
    );
  }

  void _buildNavItems() {
    _navItems = [];

    // 有180秒校准时，首次 LeadOff 嵌入校准说明页后台执行，不单独占导航时间。
    if (widget.comboData.enableLeadOff &&
        !widget.comboData.enablePersonalEegCalibration) {
      String name = '阻抗检测';
      // 简化量表名称（去除括号内的内容和单独的括号）
      String displayName = name.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');
      _navItems.add(ComboNavItem(
        title: displayName,
        type: 'component',
        index: _preLeadOffComponent,
      ));
    }

    if (widget.comboData.enablePersonalEegCalibration) {
      _navItems.add(ComboNavItem(
        title: '180秒脑电校准',
        type: 'component',
        index: _personalCalibComponent,
      ));
    }

    if (widget.comboData.enableRestingCollection) {
      String name = '静息测评';
      // 简化量表名称（去除括号内的内容和单独的括号）
      String displayName = name.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');
      _navItems.add(ComboNavItem(
        title: displayName,
        type: 'component',
        index: _restingCollectionComponent,
      ));
    }

    // 添加量表和游戏
    for (int i = 0; i < widget.comboData.items.length; i++) {
      var item = widget.comboData.items[i];

      if (item is Scale) {
        // 简化量表名称（去除括号内的内容和单独的括号）
        String displayName =
            item.title.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');
        _navItems.add(ComboNavItem(
          title: displayName,
          type: 'scale',
          index: i,
          value: item,
        ));
      } else if (item is Game) {
        // 简化量表名称（去除括号内的内容和单独的括号）
        String displayName =
            item.title.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');
        if (item == Game.eegEyesClosed && _usesResearchTeachingFlow) {
          int occurrence = 0;
          for (var j = 0; j <= i; j++) {
            if (widget.comboData.items[j] == Game.eegEyesClosed) occurrence++;
          }
          if (widget.comboData.isSpeedTest) {
            displayName = '闭眼静息（约8秒）';
          } else if (_isHighAltitudeProtocol) {
            displayName = '闭眼静息（1分钟）';
          } else if (_isMemoryDecisionProtocol) {
            displayName = '闭眼静息（5分钟）';
          } else if (_isRxwkProtocol) {
            displayName = '闭眼静息（10秒）';
          } else {
            displayName = switch (occurrence) {
              1 => '闭眼静息（2分30秒）',
              2 => '闭眼静息（1分钟）',
              3 => '闭眼静息（2分30秒）',
              _ => displayName,
            };
          }
        }
        if (item == Game.eegEyesOpen && _isMemoryDecisionProtocol) {
          displayName = '睁眼静息（5分钟）';
        }
        _navItems.add(ComboNavItem(
          title: displayName,
          type: 'game',
          index: i,
          value: item,
        ));
      }
    }

    if (widget.comboData.enablePostLeadOff) {
      _navItems.add(ComboNavItem(
        title: '结束后阻抗复测',
        type: 'component',
        index: _postLeadOffComponent,
      ));
    }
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
          if (_navItems.length > 1)
            Container(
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
                    onTap: isEnabled ? () => updateSelectedIndex(index) : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? widget.comboData.color.withOpacity(0.1)
                            : Colors.transparent,
                        border: Border(
                          left: BorderSide(
                            color: isSelected
                                ? widget.comboData.color
                                : Colors.transparent,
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
                                ? (isSelected
                                    ? widget.comboData.color
                                    : Colors.grey[600])
                                : Colors.grey[400],
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.title,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isEnabled
                                    ? (isSelected
                                        ? widget.comboData.color
                                        : Colors.grey[800])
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
                          child: _buildContent(
                              globalState, _navItems[_selectedIndex]),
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

  Widget _buildContent(GlobalState globalState, ComboNavItem item) {
    if (!_comboReady) {
      return const Center(child: CircularProgressIndicator());
    }
    switch (item.type) {
      case 'component':
        // 显示组件内容
        return _buildComponentContent(item.index);
      case 'scale':
        // 显示量表内容
        return _buildScaleContent(item.value as Scale);
      case 'game':
        // 显示游戏内容
        return _buildGameContent(globalState, item.value as Game);
      default:
        return Container();
    }
  }

  Widget _buildComponentContent(int id) {
    final expectedIndex = _selectedIndex;
    final completeWithoutData = _voidCompletionFor(expectedIndex);
    final completeWithData = _dataCompletionFor(expectedIndex);
    switch (id) {
      case _preLeadOffComponent:
        return LeadOffCheckpointGate(
          checkpointId: 'pre_battery',
          checkpointLabel: '正式任务开始前阻抗检测',
          beforeItemIndex: _selectedIndex + 1,
          beforeParadigmCode: _selectedIndex + 1 < _navItems.length
              ? _itemCode(_navItems[_selectedIndex + 1])
              : null,
          onContinue: completeWithoutData,
        );
      case _restingCollectionComponent:
        return RestingCollection(
          path: '',
          onCollectOver: completeWithoutData,
        );
      case _personalCalibComponent:
        return PersonalEegCalibTutorialView(
          isInComboMode: true,
          enableInitialLeadOff: widget.comboData.enableLeadOff,
          onCompleted: completeWithData,
        );
      case _postLeadOffComponent:
        return LeadOffCheckpointGate(
          checkpointId: 'post_battery',
          checkpointLabel: '全部任务结束后阻抗复测',
          beforeItemIndex: null,
          beforeParadigmCode: null,
          onContinue: completeWithoutData,
        );
      default:
        return const Center(
          child: Text('页面开发中'),
        );
    }
  }

  Widget _buildScaleContent(Scale scale) {
    final completeWithData = _dataCompletionFor(_selectedIndex);
    // 打印量表参数
    print('========== 量表选择参数 ==========');
    print('原始量表名称: "${scale.title}"');

    // 简化量表名称（去除括号内的内容和单独的括号）
    String simplifiedName =
        scale.title.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');

    print('简化后量表名称: "$simplifiedName"');
    print('==================================');

    // 返回对应的量表页面
    switch (scale) {
      case Scale.phq9:
        return PHQ9AssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.gad7:
        return GAD7AssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.mmse:
        return MMSEAssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.moca:
        return MoCAAssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.mchat:
        return MChatAssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.aq10:
        return AQ10AssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.aq50:
        return AQ50AssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.ad8:
        return AD8AssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.hamd:
        return HAMDAssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.hama:
        return HAMAAssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.panas:
        return PANASAssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.sai:
        return SAIAssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.qidsSr16:
        return QIDSAssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.dars:
        return DARSAssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      case Scale.bisBas:
        return BisBasAssessmentPage(
            isInComboMode: true, canBack: false, onCompleted: completeWithData);
      // case Scale.mauq:
      //   return MAUQAssessmentPage(isInComboMode: true, onCompleted: _markCurrentItemCompleted);
      default:
        return Center(
          child: Text('量表页面开发中: $simplifiedName'),
        );
    }
  }

  Widget _buildGameContent(GlobalState globalState, Game game) {
    // 打印游戏参数
    print('========== 游戏选择参数 ==========');
    print('游戏ID: ${game.code}');
    print('==================================');

    // 返回对应的游戏页面
    Widget gamePage = _getGamePage(globalState, game);

    return gamePage;
  }

  Widget _getGamePage(GlobalState globalState, Game game) {
    if (widget.comboData.skipParameterConfig) {
      return _buildComboTutorialGame(game);
    }
    return FutureBuilder(
      future: GameUtils().renderGameParams(globalState, game.title),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return GameUtils()
              .renderGameItemContent(game.route, extra: snapshot.data);
        }
        // 加载中状态
        return const Center(child: CircularProgressIndicator());
      },
    );
  }

  /// 研究组合闭眼静息时长：六院 2分30秒/1分钟/2分30秒；高原固定1分钟。
  int _researchEyesClosedDurationMs(int comboItemIndex) {
    if (_isHighAltitudeProtocol) return 60000;
    if (_isMemoryDecisionProtocol) return 300000;
    if (_isRxwkProtocol) return 10000;
    var occurrence = 0;
    for (var i = 0; i <= comboItemIndex; i++) {
      if (widget.comboData.items[i] == Game.eegEyesClosed) occurrence++;
    }
    return switch (occurrence) {
      1 => 150000,
      2 => 60000,
      3 => 150000,
      _ => 45000,
    };
  }

  /// 组合内固定预设：说明 →（可选教学视频）→ 作答 → 存数据。
  /// 六院正式版使用固定研究预设；`isSpeedTest` 为零采集流程预览，
  /// 只显示同一说明和教学视频，不进入游戏。
  Widget _buildComboTutorialGame(Game game) {
    final usesResearchFlow = _usesResearchTeachingFlow;
    final isPreview = widget.comboData.isSpeedTest;
    final completeWithData = _dataCompletionFor(_selectedIndex);
    final video = usesResearchFlow
        ? (ResearchTeachingVideos.assetFor(widget.comboData.id, game) ??
            SixthHospitalTeachingVideos.assetFor(game))
        : null;
    final button = isPreview
        ? (video == null ? '完成说明预览，进入下一项' : '进入教学视频（不开始范式）')
        : usesResearchFlow
            ? (game == Game.eegEyesClosed
                ? '开始闭眼静息'
                : SixthHospitalTeachingVideos.startButtonLabelFor(game))
            : '进入范式练习和范式';

    switch (game) {
      case Game.goNoGo:
        final c = GonogoPresets.sixthHospitalBasic();
        return GonogoTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      case Game.stroop:
        final c = StroopPresets.basicBattery();
        return StroopTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      case Game.rvp:
        final c = RvpPresets.sixthHospitalBasic();
        return RvpTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      case Game.eegEyesClosed:
        final comboItemIdx = _navItems[_selectedIndex].index;
        final eyesMs = usesResearchFlow && !isPreview
            ? _researchEyesClosedDurationMs(comboItemIdx)
            : (isPreview ? 8000 : 45000);
        return EegBaselineTutorialView(
          kind: EegBaselineKind.eyesClosed,
          durationMs: eyesMs,
          openEyeCueProtocol: usesResearchFlow,
          compactOpenEyeCue: isPreview,
          spokenCueProtocol: _isRxwkProtocol,
          isInComboMode: true,
          startButtonLabel: button,
          onCompleted: completeWithData,
        );
      case Game.eegEyesOpen:
        final eyesMs = _isMemoryDecisionProtocol ? 300000 : 10000;
        return EegBaselineTutorialView(
          kind: EegBaselineKind.eyesOpen,
          durationMs: eyesMs,
          isInComboMode: true,
          startButtonLabel: '开始睁眼静息',
          onCompleted: completeWithData,
        );
      case Game.cgt:
        final c = CgtPresets.sixthHospitalBasic();
        return CgtTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      case Game.wcst:
        final c = WcstPresets.basicBattery();
        return WcstTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      case Game.nback:
        final c = _isRxwkProtocol
            ? NbackPresets.rxwkBreastStudy()
            : NbackPresets.basicBattery();
        return NbackTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      case Game.pal:
        final c = PalPresets.behavioralStandard();
        return PalTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      case Game.igt:
        final c = IgtPresets.classicResearch();
        return IgtTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      case Game.rt:
        final c = RtPresets.basicBattery();
        return RtTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      case Game.dotProbe:
        final c = DotProbePresets.breastCancerStudy();
        return DotProbeTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      case Game.swm:
        final c = SwmPresets.sixthHospitalBasic();
        return SwmTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      case Game.mot:
        final c = MOTPresets.basicBattery();
        return MOTTutorialView(
          config: c,
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          previewOnly: isPreview,
          onCompleted: completeWithData,
        );
      default:
        return Center(
          child: Text('该范式暂不支持组合直跑: ${game.title}'),
        );
    }
  }
}
