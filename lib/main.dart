import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'Routers/router.dart'; // 引入iOS风格组件库

void main() {
  runApp(const DoctorPadApp());
}

// ================= 设计系统：专业医疗 + 科技冷淡风 =================
class AppColors {
  // 背景与基础色
  static const Color bg = Color(0xFFF2F4F7); // 冷淡的蓝灰背景
  static const Color primaryBlue = Color(0xFF0066CC); // 科技蓝

  // 文字色
  static const Color textMain = Color(0xFF1A202C); // 深灰黑
  static const Color textSub = Color(0xFF718096); // 灰色文案

  // 状态色
  static const Color activeGreen = Color(0xFF38A169);
}

class DoctorPadApp extends StatelessWidget {
  const DoctorPadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      title: '认知心理评估系统',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.bg,
        fontFamily: 'Roboto',
        primaryColor: AppColors.primaryBlue,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primaryBlue,
          surface: Colors.white,
        ),
        // 全局字体统一样式
        textTheme: const TextTheme(
          displayLarge: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.w700, letterSpacing: -0.8),
          bodyLarge: TextStyle(color: AppColors.textMain, fontSize: 16),
          bodyMedium: TextStyle(color: AppColors.textSub, fontSize: 14),
        ),
      ),
    );
  }
}

// 模拟患者数据模型
class Patient {
  final String id;
  final String name;
  final String info;
  int severityRating;
  Patient({required this.id, required this.name, required this.info, this.severityRating = 0});
}

// ================= 主控制台框架 =================
class MainDashboard extends StatefulWidget {
  const MainDashboard({super.key});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int _selectedIndex = 0;
  Patient? _currentPatient;

  // 页面列表
  List<Widget> _getCurrentPages() {
    return [
      AssessmentPage(onCheckPatient: _ensurePatientSelected),
      TrainingPage(onCheckPatient: _ensurePatientSelected),
      AdminPage(
          currentPlayer: _currentPatient,
          onPatientChanged: (p) => setState(() => _currentPatient = p)
      ),
    ];
  }

  // 检查是否选择了患者
  bool _ensurePatientSelected(VoidCallback onProceed) {
    if (_currentPatient != null) {
      onProceed();
      return true;
    } else {
      _showPatientDialog();
      return false;
    }
  }

  void _showPatientDialog() {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('选择患者档案'),
        content: const Text('所有医疗数据必须归档至具体患者。\n请选择或创建档案。'),
        actions: [
          CupertinoDialogAction(
            child: const Text('模拟: 张大爷 (轻度认知障碍)'),
            onPressed: () {
              setState(() => _currentPatient = Patient(id: '001', name: '张大爷', info: '78岁 | MCI 风险', severityRating: 3));
              Navigator.pop(ctx);
            },
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('新建档案'),
            onPressed: () {
              setState(() => _currentPatient = Patient(id: '999', name: '访客测试', info: '未知年龄 | 首次建档'));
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

  @override
  Widget build(BuildContext context) {
    final currentPages = _getCurrentPages();
    final pageTitles = ['评估中心', '数字疗法', '系统设置'];

    return Scaffold(
      body: Row(
        children: [
          // ================= 左侧导航栏 (已修复报错) =================
          Container(
            width: 80,
            // 关键修复：color 必须放在 decoration 内部
            decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(2,0))]
            ),
            child: Column(
              children: [
                const SizedBox(height: 50),
                const Icon(CupertinoIcons.waveform_path_ecg, color: AppColors.primaryBlue, size: 32),
                const SizedBox(height: 40),
                _buildNavItem(0, CupertinoIcons.doc_text, CupertinoIcons.doc_text_fill),
                _buildNavItem(1, CupertinoIcons.game_controller, CupertinoIcons.game_controller_solid),
                _buildNavItem(2, CupertinoIcons.gear, CupertinoIcons.gear_solid),
                const Spacer(),
                const Padding(
                  padding: EdgeInsets.only(bottom: 30),
                  child: CircleAvatar(
                    backgroundColor: AppColors.bg,
                    child: Icon(Icons.person, color: Colors.grey),
                  ),
                )
              ],
            ),
          ),

          // ================= 右侧内容区 =================
          Expanded(
            child: Column(
              children: [
                // 顶部 Header
                Container(
                  padding: const EdgeInsets.fromLTRB(40, 50, 40, 20),
                  color: AppColors.bg,
                  child: Row(
                    children: [
                      Text(
                        pageTitles[_selectedIndex],
                        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.textMain, letterSpacing: -1),
                      ),
                      const Spacer(),
                      // 患者显示胶囊
                      GestureDetector(
                        onTap: () {
                          if(_currentPatient != null) setState(()=>_currentPatient=null);
                          else _showPatientDialog();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: _currentPatient == null ? Colors.transparent : AppColors.primaryBlue.withOpacity(0.3)
                            ),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 4, offset: const Offset(0, 2))
                            ],
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _currentPatient == null ? CupertinoIcons.person_add : CupertinoIcons.person_crop_square_fill,
                                size: 16,
                                color: _currentPatient == null ? Colors.grey : AppColors.primaryBlue,
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _currentPatient == null ? "选择档案" : _currentPatient!.name,
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: _currentPatient == null ? Colors.grey[700] : AppColors.primaryBlue
                                    ),
                                  ),
                                  if (_currentPatient != null)
                                    Text(
                                      _currentPatient!.info,
                                      style: const TextStyle(fontSize: 10, color: AppColors.textSub),
                                    )
                                ],
                              ),
                              if (_currentPatient != null) ...[
                                const SizedBox(width: 12),
                                const Icon(CupertinoIcons.xmark, size: 14, color: Colors.grey)
                              ]
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: currentPages[_selectedIndex]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, IconData activeIcon) {
    bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(vertical: 12),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
            isSelected ? activeIcon : icon,
            color: isSelected ? Colors.white : Colors.grey[400],
            size: 22
        ),
      ),
    );
  }
}

// ================= 1. 评估中心 (保持整洁) =================
class AssessmentPage extends StatelessWidget {
  final Function(VoidCallback) onCheckPatient;
  const AssessmentPage({super.key, required this.onCheckPatient});

  @override
  Widget build(BuildContext context) {
    // 1. 量表数据
    final List<Map<String, dynamic>> scaleItems = [
      {'title': 'PHQ-9', 'sub': '抑郁症自评', 'icon': Icons.assignment, 'color': Colors.indigo},
      {'title': 'GAD-7', 'sub': '焦虑症筛查', 'icon': Icons.waves, 'color': Colors.blueGrey},
      {'title': 'MMSE', 'sub': '精神状态检查', 'icon': Icons.psychology, 'color': Colors.teal},
      {'title': 'MoCA', 'sub': '蒙特利尔评估', 'icon': Icons.menu_book, 'color': Colors.deepPurple},
      {'title': 'M-CHAT', 'sub': '婴幼儿孤独症', 'icon': Icons.child_friendly, 'color': Colors.pink[300]},
      {'title': 'AQ', 'sub': '孤独症谱系', 'icon': Icons.extension, 'color': Colors.orange[800]},
      {'title': 'AD8', 'sub': '早期痴呆', 'icon': Icons.hourglass_empty, 'color': Colors.brown},
    ];

    // 2. 任务数据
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

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 40, right: 40, bottom: 64),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.star_circle_fill, color: Colors.blueGrey[700], size: 20),
              const SizedBox(width: 8),
              Text("Expert Protocols", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.blueGrey[700])),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 130,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: [
                _buildProtocolCard("抑郁症筛查包", "PHQ-9 + EKG + 认知", Colors.orange[50]!, Colors.orange[800]!, onCheckPatient),
                _buildProtocolCard("阿尔兹海默筛查", "MMSE + 画钟 + 步态", Colors.green[50]!, Colors.green[800]!, onCheckPatient),
                _buildProtocolCard("自闭症评估", "ADOS + 眼动追踪", Colors.purple[50]!, Colors.purple[800]!, onCheckPatient),
              ],
            ),
          ),

          const SizedBox(height: 40),
          _buildSectionHeader("临床量表 (Clinical Scales)", CupertinoIcons.doc_text_search),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: scaleItems.map((item) => _buildItemTile(item, context: context)).toList(),
          ),

          const SizedBox(height: 40),
          _buildSectionHeader("认知任务 (Cognitive Tasks)", CupertinoIcons.game_controller),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: taskItems.map((item) => _buildItemTile(item, context: context)).toList(),
          ),
        ],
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

  Widget _buildProtocolCard(String title, String subtitle, Color bgTint, Color accentColor, Function(VoidCallback) callback) {
    return GestureDetector(
      onTap: () => callback(() {}),
      child: Container(
        width: 220,
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.withOpacity(0.1)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))
            ]
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
              child: Text("PROTOCOL", style: TextStyle(fontSize: 9, color: accentColor, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            ),
            const Spacer(),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textMain)),
            Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSub)),
          ],
        ),
      ),
    );
  }

  Widget _buildItemTile(Map<String, dynamic> item, {required BuildContext context}) {
    return GestureDetector(
      onTap: () {
        if (item['route'] != null) {
          context.push(item['route']);
        } else {
          onCheckPatient(() {});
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
}

// ================= 2. 训练中心 (风格重构：统一为临床极简白卡片风) =================
class TrainingPage extends StatelessWidget {
  final Function(VoidCallback) onCheckPatient;
  const TrainingPage({super.key, required this.onCheckPatient});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 40, right: 40, bottom: 60),
      children: [
        // 顶部的小提示，增加医疗软件的氛围
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Row(
            children: [
              Icon(CupertinoIcons.checkmark_shield_fill, color: AppColors.activeGreen, size: 18),
              const SizedBox(width: 8),
              Text(
                "处方化数字疗法 (DTx Prescriptions)",
                style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
        ),

        // 1. 抑郁症 - 光合作用 (风格：Teal 青色 / 呼吸感)
        _buildMedicalCard(
          context,
          title: "光合作用 (Photosynthesis)",
          category: "情绪干预模块",
          accentColor: Colors.teal,
          icon: CupertinoIcons.sun_max_fill,
          description: "基于 CBT 认知行为疗法的数字化干预，旨在调节负面情绪偏向。",
          tasks: [
            {'name': 'CBM 认知偏差矫正', 'time': '15 min', 'tag': '每日必做', 'icon': Icons.tune},
            {'name': 'ABM 积极关注训练', 'time': '10 min', 'tag': '强化', 'icon': Icons.filter_center_focus},
          ],
        ),

        // 2. 自闭症 - 社交罗盘 (风格：Indigo 靛蓝 / 专注)
        _buildMedicalCard(
          context,
          title: "社交罗盘 (Social Compass)",
          category: "社交认知模块",
          accentColor: Colors.indigo,
          icon: CupertinoIcons.compass_fill,
          description: "通过模拟面部表情与复杂社交情境，训练心智理论 (ToM) 能力。",
          tasks: [
            {'name': '面部情绪解码', 'time': '10 min', 'tag': '核心能力', 'icon': Icons.face_retouching_natural},
            {'name': 'ToM 情境推演', 'time': '20 min', 'tag': '以及难度', 'icon': Icons.psychology},
          ],
        ),

        // 3. 老年痴呆 - 脑力工坊 (风格：Orange 暖橙 / 活力)
        _buildMedicalCard(
          context,
          title: "脑力工坊 (Brain Workshop)",
          category: "执行功能康复",
          accentColor: Colors.orange[800]!,
          icon: CupertinoIcons.layers_alt_fill,
          description: "针对 MCI 人群的执行功能与工作记忆强化训练。",
          tasks: [
            {'name': 'N-Back 记忆刷新', 'time': '12 min', 'tag': '金标准', 'icon': Icons.memory},
            {'name': '海马体空间导航', 'time': '15 min', 'tag': '视觉空间', 'icon': Icons.map_outlined},
            {'name': '双重任务干扰', 'time': '8 min', 'tag': '注意分配', 'icon': Icons.splitscreen},
          ],
        ),
      ],
    );
  }

  Widget _buildMedicalCard(
      BuildContext context, {
        required String title,
        required String category,
        required Color accentColor,
        required IconData icon,
        required String description,
        required List<Map<String, dynamic>> tasks,
      }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        // 统一的阴影风格，和评估中心一致
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
        border: Border.all(color: Colors.grey.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 卡片头部
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 左侧大图标容器
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: accentColor, size: 28),
                ),
                const SizedBox(width: 16),
                // 标题与描述
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            title,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textMain),
                          ),
                          const SizedBox(width: 8),
                          // 类别标签
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              border: Border.all(color: accentColor.withOpacity(0.3)),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              category,
                              style: TextStyle(fontSize: 10, color: accentColor, fontWeight: FontWeight.w600),
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: const TextStyle(fontSize: 13, color: AppColors.textSub, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 分割线
          Divider(height: 1, color: Colors.grey.withOpacity(0.1)),

          // 任务列表
          ListView.separated(
            shrinkWrap: true, // 关键：让ListView在Column中自适应高度
            physics: const NeverScrollableScrollPhysics(), // 禁止内部滚动
            itemCount: tasks.length,
            separatorBuilder: (c, i) => Divider(height: 1, indent: 24, endIndent: 24, color: Colors.grey.withOpacity(0.05)),
            itemBuilder: (ctx, index) {
              final task = tasks[index];
              return InkWell(
                onTap: () => onCheckPatient(() {}),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Row(
                    children: [
                      Icon(task['icon'], size: 20, color: Colors.grey[400]),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task['name'],
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.textMain),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(Icons.access_time, size: 12, color: Colors.grey[400]),
                                const SizedBox(width: 4),
                                Text(task['time'], style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(4)),
                                  child: Text(task['tag'], style: TextStyle(fontSize: 10, color: Colors.grey[600])),
                                )
                              ],
                            )
                          ],
                        ),
                      ),
                      // 启动按钮
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: accentColor.withOpacity(0.5)),
                            boxShadow: [BoxShadow(color: accentColor.withOpacity(0.1), blurRadius: 4, offset:const Offset(0, 2))]
                        ),
                        child: Text(
                          "开始",
                          style: TextStyle(color: accentColor, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      )
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8), // 底部留白
        ],
      ),
    );
  }
}

// ================= 3. 后台管理 (极简灰度风格) =================
class AdminPage extends StatelessWidget {
  final Patient? currentPlayer;
  final Function(Patient?) onPatientChanged;

  const AdminPage({super.key, required this.currentPlayer, required this.onPatientChanged});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 40),
      children: [
        // 设备状态卡片
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
              color: const Color(0xFF2D3748), // Dark gunmetal
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: const Color(0xFF2D3748).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))]
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.bluetooth_connected, color: Colors.lightBlueAccent),
              ),
              const SizedBox(width: 16),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Muse EEG Headband", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                  SizedBox(height: 4),
                  Text("Signal: Excellent • Battery: 82%", style: TextStyle(color: Colors.greenAccent, fontSize: 12)),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(border: Border.all(color: Colors.white24), borderRadius: BorderRadius.circular(20)),
                child: const Text("CONNECTED", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              )
            ],
          ),
        ),

        const SizedBox(height: 40),
        const Text("SESSION DATA", style: TextStyle(color: AppColors.textSub, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.5)),
        const SizedBox(height: 12),

        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.withOpacity(0.1))),
          child: Column(
            children: [
              _buildSettingItem(
                  icon: CupertinoIcons.person_crop_circle,
                  title: "Active Patient",
                  value: currentPlayer?.name ?? "None Selected",
                  isFirst: true
              ),
              Padding(padding: const EdgeInsets.only(left: 56), child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(
                  icon: CupertinoIcons.waveform,
                  title: "Severity Index",
                  value: currentPlayer != null ? "Level ${currentPlayer!.severityRating}" : "-"
              ),
            ],
          ),
        ),

        const SizedBox(height: 32),
        const Text("DATA EXPORT", style: TextStyle(color: AppColors.textSub, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.5)),
        const SizedBox(height: 12),

        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.withOpacity(0.1))),
          child: Column(
            children: [
              _buildSettingItem(icon: CupertinoIcons.doc_chart, title: "Export to CSV", isFirst: true),
              Padding(padding: const EdgeInsets.only(left: 56), child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(icon: CupertinoIcons.share, title: "Share Report"),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    String? value,
    bool isFirst = false
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Icon(icon, color: AppColors.textMain, size: 22),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: AppColors.textMain)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null) Text(value, style: const TextStyle(color: AppColors.textSub, fontSize: 15)),
          const SizedBox(width: 8),
          const Icon(CupertinoIcons.chevron_forward, size: 14, color: Colors.grey),
        ],
      ),
      onTap: (){},
    );
  }
}
