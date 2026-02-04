import 'package:cognitive_psychological_assessment_system/Routers/router.dart';
import 'package:cognitive_psychological_assessment_system/States/global_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../Colors/app_style.dart';
import '../../main.dart';

class TaskSettings extends StatefulWidget {
  const TaskSettings({super.key});

  @override
  State<TaskSettings> createState() => _TaskSettingsState();
}

class _TaskSettingsState extends State<TaskSettings> {

  final List<Map<String, dynamic>> taskItems = [
    {'title': 'Stroop', 'route': '/stroop', 'sub': '色词干扰', 'icon': Icons.palette, 'color': Colors.red[400]},
    {'title': 'Dot-Probe', 'route': '/dot_probe', 'sub': '注意偏向', 'icon': Icons.center_focus_strong, 'color': Colors.blue[600]},
    {'title': '记忆翻牌', 'route': '/card', 'sub': '视觉显像', 'icon': Icons.grid_view, 'color': Colors.green[600]},
    {'title': 'IGT 决策', 'route': '/igt', 'sub': '风险博弈', 'icon': Icons.casino, 'color': Colors.amber[700]},
    {'title': 'Go/No-Go', 'route': '/gonogo', 'sub': '抑制控制', 'icon': Icons.traffic, 'color': Colors.deepOrange},
    {'title': 'N-Back', 'route': '/nback', 'sub': '工作记忆', 'icon': Icons.layers, 'color': Colors.indigo},
    {'title': '连线测试', 'sub': 'TMT执行功能', 'icon': Icons.gesture, 'color': Colors.blueGrey},
    {'title': '情绪识别', 'route': '/fert', 'sub': 'Ekman脸谱', 'icon': Icons.face, 'color': Colors.purple[300]},
  ];

  bool _adaptiveEnabled = true;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    initCommonParams();
  }

  /// 初始化 Card 游戏参数
  Future<void> initCommonParams() async {
    final defaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 20,
      'enableAutoProgression': true,
      'showInstructions': true,
    };
    final params = await globalState.loadGameParams('common_params', defaultParams);
    setState(() {
      _adaptiveEnabled = params['exportReport'] ?? true;
    });
  }

  @override
  Widget build(BuildContext context) {
    // 使用 LayoutBuilder + SingleChildScrollView 解决高度溢出问题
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
                    // mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // const SizedBox(height: 40),
                      _buildSectionHeader("认知任务设置 (Cognitive Task Setting)", CupertinoIcons.game_controller),
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: taskItems.map((item) => _buildItemTile(item, globalState, context: context)).toList(),
                      ),
                      const SizedBox(height: 16,),
                      SwitchListTile(
                        title: const Text("是否出报告",
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        // subtitle: const Text("",
                        //     style:
                        //     TextStyle(fontSize: 12, color: AppStyle.textSub)),
                        value: _adaptiveEnabled,
                        // Fix: activeColor -> activeTrackColor
                        activeTrackColor: AppStyle.primaryBlue,
                        onChanged: (v) {
                          setState(() {
                            _adaptiveEnabled = v;
                          });

                          final defaultParams = {
                            'exportReport': _adaptiveEnabled,
                          };
                          globalState.saveGameParams('common_params', defaultParams);
                        },
                      )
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
          Icon(icon, size: 20, color: AppColors.textMain),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textMain)),
        ],
      ),
    );
  }

  Widget _buildItemTile(Map<String, dynamic> item, GlobalState globalState,{required BuildContext context}) {
    return GestureDetector(
      onTap: () {
        if (item['route'] != null) {
          globalState.updateFromSetting(true);
          context.push(item['route']);
        } else {
          // _showPatientDialog(globalState);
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
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textMain),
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

  // 检查是否选择了患者
  // bool _ensurePatientSelected(GlobalState globalState, VoidCallback onProceed) {
  //   if (globalState.currentPatient != null) {
  //     onProceed();
  //     return true;
  //   } else {
  //     _showPatientDialog(globalState);
  //     return false;
  //   }
  // }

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
              // setState(() => globalState.currentPatient = Patient(id: '001', name: '张大爷', info: '78岁 | MCI 风险', severityRating: 3));
              Navigator.pop(ctx);
            },
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('新建档案'),
            onPressed: () {
              // setState(() => globalState.currentPatient = Patient(id: '999', name: '访客测试', info: '未知年龄 | 首次建档'));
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
}