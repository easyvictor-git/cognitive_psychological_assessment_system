import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 导入各个游戏页面组件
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

// Game Data
class GameData {
  final int id;
  final String title;
  final String subtitle;
  final String description;
  final String ruleText;
  final IconData icon;
  final Color themeColor;
  int d1, d2, d3, d4;

  GameData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.ruleText,
    required this.icon,
    required this.themeColor,
    this.d1 = 3, this.d2 = 2, this.d3 = 3, this.d4 = 2,
  });
}

// 模拟数据生成
List<GameData> generateMockGames() {
  return [
    GameData(
      id: 0,
      title: '颜色密码',
      subtitle: '色词干扰',
      description: '主要测试用户的反应速度和逻辑判断能力。',
      ruleText: '请在规定时间内尽可能多地完成目标。',
      icon: Icons.palette,
      themeColor: Colors.red[400] ?? Colors.red,
    ),
    GameData(
      id: 1,
      title: '闪电定位器',
      subtitle: '注意偏向',
      description: '主要测试用户的反应速度和逻辑判断能力。',
      ruleText: '请在规定时间内尽可能多地完成目标。',
      icon: Icons.center_focus_strong,
      themeColor: Colors.blue[600] ?? Colors.blue,
    ),
    GameData(
      id: 2,
      title: '记忆寻宝图',
      subtitle: '视觉显像',
      description: '主要测试用户的反应速度和逻辑判断能力。',
      ruleText: '请在规定时间内尽可能多地完成目标。',
      icon: Icons.grid_view,
      themeColor: Colors.green[600] ?? Colors.green,
    ),
    GameData(
      id: 3,
      title: '幸运挑战',
      subtitle: '风险博弈',
      description: '主要测试用户的反应速度和逻辑判断能力。',
      ruleText: '请在规定时间内尽可能多地完成目标。',
      icon: Icons.casino,
      themeColor: Colors.amber[700] ?? Colors.amber,
    ),
    GameData(
      id: 4,
      title: '信号守卫',
      subtitle: '抑制控制',
      description: '主要测试用户的反应速度和逻辑判断能力。',
      ruleText: '请在规定时间内尽可能多地完成目标。',
      icon: Icons.traffic,
      themeColor: Colors.deepOrange,
    ),
    GameData(
      id: 5,
      title: '时空回响',
      subtitle: '工作记忆',
      description: '主要测试用户的反应速度和逻辑判断能力。',
      ruleText: '请在规定时间内尽可能多地完成目标。',
      icon: Icons.layers,
      themeColor: Colors.indigo,
    ),
    GameData(
      id: 6,
      title: '数字字母迷宫',
      subtitle: 'TMT执行功能',
      description: '主要测试用户的反应速度和逻辑判断能力。',
      ruleText: '请在规定时间内尽可能多地完成目标。',
      icon: Icons.gesture,
      themeColor: Colors.blueGrey,
    ),
    GameData(
      id: 7,
      title: '情绪识别',
      subtitle: 'Ekman脸谱',
      description: '主要测试用户的反应速度和逻辑判断能力。',
      ruleText: '请在规定时间内尽可能多地完成目标。',
      icon: Icons.face,
      themeColor: Colors.purple[300] ?? Colors.purple,
    ),
    GameData(
      id: 8,
      title: '秘密规则',
      subtitle: 'WCST卡片分类',
      description: '主要测试用户的认知灵活性和执行功能。',
      ruleText: '请在规定时间内尽可能多地完成目标。',
      icon: Icons.category,
      themeColor: Colors.teal,
    ),
    GameData(
      id: 9,
      title: '拾光拼图',
      subtitle: '空间认知',
      description: '主要测试用户的空间认知和记忆能力。',
      ruleText: '请在规定时间内尽可能多地完成目标。',
      icon: Icons.image,
      themeColor: Colors.blue[400] ?? Colors.blue,
    ),
    GameData(
      id: 10,
      title: '打地鼠',
      subtitle: '反应速度',
      description: '主要测试用户的反应速度和注意力。',
      ruleText: '请在规定时间内尽可能多地击打地鼠，避开干扰项。',
      icon: Icons.sports_esports,
      themeColor: Colors.orange[400] ?? Colors.orange,
    ),
  ];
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
      availableScales: allScales, // 使用所有临床量表
      enableLeadOff: true,              // 默认开启阻抗检测
      enableRestingCollection: true,    // 默认开启静息采集
    )
      ..selectedScales.addAll(["PHQ-9 (抑郁症自评)", "GAD-7 (焦虑症筛查)", "AQ10 (孤独症谱系(简版))", "HAMD (汉密尔顿抑郁)","HAMA (汉密尔顿焦虑)", "PANAS (情感量表)", "QIDS-SR16 (抑郁症状快速)", "S-AI (焦虑敏感问卷)", "BIS/BAS (行为抑制激活)"])
      ..selectedGameIds[0] = true           // 默认选中颜色密码游戏
      ..gameDurations[0] = 100              // 游戏时长100秒
      ..gameShowInstructions[0] = true,     // 显示游戏说明

    ComboSetupData(
      id: "combo_asd",
      title: "ASD 孤独症评估",
      subtitle: "Autism Spectrum Disorder",
      icon: CupertinoIcons.person_2_square_stack_fill,
      color: const Color(0xFF30B0C7), // Teal
      availableScales: allScales, // 使用所有临床量表
    )..selectedScales.add("M-CHAT (婴幼儿孤独症)"),

    ComboSetupData(
      id: "combo_ad",
      title: "AD 认知障碍评估",
      subtitle: "Alzheimer's Disease",
      icon: CupertinoIcons.person_solid,
      color: const Color(0xFFFF9F0A), // Orange
      availableScales: allScales, // 使用所有临床量表
    )..selectedScales.addAll(["MMSE (精神状态检查)", "MoCA (蒙特利尔评估)"]),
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
  late List<GameData> _games;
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
    _games = generateMockGames();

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

                          // const SizedBox(height: 24),
                          // _buildSectionHeader("组合评估方案"),
                          // ..._comboTests.asMap().entries.map((e) => _buildNavItem(
                          //     id: "combo_${e.key}",
                          //     icon: e.value.icon,
                          //     title: e.value.title,
                          //     color: e.value.color
                          // )),

                          const SizedBox(height: 24),
                          _buildSectionHeader("具体游戏单项"),
                          ..._games.map((g) => _buildNavItem(
                              id: "game_${g.id}",
                              icon: g.icon,
                              title: g.title,
                              color: g.themeColor
                          )),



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
    } else if (_selectedId.startsWith("combo_")) {
      int idx = int.parse(_selectedId.split("_")[1]);
      return ComboConfigPanel(
        key: ValueKey(_selectedId), // 强制刷新
        comboData: _comboTests[idx],
        allGames: _games,
      );
    } else if (_selectedId == "game_puzzle") {
      return const _PuzzleConfigWrapper();
    } else if (_selectedId.startsWith("game_")) {
      int idx = int.parse(_selectedId.split("_")[1]);
      return GameConfigPanel(key: ValueKey(idx), gameData: _games[idx]);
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
// 5. [新增] 组合配置面板
// ==========================================
class ComboConfigPanel extends StatefulWidget {
  final ComboSetupData comboData;
  final List<GameData> allGames;

  const ComboConfigPanel({super.key, required this.comboData, required this.allGames});

  @override
  State<ComboConfigPanel> createState() => _ComboConfigPanelState();
}

class _ComboConfigPanelState extends State<ComboConfigPanel> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 顶部标题头
              Row(
                children: [
                  Container(
                    width: 56, height: 56,
                    decoration: BoxDecoration(
                        color: widget.comboData.color,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: widget.comboData.color.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))]
                    ),
                    child: Icon(widget.comboData.icon, color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 20),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.comboData.title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text("组合配置模式 · ${widget.comboData.subtitle}", style: const TextStyle(fontSize: 14, color: AppStyle.textSecondary)),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 40),

              // 1. 量表选择
              _buildSectionTitle("1. 评估量表选择", CupertinoIcons.doc_checkmark_fill),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: AppStyle.cardDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("请选择需要让患者填写的量表（可多选），将按顺序在游戏前展示。", style: TextStyle(color: AppStyle.textSecondary, fontSize: 13)),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12, runSpacing: 12,
                      children: widget.comboData.availableScales.map((scaleName) {
                        bool isSelected = widget.comboData.selectedScales.contains(scaleName);
                        return FilterChip(
                          label: Text(scaleName),
                          selected: isSelected,
                          checkmarkColor: Colors.white,
                          selectedColor: widget.comboData.color,
                          backgroundColor: const Color(0xFFF2F2F7),
                          labelStyle: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide.none),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                widget.comboData.selectedScales.add(scaleName);
                              } else {
                                widget.comboData.selectedScales.remove(scaleName);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // 2. 测评游戏选择
              _buildSectionTitle("2. 认知游戏编排", CupertinoIcons.game_controller_solid),
              const SizedBox(height: 12),
              Container(
                decoration: AppStyle.cardDecoration,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: Color(0xFFF2F2F7)))
                      ),
                      child: const Row(
                        children: [
                          SizedBox(width: 40),
                          Expanded(flex: 3, child: Text("游戏项目", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppStyle.textSecondary))),
                          Expanded(flex: 2, child: Text("单项时长 (秒)", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppStyle.textSecondary))),
                          SizedBox(width: 70, child: Text("显示说明", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppStyle.textSecondary))),
                        ],
                      ),
                    ),
                    ...widget.allGames.map((game) => _buildGameRow(game)),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // 3. 报告配置
              _buildSectionTitle("3. 结束动作", CupertinoIcons.doc_text_search),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                decoration: AppStyle.cardDecoration,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: const Color(0xFF34C759).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(CupertinoIcons.printer_fill, color: Color(0xFF34C759), size: 20),
                    ),
                    const SizedBox(width: 16),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("自动生成综合报告", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                        SizedBox(height: 2),
                        Text("测评全部完成后，是否立即展示AI分析结果", style: TextStyle(fontSize: 12, color: AppStyle.textSecondary)),
                      ],
                    ),
                    const Spacer(),
                    CupertinoSwitch(
                      value: widget.comboData.autoGenerateReport,
                      activeColor: const Color(0xFF34C759),
                      onChanged: (v) => setState(() => widget.comboData.autoGenerateReport = v),
                    )
                  ],
                ),
              ),

              const SizedBox(height: 60), // Bottom Safe Area
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: widget.comboData.color),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppStyle.textPrimary)),
      ],
    );
  }

  Widget _buildGameRow(GameData game) {
    bool isSelected = widget.comboData.selectedGameIds[game.id] ?? false;
    int duration = widget.comboData.gameDurations[game.id] ?? 60;
    bool showInst = widget.comboData.gameShowInstructions[game.id] ?? true;

    return Container(
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFF2F2F7), width: 1))
      ),
      child: Material(
        color: isSelected ? Colors.blue.withOpacity(0.02) : Colors.white,
        child: InkWell(
          onTap: () {
            setState(() {
              // Toggle selection
              if (isSelected) {
                widget.comboData.selectedGameIds[game.id] = false;
              } else {
                widget.comboData.selectedGameIds[game.id] = true;
                // Init defaults if not present
                widget.comboData.gameDurations.putIfAbsent(game.id, () => 60);
                widget.comboData.gameShowInstructions.putIfAbsent(game.id, () => true);
              }
            });
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Row(
              children: [
                // 1. Checkbox
                SizedBox(
                  width: 30,
                  child: Transform.scale(
                    scale: 0.9,
                    child: Checkbox(
                        value: isSelected,
                        activeColor: widget.comboData.color,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        side: BorderSide(color: Colors.grey.shade300, width: 2),
                        onChanged: (v) {
                          setState(() {
                            widget.comboData.selectedGameIds[game.id] = v!;
                            if(v) {
                              widget.comboData.gameDurations.putIfAbsent(game.id, () => 60);
                              widget.comboData.gameShowInstructions.putIfAbsent(game.id, () => true);
                            }
                          });
                        }
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // 2. Name & Icon
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      Icon(game.icon, size: 18, color: isSelected ? widget.comboData.color : Colors.grey.shade400),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                            game.title,
                            maxLines: 1,
                            style: TextStyle(
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                color: isSelected ? Colors.black : Colors.grey
                            )
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. Configurations (Only visible if selected)
                if (isSelected) ...[
                  // Duration Slider
                  Expanded(
                    flex: 2,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 40, // 宽度设置在这里
                          child: Text("$duration s", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: widget.comboData.color.withOpacity(0.8),
                              inactiveTrackColor: Colors.grey.shade200,
                              thumbColor: widget.comboData.color,
                              trackHeight: 3,
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                              overlayShape: SliderComponentShape.noOverlay,
                            ),
                            child: Slider(
                              value: duration.toDouble(),
                              min: 10, max: 180, divisions: 17,
                              onChanged: (v) => setState(() => widget.comboData.gameDurations[game.id] = v.toInt()),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                      ],
                    ),
                  ),

                  // Instruction Switch
                  SizedBox(
                    width: 60,
                    child: Center(
                      child: Transform.scale(
                        scale: 0.7,
                        child: CupertinoSwitch(
                          value: showInst,
                          activeColor: widget.comboData.color,
                          onChanged: (v) => setState(() => widget.comboData.gameShowInstructions[game.id] = v),
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  const Expanded(flex: 2, child: SizedBox()),
                  const SizedBox(width: 60),
                ]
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

class GameConfigPanel extends StatefulWidget {
  final GameData gameData;
  const GameConfigPanel({super.key, required this.gameData});
  @override
  State<GameConfigPanel> createState() => _GameConfigPanelState();
}

class _GameConfigPanelState extends State<GameConfigPanel> {

  @override
  void initState() {
    super.initState();
    // 设置fromSetting为true，以便显示配置内容
    if (!globalState.fromSetting) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        globalState.updateFromSetting(true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      // padding: const EdgeInsets.all(20),
      child: LayoutBuilder(builder: (BuildContext context, BoxConstraints constraints){
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Container(
            //   width: double.infinity,
            //   height: 50,
            //   child: Row(children: [
            //     Icon(widget.gameData.icon, size: 40, color: widget.gameData.themeColor),
            //     const SizedBox(width: 16),
            //     Text(widget.gameData.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))
            //   ]),
            // ),
            // const SizedBox(height: 20),
            Expanded(child: Container(
              width: double.infinity,
              constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height - 50),
              // padding: const EdgeInsets.all(20),
              // decoration: AppStyle.cardDecoration,
              child: _buildGamePage(),
            ))
          ],
        );
      }),
    );
  }

  Widget _buildGamePage() {
    // 根据游戏ID返回相应的游戏配置页面内容
    switch (widget.gameData.id) {
      case 0: // Stroop
        return StroopConfigWrapper();
      case 1: // Dot-Probe
        return const DotProbePage();
      case 2: // 记忆翻牌
        return const _CardConfigWrapper();
      case 3: // IGT 决策
        return const IgtPage();
      case 4: // Go/No-Go
        return const _GonogoConfigWrapper();
      case 5: // N-Back
        return const _NbackConfigWrapper();
      case 6: // 连线测试
        return const TmtPage();
      case 7: // 情绪识别
        return const _FertConfigWrapper();
      case 8: // 秘密规则
        return const WcstPage();
      case 9: // 拾光拼图
        return const _PuzzleConfigWrapper();
      case 10: // 打地鼠
        return const MoleConfigWrapper();
      default:
        return const Text("游戏配置页面开发中...");
    }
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

