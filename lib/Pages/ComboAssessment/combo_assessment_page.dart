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
import '../ClinicalScale/scale_mauq.dart';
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
import '../eeg_baseline_game.dart';
import '../gonogo_game.dart';
import '../gonogo_task_config.dart';
import '../mot_game.dart';
import '../mot_task_config.dart';
import '../nback_game.dart';
import '../nback_task_config.dart';
import '../rvp_game.dart';
import '../rvp_task_config.dart';
import '../stroop_game.dart';
import '../stroop_task_config.dart';
import '../swm_game.dart';
import '../swm_task_config.dart';
import '../../Common/Utils/sixth_hospital_teaching_videos.dart';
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
  bool completed;           // 标记是否已完成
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
      startRecord: !widget.comboData.skipParameterConfig,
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
        scaleId: currentItem.type == 'scale' ? (currentItem.value as Scale).code : null,
        gameId: currentItem.type == 'game' ? (currentItem.value as Game).code : null,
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

    // 添加量表和游戏
    for (int i = 0; i < widget.comboData.items.length; i++) {
      var item = widget.comboData.items[i];

      if (item is Scale) {
        // 简化量表名称（去除括号内的内容和单独的括号）
        String displayName = item.title.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');
        _navItems.add(ComboNavItem(
          title: displayName,
          type: 'scale',
          index: i,
          value: item,
        ));
      } else if (item is Game) {
        // 简化量表名称（去除括号内的内容和单独的括号）
        String displayName = item.title.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');
        _navItems.add(ComboNavItem(
          title: displayName,
          type: 'game',
          index: i,
          value: item,
        ));
      }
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
                    child: _buildContent(globalState, _navItems[_selectedIndex]),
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

  Widget _buildScaleContent(Scale scale) {
    // 打印量表参数
    print('========== 量表选择参数 ==========');
    print('原始量表名称: "${scale.title}"');

    // 简化量表名称（去除括号内的内容和单独的括号）
    String simplifiedName = scale.title.replaceAll(RegExp(r'\s*\([^)]*\)|\s*\)'), '');

    print('简化后量表名称: "$simplifiedName"');
    print('==================================');

    // 返回对应的量表页面
    switch (scale) {
      case Scale.phq9:
        return PHQ9AssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.gad7:
        return GAD7AssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.mmse:
        return MMSEAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.moca:
        return MoCAAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.mchat:
        return MChatAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.aq10:
        return AQ10AssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.aq50:
        return AQ50AssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.ad8:
        return AD8AssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.hamd:
        return HAMDAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.hama:
        return HAMAAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.panas:
        return PANASAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.sai:
        return SAIAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.qidsSr16:
        return QIDSAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.dars:
        return DARSAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
      case Scale.bisBas:
        return BisBasAssessmentPage(isInComboMode: true, canBack: false, onCompleted: _markCurrentItemCompleted);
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
          return GameUtils().renderGameItemContent(
              game.route,
              extra: snapshot.data
          );
        }
        // 加载中状态
        return const Center(child: CircularProgressIndicator());
      },
    );
  }

  /// 组合内固定预设：说明 →（可选教学视频）→ 作答 → 存数据。
  /// 六院四项用六院基础版；Stroop/N-back/MOT 用基础版；闭眼静息 45s（提示音睁眼）。
  Widget _buildComboTutorialGame(Game game) {
    final isSixth = widget.comboData.id == 'combo_sixth_hospital_battery';
    final video = isSixth ? SixthHospitalTeachingVideos.assetFor(game) : null;
    final button = isSixth
        ? SixthHospitalTeachingVideos.startButtonLabelFor(game)
        : '进入范式练习和范式';

    switch (game) {
      case Game.goNoGo:
        return GonogoTutorialView(
          config: GonogoPresets.sixthHospitalBasic(),
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          onCompleted: _markCurrentItemCompleted,
        );
      case Game.stroop:
        return StroopTutorialView(
          config: StroopPresets.basicBattery(),
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          onCompleted: _markCurrentItemCompleted,
        );
      case Game.rvp:
        return RvpTutorialView(
          config: RvpPresets.sixthHospitalBasic(),
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          onCompleted: _markCurrentItemCompleted,
        );
      case Game.eegEyesClosed:
        return EegBaselineTutorialView(
          kind: EegBaselineKind.eyesClosed,
          durationMs: 45000,
          openEyeCueProtocol: isSixth,
          isInComboMode: true,
          startButtonLabel: button,
          onCompleted: _markCurrentItemCompleted,
        );
      case Game.cgt:
        return CgtTutorialView(
          config: CgtPresets.sixthHospitalBasic(),
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          onCompleted: _markCurrentItemCompleted,
        );
      case Game.nback:
        return NbackTutorialView(
          config: NbackPresets.basicBattery(),
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          onCompleted: _markCurrentItemCompleted,
        );
      case Game.swm:
        return SwmTutorialView(
          config: SwmPresets.sixthHospitalBasic(),
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          onCompleted: _markCurrentItemCompleted,
        );
      case Game.mot:
        return MOTTutorialView(
          config: MOTPresets.basicBattery(),
          isInComboMode: true,
          teachingVideoAsset: video,
          startButtonLabel: button,
          onCompleted: _markCurrentItemCompleted,
        );
      default:
        return Center(
          child: Text('该范式暂不支持组合直跑: ${game.title}'),
        );
    }
  }
}
