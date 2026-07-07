import 'dart:async';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'Pages/ClinicalScale/scale_page.dart';
import 'Pages/ComboAssessment/combo_assessment_page.dart';
import 'Pages/config.dart';
import 'Pages/patient/patient.dart';
import 'Pages/bluetooth_page.dart';
import 'Routers/router.dart'; // 引入iOS风格组件库

import 'States/global_state.dart';

// 导入游戏页面
import 'Pages/match.dart';
import 'Pages/mole.dart';
import 'Pages/mot_game.dart';
import 'Pages/stroop_game.dart';
import 'Pages/puzzle.dart';
import 'Pages/schulte.dart';
import 'Pages/sudou.dart';

// ================= Mock 事件类定义 =================
/// Mock 数据事件类，模拟 SDK 的 EPStudioDataEvent
class MockDataEvent {
  final DataType dataType;
  final dynamic data;

  MockDataEvent({
    required this.dataType,
    required this.data,
  });
}

/// Mock 消息事件类，模拟 SDK 的 EPStudioMsgEvent
class MockMsgEvent {
  final MessageType type;
  final dynamic msg;

  MockMsgEvent({
    required this.type,
    required this.msg,
  });
}

final GlobalState globalState = GlobalState.getInstance();

// 1. 量表数据
final List<Map<String, dynamic>> scaleItems = [
  {'code': 'phq_9', 'title': 'PHQ-9', 'sub': '抑郁症自评', 'icon': Icons.assignment, 'color': Colors.indigo},
  {'code': 'gad_7', 'title': 'GAD-7', 'sub': '焦虑症筛查', 'icon': Icons.waves, 'color': Colors.blueGrey},
  {'code': 'mmse', 'title': 'MMSE', 'sub': '精神状态检查', 'icon': Icons.psychology, 'color': Colors.teal},
  {'code': 'moca', 'title': 'MoCA', 'sub': '蒙特利尔评估', 'icon': Icons.menu_book, 'color': Colors.deepPurple},
  {'code': 'm_chat', 'title': 'M-CHAT', 'sub': '婴幼儿孤独症', 'icon': Icons.child_friendly, 'color': Colors.pink[300]},
  {'code': 'aq10', 'title': 'AQ10', 'sub': '孤独症谱系(简版)', 'icon': Icons.extension, 'color': Colors.orange[800]},
  {'code': 'aq50', 'title': 'AQ50', 'sub': '孤独症谱系(完整版)', 'icon': Icons.extension, 'color': Colors.orange[600]},
  {'code': 'ad8', 'title': 'AD8', 'sub': '早期痴呆', 'icon': Icons.hourglass_empty, 'color': Colors.brown},
  {'code': 'hamd', 'title': 'HAMD', 'sub': '汉密尔顿抑郁', 'icon': Icons.assignment_ind, 'color': const Color(0xFF1976D2)},
  {'code': 'hama', 'title': 'HAMA', 'sub': '汉密尔顿焦虑', 'icon': Icons.warning_amber_rounded, 'color': const Color(0xFFFF7043)},
  {'code': 'dars', 'title': 'DARS', 'sub': '快感缺失评定', 'icon': Icons.filter_hdr_rounded, 'color': const Color(0xFF6E665F)},
  {'code': 'panas', 'title': 'PANAS', 'sub': '情感量表', 'icon': Icons.contrast, 'color': const Color(0xFFAB47BC)},
  {'code': 'qids_sr16', 'title': 'QIDS-SR16', 'sub': '抑郁症状快速', 'icon': Icons.fact_check_outlined, 'color': const Color(0xFF5C6BC0)},
  {'code': 's_ai', 'title': 'S-AI', 'sub': '焦虑敏感问卷', 'icon': Icons.timer_outlined, 'color': const Color(0xFFEF5350)},
  {'code': 'bis_bas', 'title': 'BIS/BAS', 'sub': '行为抑制激活', 'icon': Icons.compare_arrows_rounded, 'color': const Color(0xFF26A69A)},
];

// 2. 任务数据
final List<Map<String, dynamic>> taskItems = [
  {'title': 'Stroop 色词干扰', 'route': '/stroop_configuration_view', 'sub': '抑制控制 · 前额ERP', 'time': 8, 'icon': Icons.palette, 'color': Colors.red[400]},
  {'title': 'Go/No-Go 快速刹车', 'route': '/gonogo_configuration_view', 'sub': '反应抑制', 'time': 6, 'icon': Icons.traffic, 'color': Colors.deepOrange},
  {'title': '停止信号 (SST)', 'route': '/sst_configuration_view', 'sub': '冲动控制 · SSRT', 'time': 8, 'icon': Icons.stop_circle, 'color': Colors.red},
  {'title': 'Flanker 干扰排除', 'route': '/flanker_configuration_view', 'sub': '冲突监控 · 前额ERP', 'time': 8, 'icon': Icons.compare_arrows, 'color': Colors.blue[800]},
  {'title': 'WCST 规则解码', 'route': '/wcst_configuration_view', 'sub': '认知灵活性', 'time': 10, 'icon': Icons.category, 'color': Colors.teal},
  {'title': 'N-back 工作记忆', 'route': '/nback_configuration_view', 'sub': '负荷梯度 · 前额ERP', 'time': 10, 'icon': Icons.layers, 'color': Colors.indigo},
  {'title': 'SWM 空间寻宝', 'route': '/swm_configuration_view', 'sub': '空间工作记忆', 'time': 8, 'icon': Icons.grid_on, 'color': Colors.lightGreen[800]},
  {'title': 'PAL 记忆翻牌', 'route': '/pal_configuration_view', 'sub': '联结学习', 'time': 12, 'icon': Icons.grid_view, 'color': Colors.green[700]},
  {'title': 'DMS 图形记忆', 'route': '/dms_configuration_view', 'sub': '延迟匹配', 'time': 8, 'icon': Icons.photo_size_select_large, 'color': Colors.purple[400]},
  {'title': 'RVP 数字哨兵', 'route': '/rvp_configuration_view', 'sub': '持续注意 · 前额ERP', 'time': 8, 'icon': Icons.speed, 'color': Colors.cyan[700]},
  {'title': 'MOT 多目标追踪', 'route': '/mot_configuration_view', 'sub': '动态注意·非运动筛查', 'time': 12, 'icon': Icons.blur_circular, 'color': Colors.indigo[400]},
  {'title': '点探测 Dot-Probe', 'route': '/dot_probe_configuration_view', 'sub': '注意偏向', 'time': 6, 'icon': Icons.center_focus_strong, 'color': Colors.blue[600]},
  {'title': 'TMT 连线任务', 'route': '/tmt_configuration_view', 'sub': '执行功能 / 切换', 'time': 6, 'icon': Icons.gesture, 'color': Colors.blueGrey},
  {'title': 'IGT 爱荷华赌博', 'route': '/igt_configuration_view', 'sub': '风险决策', 'time': 8, 'icon': Icons.casino, 'color': Colors.amber[700]},
  {'title': 'CGT 剑桥赌博', 'route': '/cgt_configuration_view', 'sub': '奖赏决策', 'time': 6, 'icon': Icons.attach_money, 'color': Colors.orange[800]},
  {'title': 'RT 反应时间', 'route': '/rt_configuration_view', 'sub': '警觉 / 基线校准', 'time': 4, 'icon': Icons.timer, 'color': Colors.grey[700]},
  {'title': 'Motor 运动筛查', 'route': '/motor_configuration_view', 'sub': 'CANTAB 感觉运动基线', 'time': 4, 'icon': Icons.touch_app, 'color': Colors.brown},
  {'title': 'SOC 计划任务', 'route': '/soc_configuration_view', 'sub': '汉诺塔式 · 计划能力', 'time': 8, 'icon': Icons.extension, 'color': Colors.pink[400]},
  {'title': 'Raven 瑞文矩阵', 'route': '/raven_configuration_view', 'sub': '流体推理', 'time': 10, 'icon': Icons.apps, 'color': Colors.deepPurple},
  {'title': '恐惧图片', 'route': '/fear_image', 'sub': '踝/膝关节恐惧 · 被动浏览', 'time': 5, 'icon': Icons.image_outlined, 'color': Colors.teal},
  {'title': '闭眼静息', 'route': '/eeg_eyes_closed_view', 'sub': '闭眼 10s · 静息基线', 'time': 1, 'icon': Icons.visibility_off, 'color': Colors.blueGrey},
  {'title': '睁眼静息', 'route': '/eeg_eyes_open_view', 'sub': '中央注视 · 眨眼', 'time': 1, 'icon': Icons.remove_red_eye, 'color': Colors.lightBlue},
  {'title': '四角眼动', 'route': '/eeg_corner_saccade_view', 'sub': '顺时针注视 · 眼电', 'time': 1, 'icon': Icons.open_in_full, 'color': Colors.indigo},
];

// 获取所有临床量表的显示标签列表
List<String> getAllScaleLabels() {
  return scaleItems.map((item) => "${item['title']} (${item['sub']})").toList();
}

/// 临时绕过 SSL 证书验证（仅供测试，正式版须续签服务器证书后删除）
class _BypassCertHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (cert, host, port) => true;
  }
}

Future<void> main() async {
  // 临时绕过过期的服务器 SSL 证书，待服务器续签后删除此行
  HttpOverrides.global = _BypassCertHttpOverrides();

  WidgetsFlutterBinding.ensureInitialized();

  print('🔥 [Main] ===== 应用启动 =====');

  await EPStudioCtl.instance.initLogger(saveLog: true, color: true, level: Level.verbose);
  await EPStudioCtl.instance.init();
  print('✅ [Main] EPStudioCtl 初始化完成');

  final logger = SDKLogger.instance;

  // 登录，最多重试 3 次（冷启动时 Supabase Auth 可能还未就绪）
  const int _maxLoginRetries = 3;
  const Duration _loginRetryDelay = Duration(seconds: 2);
  bool _loginSuccess = false;
  for (int attempt = 1; attempt <= _maxLoginRetries; attempt++) {
    final user = await UserCtl.instance.login("admin", "123456");
    await EPStudioCtl.instance.operationCtl.initData(timeout: 10);
    await EPStudioCtl.instance.supabaseCtl.init([SceneName.GENERAL]);

    if (user.result) {
      print('✅ [Main] 用户登录成功 (第 $attempt 次): ${user.data}');
      logger.i("登陆成功: $user");
      _loginSuccess = true;
      break;
    }
    print('⚠️ [Main] 登录失败 (第 $attempt/$_maxLoginRetries 次): ${user}');
    if (attempt < _maxLoginRetries) {
      await Future.delayed(_loginRetryDelay);
    }
  }
  if (!_loginSuccess) {
    print('❌ [Main] 登录最终失败，将以未登录状态启动，患者数据不可用');
    logger.e("登陆失败，已重试 $_maxLoginRetries 次");
  }

  var color = false;
  assert((){
    color = true;
    return true;
  }());
  await EPStudioSdkFlutter.instance.init();
  print('✅ [Main] EPStudioSdkFlutter 初始化完成');
  print('🔥 [Main] ===== 应用启动完成，进入主界面 =====');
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
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    // 初始化 Mock Mode 状态
    globalState.initMockMode();

    // 根据是否启用 Mock Mode 选择数据源
    _setupDataStreams();

    // 监听 GlobalState 变化，当 Mock Mode 切换时重新设置数据流
    globalState.addListener(_onGlobalStateChanged);
  }

  void _onGlobalStateChanged() {
    // 当 Mock Mode 状态变化时，重新设置数据流
    _setupDataStreams();
  }

  void _setupDataStreams() {
    // 取消之前的订阅
    dataStream?.cancel();
    msgStream?.cancel();

    if (globalState.isMockMode) {
      // 使用 Mock 数据流
      dataStream = globalState.mockDataStream?.listen((event) {
        if (event is MockDataEvent && event.dataType == DataType.EP) {
          var data = event.data as List<EPData>;
          globalState.updateDataList(data);
        }
      });

      msgStream = globalState.mockMsgStream?.listen((event) {
        if (event is MockMsgEvent) {
          if (event.type == MessageType.DEVICE) {
            var list = event.msg as List<DeviceInfo>;
            globalState.updateDevicesList(list);
          } else if (event.type == MessageType.GLOBAL_INFO) {
            GlobalInfo msg = event.msg;
            globalState.updateGlobalInfo = msg;
          }
        }
      });
    } else {
      // 使用真实的 SDK 数据流
      dataStream = EPStudioSdkFlutter.instance.dataStream.listen((event) {
        if (event.dataType == DataType.EP) {
          var data = event.data as List<EPData>;
          globalState.updateDataList(data);
        }
      });

      msgStream = EPStudioSdkFlutter.instance.msgStream.listen((event) {
        if (event.type == MessageType.DEVICE) {
          var list = event.msg as List<DeviceInfo>;
          globalState.updateDevicesList(list);
        } else if (event.type == MessageType.GLOBAL_INFO) {
          GlobalInfo msg = event.msg;
          globalState.updateGlobalInfo = msg;
        }
      });
    }
  }

  @override
  void dispose() async {
    dataStream?.cancel();
    msgStream?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    globalState.removeListener(_onGlobalStateChanged);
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

  @override
  void initState() {
    super.initState();
    // 进入主界面时查询患者列表
    _fetchPatientList();
    initApplicationScene();
  }

  initApplicationScene() async{
    await EPStudioCtl.instance.supabaseCtl.init([SceneName.EEG]);
  }

  // 查询患者列表
  void _fetchPatientList() async {
    // 调用与 patient.dart 中相同的逻辑获取患者列表
    SupabaseGuineapigVO supabaseGuineapigVO = SupabaseGuineapigVO();
    var currentResult = await UserCtl.instance.currentUser();
    final String teamId = (currentResult != null && currentResult.result == true && currentResult.data != null)
        ? (currentResult.data as UserVO).teamId
        : "";
    if (teamId.isEmpty) return;

    var res = await EPStudioCtl.instance.supabaseCtl.dbListModel(
      supabaseGuineapigVO,
      (data) => SupabaseGuineapigVO.fromJson(data),
      filter: (f) => f
          .eq("team_id", teamId)
          .eq("delete_flag", 0)
          .order("update_time", ascending: false),
      column: "id,team_id,name,creator_id,gender,age,remark,meta_data"
    );

    if (res.result) {
      var configSchemeList = res.data;
      if (configSchemeList != null && configSchemeList.isNotEmpty) {
        var source = configSchemeList.asMap().map((key, value) => MapEntry(value.id!, value.toGuineaPig()));
        GlobalStates.instance.guineaPig.addAll(source);
      }
    }
  }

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
      const BluetoothPage(),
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
    // 从 GlobalStates 获取患者列表
    var guineaPigMap = GlobalStates.instance.guineaPig;
    List<dynamic> patients = guineaPigMap.values.toList();

    // 临时变量存储选中的患者
    Patient? selectedPatient = _currentPatient;

    // 保存外部的 setState 引用
    final mainSetState = setState;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('选择当前患者档案'),
              content: Container(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: '搜索患者姓名...',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView.builder(
                        itemCount: patients.length,
                        padding: EdgeInsets.zero,
                        itemBuilder: (context, index) {
                          var patient = patients[index];
                          // 性别映射：云端 varchar 兼容 MALE/FEMALE/M/F
                          String gender = patient.gender ?? '';
                          if (gender.toUpperCase() == 'MALE' || gender.toUpperCase() == 'M') {
                            gender = '男';
                          } else if (gender.toUpperCase() == 'FEMALE' || gender.toUpperCase() == 'F') {
                            gender = '女';
                          }

                          bool isSelected = selectedPatient?.id == patient.id;

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedPatient = Patient(
                                  id: patient.id,
                                  name: patient.name,
                                  info: '${gender} ${patient.age}岁',
                                  severityRating: 0,
                                );
                              });
                            },
                            child: Container(
                              margin: EdgeInsets.zero,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: isSelected ? Colors.blue : Colors.grey,
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                color: isSelected ? Colors.blue.withOpacity(0.1) : Colors.transparent,
                              ),
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: isSelected,
                                    onChanged: (value) {
                                      if (value == true) {
                                        setState(() {
                                          selectedPatient = Patient(
                                            id: patient.id,
                                            name: patient.name,
                                            info: '${gender} ${patient.age}岁',
                                            severityRating: 0,
                                          );
                                        });
                                      } else {
                                        setState(() {
                                          selectedPatient = null;
                                        });
                                      }
                                    },
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(patient.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                                        Text('ID: ${patient.id}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                      ],
                                    ),
                                  ),
                                  Text('${gender} ${patient.age}岁'),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                  },
                  child: const Text('取消'),
                ),
                TextButton(
                  onPressed: () async {
                    // 点击确定后，更新当前患者
                    if (selectedPatient != null) {
                      await GuineaPigCtl.instance.setCurrentGuineaPigCache(selectedPatient!.id);
                      // 使用外部的 setState
                      mainSetState(() {
                        _currentPatient = selectedPatient;
                      });
                    } else {
                      await GuineaPigCtl.instance.setCurrentGuineaPigCache(null);
                    }
                    Navigator.pop(ctx);
                  },
                  child: const Text('确定'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentPages = _getCurrentPages();
    final pageTitles = ['评估中心', '数字疗法', '系统设置', '患者管理', '蓝牙监测'];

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
                _buildNavItem(4, CupertinoIcons.waveform_path_ecg, CupertinoIcons.waveform_path_ecg),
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
class AssessmentPage extends StatefulWidget {
  final Function(VoidCallback) onCheckPatient;
  const AssessmentPage({super.key, required this.onCheckPatient});

  @override
  State<AssessmentPage> createState() => _AssessmentPageState();
}

class _AssessmentPageState extends State<AssessmentPage> {
  List<ComboSetupData> _comboTests = []; // 评估方案数据

  @override
  void initState() {
    super.initState();
    _loadComboProtocols();
  }

  // 加载评估方案配置
  Future<void> _loadComboProtocols() async {
    // 创建带有默认值的评估方案
    _comboTests = generateComboTests();

    // 加载保存的配置（如果存在，会覆盖默认值）
    for (var combo in _comboTests) {
      await combo.loadConfig();
    }

    if (mounted) {
      setState(() {});
    }
  }

  // 根据游戏ID获取游戏名称
  String _getGameTitle(int gameId) {
    // 从 taskItems 中查找游戏名称
    for (var item in taskItems) {
      // 注意：这里需要找到游戏ID和taskItems的对应关系
      // 暂时使用index作为ID
      if (taskItems.indexOf(item) == gameId) {
        return item['title'] as String;
      }
    }
    return '未知游戏';
  }

  // 处理量表名称，省略括号内的内容
  String _simplifyScaleName(String scaleName) {
    // 使用正则表达式去除括号及括号内的内容
    // 例如："PHQ-9 (抑郁症自评)" -> "PHQ-9"
    return scaleName.replaceAll(RegExp(r'\s*\([^)]*\)'), '');
  }

  @override
  Widget build(BuildContext context) {

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 40, right: 40, bottom: 64),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("综合评估", CupertinoIcons.text_badge_star),
          SizedBox(
            height: 130,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: _comboTests.map((combo) {
                // 获取选中的量表数量和名称
                int scaleCount = combo.selectedScales.length;
                List<String> scaleNames = combo.selectedScales.map((scale) => _simplifyScaleName(scale)).toList();

                // 获取选中的游戏数量和名称
                int gameCount = combo.selectedGameIds.values.where((selected) => selected).length;
                List<String> gameNames = [];
                combo.selectedGameIds.forEach((gameId, isSelected) {
                  if (isSelected) {
                    gameNames.add(_getGameTitle(gameId));
                  }
                });

                // 生成副标题
                String subtitle;
                int totalCount = scaleCount + gameCount;

                if (totalCount == 0) {
                  subtitle = "未选择量表和游戏";
                } else if (totalCount <= 4) {
                  // 总数不超过4个，全部显示具体名称
                  List<String> selectedItems = [];
                  selectedItems.addAll(scaleNames);
                  selectedItems.addAll(gameNames);
                  subtitle = selectedItems.join(" + ");
                } else {
                  // 总数超过4个，显示数量统计
                  subtitle = "${scaleCount}个量表，${gameCount}个游戏";
                }

                // 计算是否有设备连接和患者选择
                bool hasDevice = globalState.devicesList.any((device) => device.isConnecting);
                var patientRes = GuineaPigCtl.instance.getCurrentGuineaPig();
                bool hasPatient = patientRes.data != null;
                bool hasSelection = totalCount > 0;
                bool canEnter = hasDevice && hasPatient && hasSelection;

                return _buildProtocolCard(
                  combo,
                  subtitle,
                      () {
                    if (canEnter) {
                      // 导航到组合评估详细页面
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ComboAssessmentPage(comboData: combo),
                        ),
                      );
                    } else {
                      // 显示提示
                      String message = '';
                      if (!hasDevice) message = '请先连接设备';
                      else if (!hasPatient) message = '请先选择患者';
                      else if (!hasSelection) message = '请至少选择一个量表或游戏';
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
                      );
                    }
                  },
                  // isDisabled: isDisabled,
                );
              }).toList(),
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

  Widget _buildDebugTile(
    BuildContext context, {
    required String title,
    required String sub,
    required IconData icon,
    required Color color,
    required String route,
  }) {
    return GestureDetector(
      onTap: () => context.push(route),
      child: Container(
        width: 150,
        height: 100,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: color.withOpacity(0.8)),
            const Spacer(),
            Text(title,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
                maxLines: 1),
            Text(sub,
                style: TextStyle(fontSize: 10, color: color.withOpacity(0.6)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ],
        ),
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

  Widget _buildProtocolCard(ComboSetupData combo, String subtitle, VoidCallback onTap, {bool isDisabled = false}) {
    return GestureDetector(
      onTap: isDisabled ? null : onTap,
      child: Stack(
        children: [
          Container(
            width: 280,
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: isDisabled ? Colors.grey[50] : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isDisabled ? Colors.grey[200]! : Colors.grey.withOpacity(0.1)),
                boxShadow: isDisabled ? [] : [
                  BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))
                ]
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: isDisabled ? Colors.grey[100]! : combo.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4)
                  ),
                  child: Text(
                    "PROTOCOL",
                    style: TextStyle(
                        fontSize: 9,
                        color: isDisabled ? Colors.grey[400]! : combo.color,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5
                    ),
                  ),
                ),
                const Spacer(),
                Text(combo.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDisabled ? Colors.grey[400]! : AppColors.textMain)),
                Text(subtitle, style: TextStyle(fontSize: 12, color: isDisabled ? Colors.grey[400]! : AppColors.textSub)),
              ],
            ),
          ),
          // 禁用状态遮罩和图标
          if (isDisabled)
            Container(
              width: 280,
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.03),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.lock_outline,
                      size: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItemTile(Map<String, dynamic> item, GlobalState globalState, {required BuildContext context}) {
    return GestureDetector(
      onTap: () async {
        // 处理临床量表的特殊导航
        String title = item['title'];

        var exists = scaleItems.any((map) => map["title"] == title);
        if (exists) {
          var res = GuineaPigCtl.instance.getCurrentGuineaPig();
          // print("res getCurrentGuineaPig : ${res}");
          GuineaPig? guineaPig;
          if (res.data != null) {
            guineaPig = res.data;
          }
          if (guineaPig == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('请选择当前患者')),
            );
            return;
          }
        }

        if (!item.containsKey('route')) {
          // 量表
          String code = item['code'];
          String sub = item['sub'];
          Color color = item['color'] as Color;

          ComboSetupData comboData = ComboSetupData(
            id: code,
            title: title,
            subtitle: sub,
            icon: CupertinoIcons.person_2_square_stack_fill,
            color: color, // Teal
            availableScales: getAllScaleLabels(), // 使用所有临床量表
          );

          // 量表
          comboData.selectedScales.add("$title ($sub)");

          // 导航到组合评估详细页面
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ScalePage(comboData: comboData),
            ),
          );
          return;
        }

        // var exists = scaleItems.any((map) => map["title"] == title);
        //  if (exists) {
        //    var res = GuineaPigCtl.instance.getCurrentGuineaPig();
        //    // print("res getCurrentGuineaPig : ${res}");
        //    GuineaPig? guineaPig;
        //    if (res.data != null) {
        //      guineaPig = res.data;
        //    }
        //    if (guineaPig == null) {
        //      ScaffoldMessenger.of(context).showSnackBar(
        //        const SnackBar(content: Text('请选择当前患者')),
        //      );
        //      return;
        //    }
        //  }
        //  if (title == 'AD8') {
        //    // 跳转到AD8早期痴呆量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => AD8App()),
        //    );
        //    return;
        //  } else if (title == 'GAD-7') {
        //    // 跳转到GAD-7焦虑症筛查量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => GAD7App()),
        //    );
        //    return;
        //  } else if (title == 'PHQ-9') {
        //    // 跳转到PHQ-9抑郁症自评量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => PHQ9App()),
        //    );
        //    return;
        //  } else if (title == 'AQ10') {
        //    // 跳转到AQ10孤独症谱系评估(简版)
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => AQ10App()),
        //    );
        //    return;
        //  } else if (title == 'AQ50') {
        //    // 跳转到AQ50孤独症谱系评估(完整版)
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => AQ50App()),
        //    );
        //    return;
        //  } else if (title == 'MMSE') {
        //    // 跳转到MMSE精神状态检查量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => MMSEAssessmentPage()),
        //    );
        //    return;
        //  } else if (title == 'MoCA') {
        //    // 跳转到MoCA蒙特利尔评估量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => MoCAAssessmentPage()),
        //    );
        //    return;
        //  } else if (title == 'M-CHAT') {
        //    // 跳转到M-CHAT婴幼儿孤独症量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => MChatAssessmentPage()),
        //    );
        //    return;
        //  } else if (title == 'HAMD') {
        //    // 跳转到汉密尔顿抑郁量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => HAMDApp()),
        //    );
        //    return;
        //  } else if (title == 'HAMA') {
        //    // 跳转到汉密尔顿焦虑量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => HAMAApp()),
        //    );
        //    return;
        //  } else if (title == 'DARS') {
        //    // 跳转到快感缺失评定量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => DARSApp()),
        //    );
        //    return;
        //  } else if (title == 'PANAS') {
        //    // 跳转到情感量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => PANASApp()),
        //    );
        //    return;
        //  } else if (title == 'QIDS-SR16') {
        //    // 跳转到抑郁症状快速量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => QIDSSR16App()),
        //    );
        //    return;
        //  } else if (title == 'S-AI') {
        //    // 跳转到焦虑敏感问卷
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => SAIApp()),
        //    );
        //    return;
        //  } else if (title == 'BIS/BAS') {
        //    // 跳转到行为抑制/激活量表
        //    Navigator.push(
        //      context,
        //      MaterialPageRoute(builder: (context) => BisBasApp()),
        //    );
        //    return;
        //  }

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
            case "Stroop 色词干扰":
              params = await globalState.loadGameParams('stroop_params', StroopTaskConfig().toJson());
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
            case "恐惧图片":
              final defaultParams = {
                'stimulusDurationMs': 2000,
                'interStimulusMs': 500,
                'countJointFear': 20,
                'countGeneralFear': 20,
                'countNeutral': 20,
              };
              params = await globalState.loadGameParams('fear_image_params', defaultParams);
              break;
            case "多目标追踪 (MOT)":
              params = await globalState.loadGameParams('mot_params', MOTTaskConfig().toJson());
              break;
            default:
              ;
          }
          context.push(item['route'], extra: params);
        } else {
          widget.onCheckPatient(() {});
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
              const Icon(CupertinoIcons.checkmark_shield_fill, color: AppColors.activeGreen, size: 18),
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

  @override
  Widget build(BuildContext context) {

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 40),
      children: [
        const SizedBox(height: 8),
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
              Padding(padding: const EdgeInsets.only(left: 56), child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(
                  icon: CupertinoIcons.settings,
                  title: "综合评估管理",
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
        if (title == "综合评估管理") {
          context.push("/combo_assessment_config");
        } else if (title == "Task Settings") {
          context.push("/task_settings");
        } else if (title == "Active Patient") {
          // 显示患者选择对话框
          // 从 GlobalStates 获取患者列表
          var guineaPigMap = GlobalStates.instance.guineaPig;
          List<dynamic> patients = guineaPigMap.values.toList();

          showDialog(
            context: context,
            builder: (ctx) {
              // 在对话框内部创建一个状态变量
              Patient? selectedPatient = widget.currentPlayer;

              return StatefulBuilder(
                builder: (context, setState) {
                  return AlertDialog(
                    title: const Text('选择当前患者档案'),
                    content: Container(
                      width: 400,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(
                            decoration: InputDecoration(
                              hintText: '搜索患者姓名...',
                              prefixIcon: Icon(Icons.search),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: ListView.builder(
                              itemCount: patients.length,
                              padding: EdgeInsets.zero,
                              itemBuilder: (context, index) {
                                var patient = patients[index];
                                // 性别映射：云端 varchar 兼容 MALE/FEMALE/M/F
                                String gender = patient.gender ?? '';
                                if (gender.toUpperCase() == 'MALE' || gender.toUpperCase() == 'M') {
                                  gender = '男';
                                } else if (gender.toUpperCase() == 'FEMALE' || gender.toUpperCase() == 'F') {
                                  gender = '女';
                                }

                                bool isSelected = selectedPatient?.id == patient.id;

                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      selectedPatient = Patient(
                                        id: patient.id,
                                        name: patient.name,
                                        info: '${gender} ${patient.age}岁',
                                        severityRating: 0,
                                      );
                                    });
                                  },
                                  child: Container(
                                    margin: EdgeInsets.zero,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: isSelected ? Colors.blue : Colors.grey,
                                        width: 1,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      color: isSelected ? Colors.blue.withOpacity(0.1) : Colors.transparent,
                                    ),
                                    child: Row(
                                      children: [
                                        Checkbox(
                                          value: isSelected,
                                          onChanged: (value) {
                                            if (value == true) {
                                              setState(() {
                                                selectedPatient = Patient(
                                                  id: patient.id,
                                                  name: patient.name,
                                                  info: '${gender} ${patient.age}岁',
                                                  severityRating: 0,
                                                );
                                              });
                                            } else {
                                              setState(() {
                                                selectedPatient = null;
                                              });
                                            }
                                          },
                                        ),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(patient.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                                              Text('ID: ${patient.id}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                            ],
                                          ),
                                        ),
                                        Text('${gender} ${patient.age}岁'),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                        },
                        child: const Text('取消'),
                      ),
                      TextButton(
                        onPressed: () async {
                          // 点击确定后，更新当前患者
                          if (selectedPatient != null) {
                            await GuineaPigCtl.instance.setCurrentGuineaPigCache(selectedPatient!.id);
                          } else {
                            await GuineaPigCtl.instance.setCurrentGuineaPigCache(null);
                          }
                          widget.onPatientChanged(selectedPatient);
                          Navigator.pop(ctx);
                        },
                        child: const Text('确定'),
                      ),
                    ],
                  );
                },
              );
            },
          );
        }
      },
    );
  }
}
