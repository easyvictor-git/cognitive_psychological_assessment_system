// ==========================================
// 综合评估管理页面
// ==========================================
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../config.dart';

class ComboAssessmentConfigPage extends StatefulWidget {
  const ComboAssessmentConfigPage({super.key});
  @override
  State<ComboAssessmentConfigPage> createState() => _ComboAssessmentConfigPageState();
}

class _ComboAssessmentConfigPageState extends State<ComboAssessmentConfigPage> {
  late List<GameData> _games;
  late List<ComboSetupData> _comboTests;

  String? _selectedId;

  @override
  initState() {
    super.initState();
    _games = generateMockGames();
    _initConfigs();
  }

  // 初始化所有配置（确保正确的加载顺序）
  Future<void> _initConfigs() async {
    // 1. 先创建带有默认值的评估方案
    _comboTests = generateComboTests();

    // 2.将第一项设置为默认选中
    if (_comboTests.isNotEmpty) {
      setState(() {
        _selectedId = _comboTests.first.id;
      });
    }

    // 3. 加载保存的配置（如果存在，会覆盖默认值）
    for (var combo in _comboTests) {
      await combo.loadConfig();
    }

    // 6. 更新UI显示
    if (mounted) {
      setState(() {});
    }
    debugPrint('所有配置初始化完成');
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
            "综合评估管理",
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
                    const Divider(height: 1, color: Color(0xFFE5E5EA)),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          _buildSectionHeader("综合评估方案"),
                          ..._comboTests.map((e) => _buildNavItem(
                              id: e.id,
                              icon: e.icon,
                              title: e.title,
                              color: e.color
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
    if (_selectedId != null) {
      int index = _comboTests.indexWhere((element) => element.id == _selectedId);

      if (index != -1) {
        return ComboConfigPanel(
          key: ValueKey(_selectedId), // 强制刷新
          comboData: _comboTests[index],
          allGames: _games,
        );
      }
    }

    return const SizedBox();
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

              // 1. 开始动作
              _buildSectionTitle("1. 开始动作", CupertinoIcons.play),
              const SizedBox(height: 12),
              Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    decoration: AppStyle.cardDecoration,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: const Color(0xFF34C759).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.signal_cellular_alt, color: Color(0xFF34C759), size: 20),
                        ),
                        const SizedBox(width: 16),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("阻抗检测", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                            SizedBox(height: 2),
                            Text("检查电极片贴合质量，确保信号稳定", style: TextStyle(fontSize: 12, color: AppStyle.textSecondary)),
                          ],
                        ),
                        const Spacer(),
                        CupertinoSwitch(
                          value: widget.comboData.enableLeadOff,
                          activeColor: const Color(0xFF34C759),
                          onChanged: (v) {
                            setState(() => widget.comboData.enableLeadOff = v);
                            widget.comboData.saveConfig();
                          },
                        )
                      ],
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    decoration: AppStyle.cardDecoration,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: const Color(0xFF34C759).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(CupertinoIcons.heart_fill, color: Color(0xFF34C759), size: 20),
                        ),
                        const SizedBox(width: 16),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("静息采集", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                            SizedBox(height: 2),
                            Text("保持平静状态下记录基线生理数据", style: TextStyle(fontSize: 12, color: AppStyle.textSecondary)),
                          ],
                        ),
                        const Spacer(),
                        CupertinoSwitch(
                          value: widget.comboData.enableRestingCollection,
                          activeColor: const Color(0xFF34C759),
                          onChanged: (v) {
                            setState(() => widget.comboData.enableRestingCollection = v);
                            widget.comboData.saveConfig();
                          },
                        )
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // 2. 量表选择
              _buildSectionTitle("2. 评估量表选择", CupertinoIcons.doc_checkmark_fill),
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
                            // 自动保存配置
                            widget.comboData.saveConfig();
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // 3. 测评游戏选择
              _buildSectionTitle("3. 认知游戏编排", CupertinoIcons.game_controller_solid),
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

              // 4. 报告配置
              _buildSectionTitle("4. 结束动作", CupertinoIcons.doc_text_search),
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
                      onChanged: (v) {
                        setState(() => widget.comboData.autoGenerateReport = v);
                        widget.comboData.saveConfig();
                      },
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
            // 自动保存配置
            widget.comboData.saveConfig();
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
                          // 保存游戏编排配置
                          widget.comboData.saveConfig();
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
                              onChanged: (v) {
                                setState(() => widget.comboData.gameDurations[game.id] = v.toInt());
                                widget.comboData.saveConfig();
                              },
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
                          onChanged: (v) {
                            setState(() => widget.comboData.gameShowInstructions[game.id] = v);
                            widget.comboData.saveConfig();
                          },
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
