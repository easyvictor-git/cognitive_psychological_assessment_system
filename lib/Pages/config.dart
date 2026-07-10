import 'dart:convert';

import 'package:cognitive_psychological_assessment_system/Enums/Scale/scale.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 导入各个游戏页面组件
import '../Enums/Game/game.dart';
import '../main.dart';
import 'dotprobe_game.dart';
import 'stroop_game.dart';
import 'pal_game.dart';
import 'igt_game.dart';
import 'gonogo_game.dart';
import 'nback_game.dart';
import 'fert.dart';
import 'tmt_game.dart';
import 'wcst_game.dart';import 'puzzle.dart';
import 'match.dart';
import 'mole_config.dart';

// 导入状态管理
import '../States/global_state.dart';

// 初始化全局状态
final GlobalState globalState = GlobalState.getInstance();

void main() {
  runApp(const AdminDashboardApp());
}

// ==========================================
// 1. 数据模型
// ==========================================

// Global Settings
class GlobalSettingsData {
  int maxGameTimeSec;
  int maxGameTrials;
  int baseGameTrials;
  bool enableAutoProgression;
  bool showInstructions;
  bool showReport;

  GlobalSettingsData({
    this.maxGameTimeSec = 60,
    this.maxGameTrials = 20,
    this.baseGameTrials = 10,
    this.enableAutoProgression = true,
    this.showInstructions = true,
    this.showReport = true,
  });
}

// [新增] 组合测试配置模型
class ComboSetupData {
  final String id;
  String title;
  String subtitle;
  final IconData icon;
  final Color color;

  // 测评项目 - 混合存储 Scale 和 Game 枚举
  List<dynamic> items;

  bool enableLeadOff;
  bool enableRestingCollection;
  bool autoGenerateReport;

  ComboSetupData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.items,
    this.enableLeadOff = false,
    this.enableRestingCollection = false,
    this.autoGenerateReport = true,
  });

  // ========== JSON 序列化（只存枚举名） ==========

  /// 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'iconCode': icon.codePoint,
      'color': color.value,
      // 只存枚举名
      'items': items.map((item) {
        if (item is Scale) {
          return 'Scale.${item.code}';
        } else if (item is Game) {
          return 'Game.${item.code}';
        }
        return null;
      }).where((e) => e != null).toList(),
      'enableLeadOff': enableLeadOff,
      'enableRestingCollection': enableRestingCollection,
      'autoGenerateReport': autoGenerateReport,
    };
  }

  /// 从 JSON 创建
  factory ComboSetupData.fromJson(Map<String, dynamic> json) {
    final itemsList = <dynamic>[];
    final itemsData = json['items'] as List<dynamic>? ?? [];

    for (var itemStr in itemsData) {
      final str = itemStr as String;
      if (str.startsWith('Scale.')) {
        final code = str.substring(6);
        final scale = Scale.values.firstWhere(
              (s) => s.code == code,
          orElse: () => throw ArgumentError('未找到量表: $code'),
        );
        itemsList.add(scale);
      } else if (str.startsWith('Game.')) {
        final code = str.substring(5);
        final game = Game.values.firstWhere(
              (g) => g.code == code,
          orElse: () => throw ArgumentError('未找到游戏: $code'),
        );
        itemsList.add(game);
      }
    }

    return ComboSetupData(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String? ?? '',
      icon: IconData(
        json['iconCode'] as int,
        fontFamily: 'MaterialIcons',
      ),
      color: Color(json['color'] as int),
      items: itemsList,
      enableLeadOff: json['enableLeadOff'] as bool? ?? false,
      enableRestingCollection: json['enableRestingCollection'] as bool? ?? false,
      autoGenerateReport: json['autoGenerateReport'] as bool? ?? true,
    );
  }

  /// 转换为 JSON 字符串
  String toJsonString() {
    return jsonEncode(toJson());
  }

  /// 从 JSON 字符串创建
  factory ComboSetupData.fromJsonString(String jsonString) {
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    return ComboSetupData.fromJson(json);
  }

  // ========== 保存和加载 ==========

  /// 保存配置到本地存储
  Future<void> saveConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('combo_${id}_config', toJsonString());
      debugPrint('保存评估方案配置成功: $id');
    } catch (e) {
      debugPrint('保存评估方案配置失败: $e');
    }
  }

  /// 从本地存储加载配置
  Future<void> loadConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('combo_${id}_config');
      if (jsonString != null && jsonString.isNotEmpty) {
        final json = jsonDecode(jsonString) as Map<String, dynamic>;

        // 加载 items（只恢复枚举名）
        items.clear();
        final itemsData = json['items'] as List<dynamic>? ?? [];
        for (var itemStr in itemsData) {
          final str = itemStr as String;
          if (str.startsWith('Scale.')) {
            final code = str.substring(6);
            final scale = Scale.values.firstWhere(
                  (s) => s.code == code,
              orElse: () => throw ArgumentError('未找到量表: $code'),
            );
            items.add(scale);
          } else if (str.startsWith('Game.')) {
            final code = str.substring(5);
            final game = Game.values.firstWhere(
                  (g) => g.code == code,
              orElse: () => throw ArgumentError('未找到游戏: $code'),
            );
            items.add(game);
          }
        }

        enableLeadOff = json['enableLeadOff'] as bool? ?? false;
        enableRestingCollection = json['enableRestingCollection'] as bool? ?? false;
        autoGenerateReport = json['autoGenerateReport'] as bool? ?? true;

        debugPrint('加载评估方案配置成功: $id, 项目数: ${items.length}');
      }
    } catch (e) {
      debugPrint('加载评估方案配置失败: $e');
    }
  }

  // ========== 工具方法 ==========

  /// 获取所有 Scale 类型的项目
  List<Scale> get scales => items.whereType<Scale>().toList();

  /// 获取所有 Game 类型的项目
  List<Game> get games => items.whereType<Game>().toList();

  /// 复制当前配置
  ComboSetupData copyWith({
    String? title,
    String? subtitle,
    List<dynamic>? items,
    bool? enableLeadOff,
    bool? enableRestingCollection,
    bool? autoGenerateReport,
  }) {
    return ComboSetupData(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      icon: icon,
      color: color,
      items: items ?? List.from(this.items),
      enableLeadOff: enableLeadOff ?? this.enableLeadOff,
      enableRestingCollection: enableRestingCollection ?? this.enableRestingCollection,
      autoGenerateReport: autoGenerateReport ?? this.autoGenerateReport,
    );
  }
}

// [新增] 生成3个组合测试预设（使用所有临床量表）
List<ComboSetupData> generateComboTests() {
  // 获取所有临床量表作为可选量表
  final allScales = getAllScaleLabels();
  debugPrint('=== 所有可用的量表 ===');
  for (var scale in allScales) {
    debugPrint('  - $scale');
  }
  return [
    ComboSetupData(
      id: "combo_dep",
      title: "抑郁情绪综合评估",
      subtitle: "Depression Assessment",
      icon: CupertinoIcons.heart_circle_fill,
      color: const Color(0xFF5E5CE6), // Indigo
      enableLeadOff: true,              // 默认开启阻抗检测
      enableRestingCollection: true,    // 默认开启静息采集
      items: [Scale.phq9, Scale.gad7, Scale.aq10, Scale.hamd, Scale.hama, Scale.panas, Scale.qidsSr16, Scale.sai, Scale.bisBas]
    ),

    ComboSetupData(
      id: "combo_asd",
      title: "ASD 孤独症评估",
      subtitle: "Autism Spectrum Disorder",
      icon: CupertinoIcons.person_2_square_stack_fill,
      color: const Color(0xFF30B0C7), // Teal
      items: [Scale.mchat],
    ),

    ComboSetupData(
      id: "combo_ad",
      title: "AD 认知障碍评估",
      subtitle: "Alzheimer's Disease",
      icon: CupertinoIcons.person_solid,
      color: const Color(0xFFFF9F0A), // Orange
      items: [Scale.mmse, Scale.moca],
    ),
  ];
}


// ==========================================
// 2. 核心算法 (保持不变)
// ==========================================
class DifficultyParams {
  final int d1, d2, d3, d4; final double weightedScore; final int levelIndex;
  DifficultyParams(this.d1, this.d2, this.d3, this.d4, this.weightedScore, this.levelIndex);
}
class SawtoothAlgorithm {
  static List<DifficultyParams> findCoarseLevels() {
    return List.generate(5, (i) => DifficultyParams(i+1, 1, 2, 2, i * 0.2, i)); // 简化Mock
  }
}

// ==========================================
// 3. UI 样式
// ==========================================
class AppStyle {
  static const Color background = Color(0xFFF2F2F7);
  static const Color cardColor = Colors.white;
  static const Color textPrimary = Colors.black;
  static const Color textSecondary = Color(0xFF8E8E93);
  static const Color globalColor = Color(0xFF2C2C2E);
  static const Color primaryBlue = Color(0xFF0066CC);
  static const Color textSub = Color(0xFF718096);
  static const Color bg = Color(0xFFF2F4F7);

  static BoxDecoration cardDecoration = BoxDecoration(
    color: cardColor,
    borderRadius: BorderRadius.circular(12),
    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2))],
  );
}

// ==========================================
// 4. 主控页面
// ==========================================
class AdminDashboardApp extends StatefulWidget {
  const AdminDashboardApp({super.key});
  @override
  State<AdminDashboardApp> createState() => _AdminDashboardAppState();
}

class _AdminDashboardAppState extends State<AdminDashboardApp> {
  late GlobalSettingsData _globalSettings;
  late List<ComboSetupData> _comboTests;

  // 路由控制：使用 String ID 来管理选中的项目
  // "global" -> 全局
  // "combo_0", "combo_1"... -> 组合
  // "game_0", "game_1"... -> 游戏
  String _selectedId = "global";

  @override
  initState() {
    super.initState();

    _comboTests = generateComboTests();
    _globalSettings = GlobalSettingsData();
    initCommonParams();
  }

  initCommonParams() async {
    final globalDefaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 20,
      'baseGameTrials': 10,
      'enableAutoProgression': true,
      'showInstructions': true,
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);

    setState(() {
      _globalSettings = GlobalSettingsData(
          maxGameTimeSec: globalParams["maxGameTimeSec"] ?? 100,
          maxGameTrials: globalParams["maxGameTrials"] ?? 20,
          baseGameTrials: globalParams["baseGameTrials"] ?? 10,
          showReport : globalParams["exportReport"] ?? true,
          enableAutoProgression: globalParams["enableAutoProgression"] ?? true,
          showInstructions: globalParams["showInstructions"] ?? true
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF5F5FA),
        fontFamily: '.SF Pro Text', useMaterial3: true,
      ),
      home: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 1,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () {
              // 返回上一页
              Navigator.of(context).pop();
            },
          ),
          title: const Text(
            "测评总控台",
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        body: SafeArea(
          child: Row(
            children: [
              // --- 左侧导航 ---
              Container(
                width: 260,
                color: Colors.white,
                child: Column(
                  children: [
                    _buildLogoArea(),
                    const Divider(height: 1, color: Color(0xFFE5E5EA)),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          _buildNavItem(id: "global", icon: CupertinoIcons.settings_solid, title: "全局通用配置", color: AppStyle.globalColor),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1, color: Color(0xFFE0E0E0)),

              // --- 右侧主区域 ---
              Expanded(
                child: Container(
                  color: AppStyle.background,
                  child: _buildRightPanel(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRightPanel() {
    if (_selectedId == "global") {
      return GlobalConfigPanel(settings: _globalSettings);
    }
    return const SizedBox();
  }

  Widget _buildLogoArea() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.grid_view_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          const Text("测评总控台", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 8),
      child: Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppStyle.textSecondary)),
    );
  }

  Widget _buildNavItem({required String id, required IconData icon, required String title, required Color color}) {
    final bool isSelected = _selectedId == id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: isSelected ? color.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() => _selectedId = id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 20, color: isSelected ? color : Colors.grey),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                        color: isSelected ? color : const Color(0xFF333333),
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        fontSize: 13.5
                    ),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 6. 其他面板 (全局配置/游戏配置) - 简化引用以保持代码完整性
// ==========================================

// ... (GlobalConfigPanel 和 GameConfigPanel 保持之前的代码逻辑不变，
// ... 为了节省篇幅，这里假设直接复用之前生成的代码块，
// ... 或者你需要我再次完整贴出 `GlobalConfigPanel` 和 `GameConfigPanel` 类吗？
// ... 如果直接编译出错，请把上一次对话中的这两个类复制粘贴到下方)

class GlobalConfigPanel extends StatefulWidget {
  final GlobalSettingsData settings;
  const GlobalConfigPanel({super.key, required this.settings});
  @override
  State<GlobalConfigPanel> createState() => _GlobalConfigPanelState();
}

class _GlobalConfigPanelState extends State<GlobalConfigPanel> {
  // 复用上个回答中带颜色的UI代码
  final Color colorTime = const Color(0xFF007AFF);
  final Color colorDiff = const Color(0xFFFF9500);
  final Color colorHelp = const Color(0xFF5856D6);
  final Color colorDoc  = const Color(0xFF34C759);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Container(
      constraints: const BoxConstraints(maxWidth: 800),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("全局通用配置", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Container(
              decoration: AppStyle.cardDecoration,
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                _buildTimeSetting(colorTime),
                const SizedBox(height: 24),
                _buildTrialsSetting(colorTime),
                if (widget.settings.enableAutoProgression) ...[
                  const SizedBox(height: 24),
                  _buildBaseTrialsSetting(colorTime),
                ],
                const SizedBox(height: 24), const Divider(height: 1), const SizedBox(height: 24),
                _buildSwitchRow("难度进阶", "自动调整", CupertinoIcons.waveform_path_ecg, colorDiff, widget.settings.enableAutoProgression, (v) {
                  setState(()=>widget.settings.enableAutoProgression=v);
                  final commonParams = {
                    'exportReport': widget.settings.showReport,
                    'maxGameTimeSec': widget.settings.maxGameTimeSec,
                    'maxGameTrials': widget.settings.maxGameTrials,
                    'baseGameTrials': widget.settings.baseGameTrials,
                    'enableAutoProgression': widget.settings.enableAutoProgression,
                    'showInstructions': widget.settings.showInstructions,
                  };
                  globalState.saveGameParams('common_params', commonParams);

                }),
                const SizedBox(height: 24),
                _buildSwitchRow("游戏引导", "显示规则", CupertinoIcons.info_circle_fill, colorHelp, widget.settings.showInstructions, (v)=>setState(()=>widget.settings.showInstructions=v)),
                const SizedBox(height: 24),
                _buildSwitchRow("智能报告", "AI分析", CupertinoIcons.doc_text_viewfinder, colorDoc, widget.settings.showReport, (v) {
                  setState(()=>widget.settings.showReport = v);
                  final commonParams = {
                    'exportReport': widget.settings.showReport,
                    'maxGameTimeSec': widget.settings.maxGameTimeSec,
                    'maxGameTrials': widget.settings.maxGameTrials,
                    'baseGameTrials': widget.settings.baseGameTrials,
                    'enableAutoProgression': widget.settings.enableAutoProgression,
                    'showInstructions': widget.settings.showInstructions,
                  };
                  globalState.saveGameParams('common_params', commonParams);
                })
              ]),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppStyle.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                onPressed: () {
                  final commonParams = {
                    'exportReport': widget.settings.showReport,
                    'maxGameTimeSec': widget.settings.maxGameTimeSec,
                    'maxGameTrials': widget.settings.maxGameTrials,
                    'baseGameTrials': widget.settings.baseGameTrials,
                    'enableAutoProgression': widget.settings.enableAutoProgression,
                    'showInstructions': widget.settings.showInstructions,
                  };
                  globalState.saveGameParams('common_params', commonParams);
                },
                child: const Text('保存全局设置', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ]
      ),
      ),
    );
  }
  Widget _buildTimeSetting(Color c) {
    return Row(children: [Icon(CupertinoIcons.time, color: c), const SizedBox(width:12), Text("总时间", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)), Expanded(child: Slider(value: widget.settings.maxGameTimeSec.toDouble(), min:30, max:300, onChanged:(v){
      setState(()=>widget.settings.maxGameTimeSec=v.toInt());
      final commonParams = {
        'exportReport': widget.settings.showReport,
        'maxGameTimeSec': widget.settings.maxGameTimeSec,
        'maxGameTrials': widget.settings.maxGameTrials,
        'baseGameTrials': widget.settings.baseGameTrials,
        'enableAutoProgression': widget.settings.enableAutoProgression,
        'showInstructions': widget.settings.showInstructions,
      };
      globalState.saveGameParams('common_params', commonParams);

    })), const SizedBox(width:8), Text("${widget.settings.maxGameTimeSec}s", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: c))]);
  }

  Widget _buildTrialsSetting(Color c) {
    return Row(children: [Icon(CupertinoIcons.number, color: c), const SizedBox(width:12), Text("总题目", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)), Expanded(child: Slider(value: widget.settings.maxGameTrials.toDouble(), min:1, max:200, onChanged:(v){
      setState((){
        widget.settings.maxGameTrials=v.toInt();
        if(widget.settings.baseGameTrials > widget.settings.maxGameTrials) {
          widget.settings.baseGameTrials = widget.settings.maxGameTrials;
        }
      });
      final commonParams = {
        'exportReport': widget.settings.showReport,
        'maxGameTimeSec': widget.settings.maxGameTimeSec,
        'maxGameTrials': widget.settings.maxGameTrials,
        'baseGameTrials': widget.settings.baseGameTrials,
        'enableAutoProgression': widget.settings.enableAutoProgression,
        'showInstructions': widget.settings.showInstructions,
      };
      globalState.saveGameParams('common_params', commonParams);

    })), const SizedBox(width:8), Text("${widget.settings.maxGameTrials}题", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: c))]);
  }

  Widget _buildBaseTrialsSetting(Color c) {
    return Row(children: [Icon(CupertinoIcons.number, color: c), const SizedBox(width:12), Text("基础题目", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)), Expanded(child: Slider(value: widget.settings.baseGameTrials.toDouble(), min:1, max:widget.settings.maxGameTrials.toDouble(), onChanged:(v){
      setState(()=>widget.settings.baseGameTrials=v.toInt());
      final commonParams = {
        'exportReport': widget.settings.showReport,
        'maxGameTimeSec': widget.settings.maxGameTimeSec,
        'maxGameTrials': widget.settings.maxGameTrials,
        'baseGameTrials': widget.settings.baseGameTrials,
        'enableAutoProgression': widget.settings.enableAutoProgression,
        'showInstructions': widget.settings.showInstructions,
      };
      globalState.saveGameParams('common_params', commonParams);

    })), const SizedBox(width:8), Text("${widget.settings.baseGameTrials}题", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: c))]);
  }

  // // 更新Stroop游戏的总题目数
  // Future<void> _updateStroopTotalTrials(int totalTrials) async {
  //   // 加载当前Stroop游戏参数
  //   final defaultParams = {
  //     'totalTrials': totalTrials,
  //     'startLevel': 1,
  //     'colorCount': 2,
  //     'conflictRate': 0.25,
  //   };
  //   final gameParams = await globalState.loadGameParams('stroop', defaultParams);
  //
  //   // 只更新总题目数，保持其他参数不变
  //   final updatedParams = {
  //     'totalTrials': totalTrials,
  //     'startLevel': gameParams['startLevel'] ?? 1,
  //     'colorCount': gameParams['colorCount'] ?? 2,
  //     'conflictRate': gameParams['conflictRate'] ?? 0.25,
  //   };
  //
  //   // 保存更新后的参数
  //   await globalState.saveGameParams('stroop', updatedParams);
  // }

  Widget _buildSwitchRow(String t, String s, IconData i, Color c, bool v, Function(bool) fn) {
    return Row(children: [Icon(i, color: c), const SizedBox(width:12), Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t),Text(s,style:const TextStyle(fontSize:10))]), const Spacer(), CupertinoSwitch(value:v, activeColor:c, onChanged:fn)]);
  }
}

// Stroop 配置包装器
// class _StroopConfigWrapper extends StatelessWidget {
//   const _StroopConfigWrapper();
//
//   @override
//   Widget build(BuildContext context) {
//     return const StroopPage();
//   }
// }

class StroopConfigWrapper extends StatefulWidget {
  const StroopConfigWrapper({super.key});

  @override
  State<StroopConfigWrapper> createState() => _StroopConfigWrapperState();
}

class _StroopConfigWrapperState extends State<StroopConfigWrapper> {
  @override
  Widget build(BuildContext context) {
    return const StroopPage();
  }
}

// Dot-Probe 配置包装器
class _DotProbeConfigWrapper extends StatelessWidget {
  const _DotProbeConfigWrapper();

  @override
  Widget build(BuildContext context) {
    return const DotProbePage();
  }
}

// 记忆翻牌 配置包装器
class _CardConfigWrapper extends StatelessWidget {
  const _CardConfigWrapper();

  @override
  Widget build(BuildContext context) {
    return const PalPage();
  }
}

// IGT 决策 配置包装器
class _IgtConfigWrapper extends StatelessWidget {
  const _IgtConfigWrapper();

  @override
  Widget build(BuildContext context) {
    return const IgtPage();
  }
}

// Go/No-Go 配置包装器
class _GonogoConfigWrapper extends StatelessWidget {
  const _GonogoConfigWrapper();

  @override
  Widget build(BuildContext context) {
    return const GonogoPage();
  }
}

// N-Back 配置包装器
class _NbackConfigWrapper extends StatelessWidget {
  const _NbackConfigWrapper();

  @override
  Widget build(BuildContext context) {
    return const NbackPage();
  }
}

// 情绪识别 配置包装器
class _FertConfigWrapper extends StatelessWidget {
  const _FertConfigWrapper();

  @override
  Widget build(BuildContext context) {
    return const FertPage();
  }
}

// 连线测试 配置包装器
class _TmtConfigWrapper extends StatelessWidget {
  const _TmtConfigWrapper();

  @override
  Widget build(BuildContext context) {
    return const TmtPage();
  }
}

// 秘密规则 配置包装器
class WcstConfigWrapper extends StatelessWidget {
  const WcstConfigWrapper();

  @override
  Widget build(BuildContext context) {
    return const WcstPage();
  }
}

// 拾光拼图 配置包装器
class _PuzzleConfigWrapper extends StatefulWidget {
  const _PuzzleConfigWrapper();

  @override
  State<_PuzzleConfigWrapper> createState() => _PuzzleConfigWrapperState();
}

class _PuzzleConfigWrapperState extends State<_PuzzleConfigWrapper> {
  int selectedPairs = 6; // 初始化为默认值，避免未初始化错误
  final List<int> pairsOptions = [2, 3, 6, 8, 10, 15];
  final List<String> difficultyLevels = ['简单', '初级', '中级', '高级', '专家', '大师'];

  @override
  void initState() {
    super.initState();
    _loadSelectedPairs();
  }

  void _loadSelectedPairs() async {
    final defaultParams = {'pairs': 6};
    final params = await globalState.loadGameParams('puzzle', defaultParams);
    setState(() {
      selectedPairs = params['pairs'] ?? 6;
    });
  }

  void _saveSelectedPairs(int pairs) async {
    await globalState.saveGameParams('puzzle', {'pairs': pairs});
    setState(() {
      selectedPairs = pairs;
    });
  }

  String _getGridSize(int pairs) {
    switch (pairs) {
      case 2:
        return '2×2';
      case 3:
        return '2×3';
      case 6:
        return '3×4';
      case 8:
        return '4×4';
      case 10:
        return '4×5';
      case 15:
        return '5×6';
      default:
        return '3×4';
    }
  }

  int _getDifficultyIndex(int pairs) {
    switch (pairs) {
      case 2:
        return 0;
      case 3:
        return 1;
      case 6:
        return 2;
      case 8:
        return 3;
      case 10:
        return 4;
      case 15:
        return 5;
      default:
        return 2;
    }
  }

  int _getPairsFromIndex(int index) {
    return pairsOptions[index];
  }

  @override
  Widget build(BuildContext context) {
    int currentIndex = _getDifficultyIndex(selectedPairs);

    return Scaffold(
      backgroundColor: AppStyle.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 第一部分：游戏的图标介绍和规则说明
            Container(
              padding: const EdgeInsets.all(24),
              decoration: AppStyle.cardDecoration,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.panorama, color: Colors.blue, size: 32),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('拾光拼图游戏', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text('考察视觉空间记忆与认知能力。\n请记住卡片的位置，然后在规定时间内找出配对的卡片。\n支持自定义难度级别，可根据需要调整卡片数量和网格大小。',
                            style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 第二部分：参数的设置，滑块即可
            Container(
              padding: const EdgeInsets.all(24),
              decoration: AppStyle.cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('游戏难度设置', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // 名称和难度描述
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('卡片对数', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            Text('最简单：2对/间隔：3对/最难：15对', style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                          ],
                        ),
                      ),
                      // 滑块
                      Expanded(
                        flex: 3,
                        child: Slider(
                          value: currentIndex.toDouble(),
                          min: 0,
                          max: 5,
                          divisions: 5,
                          activeColor: AppStyle.primaryBlue,
                          inactiveColor: Colors.grey[300],
                          onChanged: (value) {
                            int index = value.toInt();
                            int pairs = _getPairsFromIndex(index);
                            _saveSelectedPairs(pairs);
                          },
                        ),
                      ),
                      // 当前选中
                      Expanded(
                        flex: 1,
                        child: Text('${selectedPairs}对', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // 当前设置信息，不放在框框里
                  Text(
                    '当前设置：${selectedPairs} 对卡片 (${_getGridSize(selectedPairs)})',
                    style: TextStyle(fontSize: 14, color: AppStyle.textSub),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 第三部分：保存参数
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 180,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  onPressed: () {
                    globalState.saveGameParams('puzzle', {'pairs': selectedPairs});
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('参数保存成功')),
                    );
                  },
                  child: const Text('保存', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

