import 'dart:async';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'Common/Utils/request_permission.dart';
import 'Pages/patient/patient.dart';
import 'Routers/router.dart'; // 引入iOS风格组件库

import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

import 'States/global_state.dart';

// 导入游戏页面
import 'Pages/match.dart';
import 'Pages/mole.dart';
import 'Pages/puzzle.dart';
import 'Pages/schulte.dart';
import 'Pages/sudou.dart';

// 导入临床量表相关页面
import 'Pages/ClinicalScale/scale_phq9.dart';
import 'Pages/ClinicalScale/scale_gad7.dart';
import 'Pages/ClinicalScale/scale_ad8.dart';
import 'Pages/ClinicalScale/scale_hamd.dart';
import 'Pages/ClinicalScale/scale_hama.dart';
import 'Pages/ClinicalScale/scale_dars.dart';
import 'Pages/ClinicalScale/scale_panas.dart';
import 'Pages/ClinicalScale/scale_qids.dart';
import 'Pages/ClinicalScale/scale_sai.dart';
import 'Pages/ClinicalScale/scale_bis.dart';
import 'Pages/ClinicalScale/scale_aq10.dart';
import 'Pages/ClinicalScale/scale_aq50.dart';
import 'Pages/ClinicalScale/scale_mmse.dart';
import 'Pages/ClinicalScale/scale_moca.dart';
import 'Pages/ClinicalScale/scale_mchatr.dart';

final GlobalState globalState = GlobalState.getInstance();


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var color = false;
  assert((){
    color = true;
    return true;
  }());
  await EPStudioSdkFlutter.instance.init();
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

class DoctorPadApp extends StatefulWidget {
  const DoctorPadApp({super.key});

  @override
  State<DoctorPadApp> createState() => _DoctorPadAppState();
}

class _DoctorPadAppState extends State<DoctorPadApp> with WidgetsBindingObserver {

  var ctl = EPStudioSdkFlutter.instance;
  var logger = SDKLogger.instance.frontLogger;
  String msg = "";

  List<DeviceInfo> devicesList = [];
  List<EPData> dataList = [];

  StreamSubscription? dataStream;
  StreamSubscription? msgStream;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    // 建立socket监听
    dataStream = EPStudioSdkFlutter.instance.dataStream.listen((event) {
      if (event.dataType == DataType.EP) {
        var data = event.data as List<EPData>;
        // print('dataList: $data');
        // globalState.updateDataList(data);
        // setState(() {});
        // dataList: [
        // EPData{
        // deviceId: EC:9C:E2:F8:DF:AA,
        // timestamp: 983,
        // data: {
        // 1: [15890.591784050386, 15890.591784050386, 15890.591784050386, 15890.591784050386, ...]
      }
    });

    msgStream = EPStudioSdkFlutter.instance.msgStream.listen((event) {
      // print('msgList: ${event.msg}');
      if (event.type == MessageType.DEVICE) {
        var list = event.msg as List<DeviceInfo>;
        // print('msgList: $list');
        globalState.updateDevicesList(list);
      } else {

      }
    });
  }

  @override
  void dispose() async {
    // TODO: implement dispose
    // if (globalState.isScreenRecording) await globalState.stopScreenRecord();
    // if (globalState.isDataRecording) await globalState.stopDataRecord();
    dataStream?.cancel();
    msgStream?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => globalState),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        debugShowCheckedModeBanner: false,
        builder: EasyLoading.init(),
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
      ),
    );
  }
}

// class DoctorPadApp extends StatelessWidget {
//   const DoctorPadApp({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return MultiProvider(
//       providers: [
//         ChangeNotifierProvider(create: (_) => globalState),
//       ],
//       child: MaterialApp.router(
//         routerConfig: router,
//         debugShowCheckedModeBanner: false,
//         title: '认知心理评估系统',
//         theme: ThemeData(
//           useMaterial3: true,
//           scaffoldBackgroundColor: AppColors.bg,
//           fontFamily: 'Roboto',
//           primaryColor: AppColors.primaryBlue,
//           colorScheme: ColorScheme.fromSeed(
//             seedColor: AppColors.primaryBlue,
//             surface: Colors.white,
//           ),
//           // 全局字体统一样式
//           textTheme: const TextTheme(
//             displayLarge: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.w700, letterSpacing: -0.8),
//             bodyLarge: TextStyle(color: AppColors.textMain, fontSize: 16),
//             bodyMedium: TextStyle(color: AppColors.textSub, fontSize: 14),
//           ),
//         ),
//       ),
//     );
//   }
// }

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
      const DashboardLevel1(),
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
              // globalState.currentPatient = Patient(id: '001', name: '张大爷', info: '78岁 | MCI 风险', severityRating: 3);
              Navigator.pop(ctx);
            },
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('新建档案'),
            onPressed: () {
              setState(() => _currentPatient = Patient(id: '999', name: '访客测试', info: '未知年龄 | 首次建档'));
              // globalState.currentPatient = Patient(id: '999', name: '访客测试', info: '未知年龄 | 首次建档');
                  Navigator.pop(ctx);
            },
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('取消'),
            onPressed: () {
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentPages = _getCurrentPages();
    final pageTitles = ['评估中心', '数字疗法', '系统设置', '患者管理'];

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
                _buildNavItem(3, CupertinoIcons.person_3, CupertinoIcons.person_3_fill),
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
                _selectedIndex == 3 ? Container() : Container(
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
      {'title': 'AQ10', 'sub': '孤独症谱系(简版)', 'icon': Icons.extension, 'color': Colors.orange[800]},
      {'title': 'AQ50', 'sub': '孤独症谱系(完整版)', 'icon': Icons.extension, 'color': Colors.orange[600]},
      {'title': 'AD8', 'sub': '早期痴呆', 'icon': Icons.hourglass_empty, 'color': Colors.brown},
      {'title': 'HAMD', 'sub': '汉密尔顿抑郁', 'icon': Icons.assignment_ind, 'color': const Color(0xFF1976D2)},
      {'title': 'HAMA', 'sub': '汉密尔顿焦虑', 'icon': Icons.warning_amber_rounded, 'color': const Color(0xFFFF7043)},
      {'title': 'DARS', 'sub': '快感缺失评定', 'icon': Icons.filter_hdr_rounded, 'color': const Color(0xFF6E665F)},
      {'title': 'PANAS', 'sub': '情感量表', 'icon': Icons.contrast, 'color': const Color(0xFFAB47BC)},
      {'title': 'QIDS-SR16', 'sub': '抑郁症状快速', 'icon': Icons.fact_check_outlined, 'color': const Color(0xFF5C6BC0)},
      {'title': 'S-AI', 'sub': '焦虑敏感问卷', 'icon': Icons.timer_outlined, 'color': const Color(0xFFEF5350)},
      {'title': 'BIS/BAS', 'sub': '行为抑制/激活', 'icon': Icons.compare_arrows_rounded, 'color': const Color(0xFF26A69A)},
    ];

    // 2. 任务数据
    final List<Map<String, dynamic>> taskItems = [
      {'title': '颜色密码', 'route': '/stroop_instruction_page', 'sub': '色词干扰', 'icon': Icons.palette, 'color': Colors.red[400]},
      {'title': '闪电定位器', 'route': '/dot_probe_instruction_page', 'sub': '注意偏向', 'icon': Icons.center_focus_strong, 'color': Colors.blue[600]},
      {'title': '记忆寻宝图', 'route': '/card_instruction_page', 'sub': '视觉显像', 'icon': Icons.grid_view, 'color': Colors.green[600]},
      {'title': '幸运挑战', 'route': '/igt_instruction_page', 'sub': '风险博弈', 'icon': Icons.casino, 'color': Colors.amber[700]},
      {'title': '信号守卫', 'route': '/gonogo_tutorial_view', 'sub': '抑制控制', 'icon': Icons.traffic, 'color': Colors.deepOrange},
      {'title': '时空回响', 'route': '/tutorial_view', 'sub': '工作记忆', 'icon': Icons.layers, 'color': Colors.indigo},
      {'title': '数字字母迷宫', 'route': '/tmt_instruction_page', 'sub': 'TMT执行功能', 'icon': Icons.gesture, 'color': Colors.blueGrey},
      {'title': '情绪识别', 'route': '/fert_instruction_page', 'sub': 'Ekman脸谱', 'icon': Icons.face, 'color': Colors.purple[300]},
      {'title': '秘密规则', 'route': '/wcst_instruction_page', 'sub': 'WCST卡片分类', 'icon': Icons.category, 'color': Colors.teal},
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
            children: scaleItems.map((item) => _buildItemTile(item, globalState, context: context)).toList(),
          ),

          const SizedBox(height: 40),
          _buildSectionHeader("认知任务 (Cognitive Tasks)", CupertinoIcons.game_controller),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: taskItems.map((item) => _buildItemTile(item, globalState, context: context)).toList(),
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

  Widget _buildItemTile(Map<String, dynamic> item, GlobalState globalState, {required BuildContext context}) {
    return GestureDetector(
      onTap: () async {
        // 处理临床量表的特殊导航
        String title = item['title'];
        if (title == 'AD8') {
          // 跳转到AD8早期痴呆量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AD8App()),
          );
          return;
        } else if (title == 'GAD-7') {
          // 跳转到GAD-7焦虑症筛查量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => GAD7App()),
          );
          return;
        } else if (title == 'PHQ-9') {
          // 跳转到PHQ-9抑郁症自评量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => PHQ9App()),
          );
          return;
        } else if (title == 'AQ10') {
          // 跳转到AQ10孤独症谱系评估(简版)
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AQ10App()),
          );
          return;
        } else if (title == 'AQ50') {
          // 跳转到AQ50孤独症谱系评估(完整版)
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AQ50App()),
          );
          return;
        } else if (title == 'MMSE') {
          // 跳转到MMSE精神状态检查量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => MMSEAssessmentPage()),
          );
          return;
        } else if (title == 'MoCA') {
          // 跳转到MoCA蒙特利尔评估量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => MoCAAssessmentPage()),
          );
          return;
        } else if (title == 'M-CHAT') {
          // 跳转到M-CHAT婴幼儿孤独症量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => MChatAssessmentPage()),
          );
          return;
        } else if (title == 'HAMD') {
          // 跳转到汉密尔顿抑郁量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => HAMDApp()),
          );
          return;
        } else if (title == 'HAMA') {
          // 跳转到汉密尔顿焦虑量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => HAMAApp()),
          );
          return;
        } else if (title == 'DARS') {
          // 跳转到快感缺失评定量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => DARSApp()),
          );
          return;
        } else if (title == 'PANAS') {
          // 跳转到情感量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => PANASApp()),
          );
          return;
        } else if (title == 'QIDS-SR16') {
          // 跳转到抑郁症状快速量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => QIDSSR16App()),
          );
          return;
        } else if (title == 'S-AI') {
          // 跳转到焦虑敏感问卷
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => SAIApp()),
          );
          return;
        } else if (title == 'BIS/BAS') {
          // 跳转到行为抑制/激活量表
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => BisBasApp()),
          );
          return;
        }

        if (item['route'] != null) {
          globalState.updateFromSetting(false);
          Map params = {};

          final globalDefaultParams = {
            'exportReport': true,
            'maxGameTimeSec': 100,
            'maxGameTrials': 20,
            'enableAutoProgression': true,
            'showInstructions': true,
          };
          final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
          switch(title){
            case "颜色密码":
              final defaultParams = {
                'startLevel': 1,
                "colorCount": 2,
                "conflictRate": 0.25
              };
              params = await globalState.loadGameParams('stroop', defaultParams);
              break;
            case "闪电定位器":
              final defaultParams = {
                'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
                'maxTrials': globalParams["maxGameTrials"] ?? 20,
                'adaptiveEnabled': globalParams["enableAutoProgression"] ?? true,
                'selectedLevel': 3,
                'stimDuration': 500,
                'responseWindow': 1500,
                'opacityVal': 0.6,
                'isDiscrTask': false,
              };
              params = await globalState.loadGameParams('dotprobe', defaultParams);
              break;
            case "记忆寻宝图":
              final defaultParams = {
                'currentLevels': [1, 1], // 默认难度等级[1,1]
              };
              params = await globalState.loadGameParams('card', defaultParams);
              break;
            case "幸运挑战":
              final defaultParams = {
                'maxDuration': 0, // 取消时间限制
                'maxTrials': 100, // 固定100题
                'useAdaptive': globalParams["enableAutoProgression"] ?? true,
                'selectedPresetIndex': 2, // Level 3
                'customClarity': 2.0,
              };

              params = await globalState.loadGameParams('igt', defaultParams);
              break;
            case "信号守卫":
              final defaultParams = {
                'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
                'maxTrials': globalParams["maxGameTrials"] ?? 20,
                'isAdaptive': globalParams["enableAutoProgression"] ?? true,
                'presetLevel': 1,
                'usePreset': true,
                'dimTime': 0.0,
                'dimInhibit': 0.0,
                'dimPercept': 0.0,
                'dimPredict': 0.0,
                "stimulusDurationLevel": 1,
                "stimulusDurationMs":2000,
                "goProportionLevel":1,
                "goProportion":0.5,
                "imageSimilarityLevel":1,
                "imageSimilarity":"high_contrast"
              };
              params = await globalState.loadGameParams('gonogo', defaultParams);
              break;
            case "时空回响":
              final defaultParams = {
                'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
                'maxTrials': globalParams["maxGameTrials"] ?? 20,
                'isAdaptive': globalParams["enableAutoProgression"] ?? true,
                'usePreset': true,
                'presetLevel': 1,
                'customNValue': 1.0,
                'customISI': 2000.0,
                'customLure': 0.0,
                'stimulusTypeIdx': 0,
              };

              params = await globalState.loadGameParams('nback', defaultParams);
              break;
            case "数字字母迷宫":
              final defaultParams = {
                'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
                'maxTrials': globalParams["maxGameTrials"] ?? 20,
                'adaptiveEnabled': globalParams["enableAutoProgression"] ?? true,
                'selectedLevel': 1,
              };

              params = await globalState.loadGameParams('tmt', defaultParams);
              break;
            case "情绪识别":
              final defaultParams = {
                'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
                'maxTrials': globalParams["maxGameTrials"] ?? 20,
                'isAdaptive': true,
                'startLevel': 3,
                'difficultyFactor': 0.5,
                'usePresetLevel': true,
              };

              params = await globalState.loadGameParams('fert', defaultParams);
              break;
            case "秘密规则":
              final defaultParams = {
                'maxDuration': globalParams["maxGameTimeSec"] ?? 120,
                'maxTrials': globalParams["maxGameTrials"] ?? 20,
                'isAdaptive': globalParams["enableAutoProgression"] ?? true,
              };

              params = await globalState.loadGameParams('wcst', defaultParams);
              break;
            default:
              ;
          }
          context.push(item['route'], extra: params);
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
            {'name': '拾光相册', 'time': '10 min', 'tag': '记忆配对', 'icon': Icons.photo_library},
            {'name': '打地鼠', 'time': '8 min', 'tag': '反应速度', 'icon': Icons.sports_esports},
            {'name': '拾光拼图', 'time': '12 min', 'tag': '空间认知', 'icon': Icons.image},
            {'name': '九宫寻序', 'time': '10 min', 'tag': '注意力', 'icon': Icons.grid_4x4},
            {'name': '数独', 'time': '15 min', 'tag': '逻辑推理', 'icon': Icons.grid_3x3},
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
                onTap: () {
                  // 检查是否是需要直接进入的游戏
                  if (task['name'] == '拾光相册' || 
                      task['name'] == '打地鼠' || 
                      task['name'] == '拾光拼图' || 
                      task['name'] == '九宫寻序' || 
                      task['name'] == '数独') {
                    // 从数字疗法进入，设置为非设置模式
                    globalState.updateFromSetting(false);
                    // 直接进入游戏
                    Navigator.push(
                      ctx,
                      MaterialPageRoute(builder: (context) {
                        switch(task['name']) {
                          case '拾光相册':
                            return const MatchPage();
                          case '打地鼠':
                            return const MolePage();
                          case '拾光拼图':
                            return const PuzzleGamePage();
                          case '九宫寻序':
                            return const SchulteGamePage();
                          case '数独':
                            return const SudokuGamePage();
                          default:
                            return Container();
                        }
                      })
                    );
                  } else {
                    // 其他任务仍然需要选择患者档案
                    onCheckPatient(() {});
                  }
                },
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
typedef ShowDeviceSelectionDialogCallback = void Function(String address);

class AdminPage extends StatefulWidget {
  const AdminPage({super.key, this.currentPlayer, required this.onPatientChanged});
  final Patient? currentPlayer;
  final Function(Patient?) onPatientChanged;

  @override
  State<AdminPage> createState() => _AdminPageState();
}
class _AdminPageState extends State<AdminPage> with SingleTickerProviderStateMixin{

  late AnimationController _controller;
  late Animation<double>  _animation;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    initCommonParams();

    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    _animation = Tween<double>(begin: 0, end: 1).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  initDialog(String? address) async {
    await showDeviceSelectionDialog(
      context: context,
      devices: globalState.devicesList,
      address: address,
      onPressed: (String addressId) async {
          if (addressId.isNotEmpty) {
            if ((globalState.devicesList.any((element) => element.address == addressId))) {
              if (address != null) {
                if (address == addressId) { //选择相同设备，未连接，则连接
                  DeviceInfo deviceInfo = globalState.devicesList.where((element) => element.address == addressId).first;
                  if (!deviceInfo.isConnecting) {
                    List<String> connectDevices = [deviceInfo.address];
                    Future.delayed(const Duration(seconds: 1), () {
                      connect(connectDevices, globalState);
                    });
                  }
                } else {//选择不同设备，断开之前的设备，在连接
                  DeviceInfo deviceInfoBefore = globalState.devicesList.where((element) => element.address == address).first;
                  if (deviceInfoBefore.isConnecting) {
                    await disconnect([deviceInfoBefore.address]);
                  }

                  DeviceInfo deviceInfoNext = globalState.devicesList.where((element) => element.address == addressId).first;
                  saveDeviceId(deviceInfoNext.address);
                  if (!deviceInfoNext.isConnecting) {
                    Future.delayed(const Duration(seconds: 1), () {
                      connect([deviceInfoNext.address], globalState);
                    });
                  }

                }
              } else {
                DeviceInfo deviceInfo = globalState.devicesList.where((element) => element.address == addressId).first;
                saveDeviceId(deviceInfo.address);
                List<String> connectDevices = [deviceInfo.address];
                if (connectDevices.isNotEmpty) {
                  Future.delayed(const Duration(seconds: 1), () {
                    connect(connectDevices, globalState);
                  });
                }
              }
            }
          }
      },
    );
  }

  Future<void> showDeviceSelectionDialog({
    required BuildContext context,
    required List<DeviceInfo> devices,
    String? address,
    ShowDeviceSelectionDialogCallback? onPressed,
    VoidCallback? onCancel,
  }) {
    return showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('选择设备', style: TextStyle(fontSize: 16)),
        message: SizedBox(
          height: devices.length > 6 ? 300 : devices.length * 50, // 最大高度300，超出可滚动
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: devices.length,
            itemBuilder: (context, index) {
              final device = devices[index];
              return CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context);
                  if (onPressed != null) onPressed(device.address);
                },
                child: Row(
                  children: [
                    Expanded(child: Center(
                      child: Text(device.name),
                    )),
                    Container(
                      width: 25,
                      height: 25,
                      decoration: BoxDecoration(
                          color: (address != null && address == device.address) ? AppColors.primaryBlue : Colors.white,
                          borderRadius: BorderRadius.circular(12.5), // 圆角
                          border: Border.all(color: AppColors.primaryBlue, width: 2)
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            if (onCancel != null) onCancel();
          },
          child: const Text('取消'),
        ),
      ),
    );
  }

  Future scan() async {
    if (Platform.isAndroid) {
      bool locationStatus = await RequestPermission(context, {
        'name': '定位',
        'commonPermission': Permission.location,
      }).request();
      bool bluetoothStatus = await RequestPermission(context, {
        'name': '蓝牙',
        'iosPermission': Permission.bluetooth,
        'androidPermissionGroup': [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
          Permission.bluetoothAdvertise
        ],
      }).request();
      if (!bluetoothStatus || !locationStatus) return;
      if (!await EPStudioSdkFlutter.instance.blueIsOpen()) {
        EasyLoading.showError('请开启蓝牙');
        return;
      }
      globalState.startScanDevices();
    } else if (Platform.isIOS) {
      // globalState.updateScreenWidth(MediaQuery.of(context).size.width);
      bool bluetoothStatus = await RequestPermission(context, {
        'name': '蓝牙',
        'iosPermission': Permission.bluetooth,
        'androidPermissionGroup': [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
          Permission.bluetoothAdvertise
        ],
      }).request();
      if (!bluetoothStatus) return;
      if (!await EPStudioSdkFlutter.instance.blueIsOpen()) {
        EasyLoading.showError('请开启蓝牙');
        return;
      }
      globalState.startScanDevices();
    } else {
      //不做操作
    }
  }

  Future connect(List<String> deviceIds, GlobalState globalState) async {
    // EasyLoading.show(status: "设备连接中...");
    var result = await EPStudioSdkFlutter.instance.connect(deviceIds);//连接设备
    if (result != null) {
      print("result 连接设备 : ${result}");

      Future.delayed(const Duration(seconds: 1), () async {
        if (globalState.devicesList.isNotEmpty) {
          for(var deviceInfo in globalState.devicesList) {
            if (deviceInfo.address == deviceIds.first && deviceInfo.supportCollect && deviceInfo.isConnecting) {
              await EPStudioSdkFlutter.instance.startCollect(deviceIds);
              print("开启采集成功");
            }

            if (deviceInfo.address == deviceIds.first && deviceInfo.supportGyro && deviceInfo.isConnecting) {
              await EPStudioSdkFlutter.instance.startGyroscope(deviceIds.first);
              print("开启陀螺仪");
            }
            // if (EasyLoading.isShow) {
            //   EasyLoading.dismiss();
            // }
          }
        } else {
          // if (EasyLoading.isShow) {
          //   EasyLoading.dismiss();
          // }
        }
      });
    } else {
      // if (EasyLoading.isShow) {
      //   EasyLoading.dismiss();
      // }
    }
  }

  Future disconnect(List<String> deviceIds) async {
    // EasyLoading.show(status: "设备断开中...");
    var result = await EPStudioSdkFlutter.instance.disconnect(deviceIds);
    if (result != null ) {
      setState(() {
      });
      // Future.delayed(const Duration(milliseconds: 1000), () {
      //   EasyLoading.dismiss();
      // });
      print("result 断开设备 : ${result}");
    }
  }

  //初始化存储设备ID
  Future<void> initCommonParams() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    if (params['deviceId'] != '') {//存储设备
      if (globalState.devicesList.isNotEmpty && (globalState.devicesList.any((element) => (element.address == params['deviceId'] && element.isConnecting)))) {
        setState(() {
        });
      } else {
        Future.wait([scan()]).then((result) {
          Future.delayed(Duration(milliseconds: globalState.scanTime + 100), () {
            if (globalState.devicesList.isNotEmpty) {
              if ((globalState.devicesList.any((element) => element.address == params['deviceId']))) {//扫描到
                DeviceInfo deviceInfo = globalState.devicesList.where((element) => element.address == params['deviceId']).first;
                List<String> connectDevices = [deviceInfo.address];
                if (connectDevices.isNotEmpty) {
                  Future.delayed(const Duration(seconds: 1), () {
                    connect(connectDevices, globalState);
                  });
                }
              } else { //未扫描到
                initDialog(params['deviceId']);
              }
            }
          });
        });
      }
    } else {
      Future.wait([scan()]).then((result) {
        Future.delayed(Duration(milliseconds: globalState.scanTime + 50), () {
          initDialog(null);
        });
      });
    }
  }

  saveDeviceId(String address) {
    final defaultParams = {
      'deviceId': address,
    };
    globalState.saveGameParams('common_params_deviceId', defaultParams);
  }

  Future<Map> initCommonParamsDeviceId() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    return params;
  }

  @override
  Widget build(BuildContext context) {

    List <DeviceInfo> deviceList = context.select((GlobalState globalState) => globalState.devicesList);

    DeviceInfo? deviceInfo;
    if (deviceList.isNotEmpty) {
      deviceInfo = deviceList.where((element) => element.isConnecting).firstOrNull;
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 40),
      children: [
        // 设备状态卡片
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          child: Container(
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
                  child: Icon((deviceInfo != null && deviceInfo.isConnecting) ? Icons.bluetooth_connected : Icons.bluetooth_disabled, color: (deviceInfo != null && deviceInfo.isConnecting) ? Colors.lightBlueAccent : Colors.grey),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Muse EEG Headband (${(deviceInfo != null && deviceInfo.rssi != null) ? deviceInfo.name : ""})", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                    const SizedBox(height: 4),
                    Text("Signal: ${(deviceInfo != null && deviceInfo.rssi != null) ? deviceInfo.rssi : ""}${(deviceInfo != null && deviceInfo.rssi != null) ? "dBm" : ""} • Battery: ${(deviceInfo != null && deviceInfo.batteryLevel != null) ? deviceInfo.batteryLevel : ""}%", style: const TextStyle(color: Colors.greenAccent, fontSize: 12)),
                  ],
                ),
                const Spacer(),
                (deviceInfo != null) ? Container() : GestureDetector(
                  onTap: () {
                    initCommonParams();
                  },
                  child: RotationTransition(
                    turns: _animation,
                    child: const Icon(Icons.refresh, color: Colors.lightBlueAccent),
                  ),
                ),
                const SizedBox(width: 4,),
                GestureDetector(
                  onTap: () async {
                    print("deviceInfo : ${deviceList}");
                    if (deviceInfo != null && deviceInfo.isConnecting) {
                      disconnect([deviceInfo.address]);
                    } else {
                      if (deviceList.isNotEmpty) {
                        Map params = await initCommonParamsDeviceId();
                        if (params["deviceId"] != '' && deviceList.any((element) => element.address == params["deviceId"])) {
                          connect([params["deviceId"]], globalState);
                        }
                      } else {
                        Future.wait([scan()]).then((result) {
                          Future.delayed(Duration(milliseconds: globalState.scanTime + 100), () async {
                            if (globalState.devicesList.isNotEmpty) {
                              Map params = await initCommonParamsDeviceId();
                              if (params["deviceId"] != '' && deviceList.any((element) => element.address == params["deviceId"])) {
                                List<String> connectDevices = [params["deviceId"]];
                                if (connectDevices.isNotEmpty) {
                                  Future.delayed(const Duration(seconds: 1), () {
                                    connect(connectDevices, globalState);
                                  });
                                }
                              }
                            }
                          });
                        });
                      }
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(border: Border.all(color: Colors.white24), borderRadius: BorderRadius.circular(20)),
                    child: Text(deviceInfo != null && deviceInfo.isConnecting ? "DISCONNECTED" : "CONNECTED", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                )
              ],
            ),
          ),
          onTap: () async {
            initDialog(deviceInfo?.address);
          },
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
                  value: widget.currentPlayer?.name ?? "None Selected",
                  isFirst: true,
                  context: context
              ),
              Padding(padding: const EdgeInsets.only(left: 56), child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(
                  icon: CupertinoIcons.waveform,
                  title: "Severity Index",
                  value: widget.currentPlayer != null ? "Level ${widget.currentPlayer!.severityRating}" : "-",
                  context: context
              ),
              Padding(padding: const EdgeInsets.only(left: 56), child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(
                  icon: CupertinoIcons.settings,
                  title: "Task Settings",
                  value: widget.currentPlayer != null ? "Level ${widget.currentPlayer!.severityRating}" : "-",
                  context: context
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
              _buildSettingItem(icon: CupertinoIcons.doc_chart, title: "Export to CSV", isFirst: true, context: context),
              Padding(padding: const EdgeInsets.only(left: 56), child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(icon: CupertinoIcons.share, title: "Share Report", context: context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required BuildContext context,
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
      onTap: (){
        if (title == "Task Settings") {
          context.push("/task_settings");
        }
      },
    );
  }
}

// class AdminPage extends StatelessWidget {
//   final Patient? currentPlayer;
//   final Function(Patient?) onPatientChanged;
//
//   const AdminPage({super.key, required this.currentPlayer, required this.onPatientChanged});
//
//   @override
//   Widget build(BuildContext context) {
//     return ListView(
//       physics: const BouncingScrollPhysics(),
//       padding: const EdgeInsets.symmetric(horizontal: 40),
//       children: [
//         // 设备状态卡片
//         Container(
//           padding: const EdgeInsets.all(24),
//           decoration: BoxDecoration(
//               color: const Color(0xFF2D3748), // Dark gunmetal
//               borderRadius: BorderRadius.circular(16),
//               boxShadow: [BoxShadow(color: const Color(0xFF2D3748).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))]
//           ),
//           child: Row(
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(10),
//                 decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
//                 child: const Icon(Icons.bluetooth_connected, color: Colors.lightBlueAccent),
//               ),
//               const SizedBox(width: 16),
//               const Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text("Muse EEG Headband", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
//                   SizedBox(height: 4),
//                   Text("Signal: Excellent • Battery: 82%", style: TextStyle(color: Colors.greenAccent, fontSize: 12)),
//                 ],
//               ),
//               const Spacer(),
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                 decoration: BoxDecoration(border: Border.all(color: Colors.white24), borderRadius: BorderRadius.circular(20)),
//                 child: const Text("CONNECTED", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
//               )
//             ],
//           ),
//         ),
//
//         const SizedBox(height: 40),
//         const Text("SESSION DATA", style: TextStyle(color: AppColors.textSub, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.5)),
//         const SizedBox(height: 12),
//
//         Container(
//           decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.withOpacity(0.1))),
//           child: Column(
//             children: [
//               _buildSettingItem(
//                   icon: CupertinoIcons.person_crop_circle,
//                   title: "Active Patient",
//                   value: currentPlayer?.name ?? "None Selected",
//                   isFirst: true,
//                 context: context
//               ),
//               Padding(padding: const EdgeInsets.only(left: 56), child: Divider(height: 1, color: Colors.grey[100])),
//               _buildSettingItem(
//                   icon: CupertinoIcons.waveform,
//                   title: "Severity Index",
//                   value: currentPlayer != null ? "Level ${currentPlayer!.severityRating}" : "-",
//                   context: context
//               ),
//               Padding(padding: const EdgeInsets.only(left: 56), child: Divider(height: 1, color: Colors.grey[100])),
//               _buildSettingItem(
//                   icon: CupertinoIcons.settings,
//                   title: "Task Settings",
//                   value: currentPlayer != null ? "Level ${currentPlayer!.severityRating}" : "-",
//                   context: context
//               ),
//             ],
//           ),
//         ),
//
//         const SizedBox(height: 32),
//         const Text("DATA EXPORT", style: TextStyle(color: AppColors.textSub, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.5)),
//         const SizedBox(height: 12),
//
//         Container(
//           decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.withOpacity(0.1))),
//           child: Column(
//             children: [
//               _buildSettingItem(icon: CupertinoIcons.doc_chart, title: "Export to CSV", isFirst: true, context: context),
//               Padding(padding: const EdgeInsets.only(left: 56), child: Divider(height: 1, color: Colors.grey[100])),
//               _buildSettingItem(icon: CupertinoIcons.share, title: "Share Report", context: context),
//             ],
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildSettingItem({
//     required IconData icon,
//     required String title,
//     required BuildContext context,
//     String? value,
//     bool isFirst = false
//   }) {
//     return ListTile(
//       contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
//       leading: Icon(icon, color: AppColors.textMain, size: 22),
//       title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: AppColors.textMain)),
//       trailing: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           if (value != null) Text(value, style: const TextStyle(color: AppColors.textSub, fontSize: 15)),
//           const SizedBox(width: 8),
//           const Icon(CupertinoIcons.chevron_forward, size: 14, color: Colors.grey),
//         ],
//       ),
//       onTap: (){
//         if (title == "Task Settings") {
//           context.push("/task_settings");
//         }
//       },
//     );
//   }
// }
