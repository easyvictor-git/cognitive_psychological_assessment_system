import 'package:cognitive_psychological_assessment_system/States/global_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../Colors/app_style.dart';

class TaskSettings extends StatefulWidget {
  const TaskSettings({super.key});

  @override
  State<TaskSettings> createState() => _TaskSettingsState();
}

class _TaskSettingsState extends State<TaskSettings> {

  final List<Map<String, dynamic>> taskItems = [
    {'title': 'Stroop', 'route': '/stroop_configuration_view', 'sub': '色词干扰', 'icon': Icons.palette, 'color': Colors.red[400]},
    {'title': 'Dot-Probe', 'route': '/dot_probe', 'sub': '注意偏向', 'icon': Icons.center_focus_strong, 'color': Colors.blue[600]},
    {'title': '记忆翻牌', 'route': '/card', 'sub': '视觉显像', 'icon': Icons.grid_view, 'color': Colors.green[600]},
    {'title': 'IGT 决策', 'route': '/igt', 'sub': '风险博弈', 'icon': Icons.casino, 'color': Colors.amber[700]},
    {'title': 'Go/No-Go', 'route': '/gonogo', 'sub': '抑制控制', 'icon': Icons.traffic, 'color': Colors.deepOrange},
    {'title': 'SST', 'route': '/sst', 'sub': '停止信号任务', 'icon': Icons.stop_circle, 'color': Colors.red},
    {'title': 'N-Back', 'route': '/nback', 'sub': '工作记忆', 'icon': Icons.layers, 'color': Colors.indigo},
    {'title': '连线测试', 'sub': 'TMT执行功能', 'icon': Icons.gesture, 'color': Colors.blueGrey},
    {'title': '情绪识别', 'route': '/fert', 'sub': 'Ekman脸谱', 'icon': Icons.face, 'color': Colors.purple[300]},
    {'title': '恐惧图片', 'route': '/fear_image', 'sub': '关节恐惧评估', 'icon': Icons.image_outlined, 'color': Colors.teal},
  ];

  bool _adaptiveEnabled = true;
  final GlobalState _globalState = GlobalState.getInstance();

  @override
  void initState() {
    super.initState();
    initCommonParams();
    _globalState.initMockMode();
    _globalState.addListener(_onGlobalStateChanged);
  }

  @override
  void dispose() {
    _globalState.removeListener(_onGlobalStateChanged);
    super.dispose();
  }

  void _onGlobalStateChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> initCommonParams() async {
    final defaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 20,
      'enableAutoProgression': true,
      'showInstructions': true,
    };
    final params = await GlobalState.getInstance().loadGameParams('common_params', defaultParams);
    setState(() {
      _adaptiveEnabled = params['exportReport'] ?? true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppStyle.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text("Task Settings", style: TextStyle(color: AppStyle.textMain, fontWeight: FontWeight.bold)),
      ),
      body: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      _buildSectionHeader("认知任务设置 (Cognitive Task Setting)", CupertinoIcons.game_controller),
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: taskItems.map((item) => _buildItemTile(item, context: context)).toList(),
                      ),
                      const SizedBox(height: 24,),

                      _buildSectionHeader("全局调控 (Global Settings)", Icons.settings),
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text("是否出报告",
                                  style: TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: const Text("启用后测试结束自动生成评估报告",
                                  style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                              value: _adaptiveEnabled,
                              activeTrackColor: AppStyle.primaryBlue,
                              onChanged: (v) {
                                setState(() {
                                  _adaptiveEnabled = v;
                                });

                                final defaultParams = {
                                  'exportReport': _adaptiveEnabled,
                                };
                                GlobalState.getInstance().saveGameParams('common_params', defaultParams);
                              },
                            ),
                            const Divider(height: 1, indent: 16, endIndent: 16),

                            SwitchListTile(
                              title: Row(
                                children: [
                                  Icon(
                                    Icons.memory,
                                    color: _globalState.isMockMode ? Colors.orange : Colors.grey,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text("虚拟调试模式 (Mock Mode)",
                                      style: TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    _globalState.isMockMode
                                      ? "已启用：使用虚拟 EEG 设备生成模拟脑电数据"
                                      : "已禁用：使用真实 EEG 硬件设备",
                                    style: const TextStyle(fontSize: 12, color: AppStyle.textSub),
                                  ),
                                  if (_globalState.isMockMode) ...[
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.shade100,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        "DEBUG MODE",
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.orange.shade800,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              value: _globalState.isMockMode,
                              activeTrackColor: Colors.orange,
                              onChanged: (v) async {
                                await _globalState.toggleMockMode(v);
                              },
                            ),

                            if (_globalState.isMockMode)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Divider(),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(Icons.info_outline, size: 14, color: Colors.grey.shade600),
                                        const SizedBox(width: 6),
                                        Text(
                                          "虚拟设备状态",
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    _buildMockStatusItem("设备名称", "Mock_EEG_Band"),
                                    _buildMockStatusItem("MAC地址", "00:11:22:33:44:55"),
                                    _buildMockStatusItem("采样率", "250 Hz"),
                                    _buildMockStatusItem("通道数", "5 通道"),
                                    _buildMockStatusItem("数据类型", "模拟正弦波 + 随机噪声"),
                                    _buildMockStatusItem("上云标签", "自动添加 [Mock_Debug]"),
                                  ],
                                ),
                              ),

                            const Divider(height: 1, indent: 16, endIndent: 16),

                            ListTile(
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.indigo.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.admin_panel_settings,
                                  color: Colors.indigo,
                                ),
                              ),
                              title: const Text(
                                "测评总控台",
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: const Text(
                                "高级游戏参数配置与组合测试方案",
                                style: TextStyle(fontSize: 12, color: AppStyle.textSub),
                              ),
                              trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                              onTap: () {
                                context.push('/admin_dashboard');
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppStyle.textMain),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppStyle.textMain)),
        ],
      ),
    );
  }

  Widget _buildItemTile(Map<String, dynamic> item, {required BuildContext context}) {
    return GestureDetector(
      onTap: () {
        if (item['route'] != null) {
          GlobalState.getInstance().updateFromSetting(true);
          context.push(item['route']);
        }
      },
      child: Container(
        width: 150,
        height: 100,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.transparent),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(item['icon'] as IconData, size: 22, color: (item['color'] as Color).withOpacity(0.8)),
            const Spacer(),
            Text(
              item['title'] as String,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppStyle.textSub),
              maxLines: 1,
            ),
            Text(
              item['sub'] as String,
              style: TextStyle(fontSize: 10, color: Colors.grey[500]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  void _showPatientDialog(GlobalState globalState) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('选择患者档案'),
        content: const Text('所有医疗数据必须归档至具体患者。\n请选择或创建档案。'),
        actions: [
          CupertinoDialogAction(
            child:Text('模拟: 张大爷 (轻度认知障碍)'),
            onPressed: () {
              Navigator.pop(ctx);
            },
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('新建档案'),
            onPressed: () {
              Navigator.pop(ctx);
            },
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('取消'),
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }

  Widget _buildMockStatusItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade800,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}
