import 'dart:async';
import 'dart:io';

import 'package:cognitive_psychological_assessment_system/Pages/ComboAssessment/combo_assessment_config_page.dart';
import 'package:cognitive_psychological_assessment_system/Pages/ComboAssessment/combo_assessment_list_page.dart';
import 'package:cognitive_psychological_assessment_system/Utils/game_utils.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'Enums/Game/game.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'Enums/Scale/scale.dart';
import 'Model/combo_config_model.dart';
import 'Pages/ClinicalScale/scale_page.dart';
import 'Pages/ComboDemo/combo_demo_page.dart';
import 'Pages/patient/patient.dart';
import 'Pages/bluetooth_page.dart';
import 'Routers/router.dart'; // 引入iOS风格组件库

import 'States/global_state.dart';
import 'Common/Utils/app_offline_mode.dart';
import 'Common/Utils/local_subject_store.dart';
import 'Common/Utils/video_record_prefs.dart';

// 导入游戏页面
import 'Pages/match.dart';
import 'Pages/mole.dart';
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
final List<Map<String, dynamic>> scaleItems = Scale.toListMap();

// 2. 任务数据
final List<Map<String, dynamic>> taskItems = Game.toListMap();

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

/// 云端登录（联网硬依赖；无 WiFi 本地为后台软尝试）。
/// 按联网模式切换 SDK 的远程鉴权开关。
///
/// `AppConfig.isSyncToRemote` 决定 `UserCtl.login` 走 Supabase（true）
/// 还是本地 SQLite 用户表（false）。nocloud 曾把 server.json 写成 false，
/// 导致「联网模式」也无法云端登录。
///
/// 范式/EEG 是否上云仍由 [AppOfflineMode.allowParadigmCloudUpload] 等业务闸门控制。
void applySdkRemoteAuthForMode(AppNetworkMode mode) {
  final needRemoteAuth =
      mode == AppNetworkMode.online || mode == AppNetworkMode.localDeferred;
  AppConfig.instance.isSyncToRemote = needRemoteAuth;
  print(
    '🌐 [Main] AppConfig.isSyncToRemote=$needRemoteAuth '
    '(mode=${mode.title})',
  );
}

Future<bool> _loginCloud({
  int maxRetries = 3,
  AppNetworkMode? forMode,
}) async {
  final mode = forMode ?? AppOfflineMode.instance.mode;
  applySdkRemoteAuthForMode(mode);
  if (!AppConfig.instance.isSyncToRemote) {
    print('📴 [Main] 当前模式不需要云端登录，跳过');
    return false;
  }

  // 已登录则直接复用（避免 user_has_login）
  final existing = await UserCtl.instance.currentUser();
  if (existing.result == true && existing.data != null) {
    print('✅ [Main] 已处于登录状态: ${existing.data}');
    await EPStudioCtl.instance.operationCtl.initData(timeout: 10);
    await EPStudioCtl.instance.supabaseCtl.init([SceneName.GENERAL]);
    return true;
  }

  const delay = Duration(seconds: 2);
  final logger = SDKLogger.instance;
  for (var attempt = 1; attempt <= maxRetries; attempt++) {
    final user = await UserCtl.instance.login('admin', '123456');
    await EPStudioCtl.instance.operationCtl.initData(timeout: 10);
    await EPStudioCtl.instance.supabaseCtl.init([SceneName.GENERAL]);
    if (user.result) {
      print('✅ [Main] 用户登录成功 (第 $attempt 次): ${user.data}');
      logger.i('登陆成功: $user');
      return true;
    }
    print(
      '⚠️ [Main] 登录失败 (第 $attempt/$maxRetries 次): '
      'code=${user.code} desc=${user.desc}',
    );
    // 若已有会话被标记为已登录，尝试当作成功
    if (user.code.contains('user_has_login') ||
        user.desc.contains('已登录') ||
        user.desc.contains('has_login')) {
      final cur = await UserCtl.instance.currentUser();
      if (cur.result == true && cur.data != null) return true;
    }
    if (attempt < maxRetries) await Future.delayed(delay);
  }
  logger.e('登陆失败，已重试 $maxRetries 次');
  return false;
}

/// 「无 WiFi 本地」：有网则软登录并推送未同步被试（失败不影响启动）。
Future<void> _softSyncLocalSubjects() async {
  if (!AppOfflineMode.instance.allowSubjectCloudSync) return;
  try {
    final current = await UserCtl.instance.currentUser();
    final loggedIn = current.result == true && current.data != null;
    if (!loggedIn) {
      final ok = await _loginCloud(maxRetries: 1);
      if (!ok) {
        print('📴 [Main] 无 WiFi 本地：暂无网络/登录，被试同步稍后重试');
        return;
      }
    }
    final n = await LocalSubjectStore.instance.syncPendingToCloud();
    if (n > 0) print('✅ [Main] 已同步 $n 名本地被试到云端');
  } catch (e) {
    print('⚠️ [Main] 被试软同步失败: $e');
  }
}

/// 联网模式：清空本地缓存后从云端拉被试。返回加载条数；未登录返回 -1。
Future<int> refreshCloudSubjectsIntoSdk() async {
  GlobalStates.instance.guineaPig.clear();
  GlobalStates.instance.guineaPigId = null;

  final currentResult = await UserCtl.instance.currentUser();
  final String teamId =
      (currentResult.result == true && currentResult.data != null)
          ? (currentResult.data as UserVO).teamId
          : '';
  if (teamId.isEmpty) {
    print('⚠️ [Main] 云端被试刷新跳过：未登录或 teamId 为空');
    return -1;
  }

  final supabaseGuineapigVO = SupabaseGuineapigVO();
  final res = await EPStudioCtl.instance.supabaseCtl.dbListModel(
    supabaseGuineapigVO,
    (data) => SupabaseGuineapigVO.fromJson(data),
    filter: (f) => f
        .eq('team_id', teamId)
        .eq('delete_flag', 0)
        .order('update_time', ascending: false),
    column:
        'id,team_id,name,creator_id,gender,age,remark,meta_data,create_time,update_time',
  );

  if (!res.result) {
    print('❌ [Main] 云端被试拉取失败: $res');
    return 0;
  }
  final list = res.data;
  if (list == null || list.isEmpty) {
    print('⚠️ [Main] 云端被试列表为空');
    return 0;
  }
  final source = <String, GuineaPig>{};
  for (final value in list) {
    final id = value.id;
    if (id == null || id.isEmpty) continue;
    source[id] = value.toGuineaPig();
  }
  GlobalStates.instance.guineaPig.addAll(source);
  print('✅ [Main] 云端被试已加载: ${source.length}');
  return source.length;
}

Future<void> main() async {
  // 临时绕过过期的服务器 SSL 证书，待服务器续签后删除此行
  HttpOverrides.global = _BypassCertHttpOverrides();

  WidgetsFlutterBinding.ensureInitialized();

  print('🔥 [Main] ===== 应用启动 =====');

  await EPStudioCtl.instance
      .initLogger(saveLog: true, color: true, level: Level.verbose);
  await EPStudioCtl.instance.init();
  print('✅ [Main] EPStudioCtl 初始化完成');

  await AppOfflineMode.instance.load();
  await VideoRecordPrefs.instance.load();
  final mode = AppOfflineMode.instance.mode;
  print('🌐 [Main] 联网模式: ${mode.title}');
  // server.json 会被 init 读入；此处按当前模式覆盖，保证联网走 Supabase 登录
  applySdkRemoteAuthForMode(mode);

  if (AppOfflineMode.instance.skipCloudLoginAtStartup) {
    print('📴 [Main] ${mode.title}：跳过强制云端登录');
    try {
      await EPStudioCtl.instance.operationCtl.initData(timeout: 3);
    } catch (e) {
      print('⚠️ [Main] operationCtl.initData 跳过: $e');
    }
    await LocalSubjectStore.instance.hydrateIntoSdkState();
    print('✅ [Main] 本地被试已加载 (${GlobalStates.instance.guineaPig.length})');
    // 无 WiFi 本地：后台尝试同步被试（保密本地永不推云）
    unawaited(_softSyncLocalSubjects());
  } else {
    final loginSuccess = await _loginCloud();
    if (!loginSuccess) {
      print('❌ [Main] 联网模式登录失败，将以未登录状态启动，患者数据不可用');
    }
  }

  var color = false;
  assert(() {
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

class _DoctorPadAppState extends State<DoctorPadApp>
    with WidgetsBindingObserver {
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
            displayLarge: TextStyle(
                color: AppColors.textMain,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8),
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
  Patient(
      {required this.id,
      required this.name,
      required this.info,
      this.severityRating = 0});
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
    AppOfflineMode.instance.addListener(_onNetworkModeChanged);
    // 进入主界面时查询患者列表
    _fetchPatientList();
    initApplicationScene();
  }

  @override
  void dispose() {
    AppOfflineMode.instance.removeListener(_onNetworkModeChanged);
    super.dispose();
  }

  void _onNetworkModeChanged() {
    if (!mounted) return;
    setState(() {});
    // 切到联网时，AdminPage 会先登录再 setMode；此处再拉一次云端档案。
    _fetchPatientList();
    initApplicationScene();
  }

  initApplicationScene() async {
    if (!AppOfflineMode.instance.allowParadigmCloudUpload) return;
    await EPStudioCtl.instance.supabaseCtl.init([SceneName.EEG]);
  }

  // 查询患者列表
  void _fetchPatientList() async {
    if (AppOfflineMode.instance.useLocalSubjects) {
      await LocalSubjectStore.instance.hydrateIntoSdkState();
      unawaited(_softSyncLocalSubjects());
      if (mounted) setState(() {});
      return;
    }
    final n = await refreshCloudSubjectsIntoSdk();
    if (n < 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('尚未登录云端，无法加载被试档案')),
      );
    }
    if (mounted) setState(() {});
  }

  // 页面列表
  List<Widget> _getCurrentPages() {
    return [
      const ComboAssessmentListPage(),
      const ComboAssessmentConfigPage(),
      AssessmentPage(onCheckPatient: _ensurePatientSelected),
      TrainingPage(onCheckPatient: _ensurePatientSelected),
      AdminPage(
          currentPlayer: _currentPatient,
          onPatientChanged: (p) => setCurrentPatient(p)),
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
    List<dynamic> allPatients = guineaPigMap.values.toList();
    // 新建档案优先：按 createTime / updateTime 降序
    allPatients.sort((a, b) {
      final ac = (a.createTime ?? a.updateTime ?? '').toString();
      final bc = (b.createTime ?? b.updateTime ?? '').toString();
      final byTime = bc.compareTo(ac);
      if (byTime != 0) return byTime;
      return (b.name ?? '').toString().compareTo((a.name ?? '').toString());
    });

    // 临时变量存储选中的患者
    Patient? selectedPatient = _currentPatient;

    // 搜索关键词
    String searchKeyword = '';
    // 输入框是否获得焦点
    bool isSearchFocused = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            // 根据搜索关键词过滤患者列表
            List<dynamic> filteredPatients = allPatients.where((patient) {
              if (searchKeyword.isEmpty) return true;
              return patient.name
                      ?.toLowerCase()
                      .contains(searchKeyword.toLowerCase()) ??
                  false;
            }).toList();

            return AlertDialog(
              title: const Text('选择当前患者档案'),
              content: SizedBox(
                width: 400,
                height: 500,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Focus(
                      onFocusChange: (hasFocus) {
                        setState(() {
                          isSearchFocused = hasFocus;
                        });
                      },
                      child: TextField(
                        onChanged: (value) {
                          setState(() {
                            searchKeyword = value;
                          });
                        },
                        decoration: InputDecoration(
                          hintText: '搜索患者姓名...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: searchKeyword.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    setState(() {
                                      searchKeyword = '';
                                    });
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // 显示搜索结果数量
                    if (searchKeyword.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '找到 ${filteredPatients.length} 个结果',
                          style:
                              TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ),
                    Expanded(
                      child: filteredPatients.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.search_off,
                                      size: 48, color: Colors.grey[400]),
                                  const SizedBox(height: 8),
                                  Text(
                                    '未找到匹配的患者',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              itemCount: filteredPatients.length,
                              padding: EdgeInsets.zero,
                              itemBuilder: (context, index) {
                                var patient = filteredPatients[index];
                                // 性别映射：云端 varchar 兼容 MALE/FEMALE/M/F
                                String gender = patient.gender ?? '';
                                if (gender.toUpperCase() == 'MALE' ||
                                    gender.toUpperCase() == 'M') {
                                  gender = '男';
                                } else if (gender.toUpperCase() == 'FEMALE' ||
                                    gender.toUpperCase() == 'F') {
                                  gender = '女';
                                }

                                bool isSelected =
                                    selectedPatient?.id == patient.id;

                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      selectedPatient = Patient(
                                        id: patient.id,
                                        name: patient.name,
                                        info: '$gender ${patient.age}岁',
                                        severityRating: 0,
                                      );
                                    });
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: isSelected
                                            ? Colors.blue
                                            : Colors.grey[300]!,
                                        width: 1,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      color: isSelected
                                          ? Colors.blue.withOpacity(0.1)
                                          : Colors.transparent,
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
                                                  info:
                                                      '$gender ${patient.age}岁',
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
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(patient.name,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w500)),
                                              Text('ID: ${patient.id}',
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.grey)),
                                            ],
                                          ),
                                        ),
                                        Text('$gender ${patient.age}岁'),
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
                // 当输入框获得焦点时隐藏按钮，失去焦点时显示
                if (!isSearchFocused) ...[
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                    },
                    child: const Text('取消'),
                  ),
                  TextButton(
                    onPressed: () async {
                      // 点击确定后，更新当前患者
                      setCurrentPatient(selectedPatient);
                      Navigator.pop(ctx);
                    },
                    child: const Text('确定'),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  void setCurrentPatient(Patient? patient) {
    if (AppOfflineMode.instance.useLocalSubjects) {
      LocalSubjectStore.instance.selectCurrent(patient?.id);
    } else {
      GuineaPigCtl.instance.setCurrentGuineaPigCache(patient?.id);
    }
    GlobalState.getInstance().currentPatient = patient;
    setState(() {
      _currentPatient = patient;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentPages = _getCurrentPages();
    final pageTitles = [
      '综合评估',
      '综合评估管理',
      '评估中心',
      '数字疗法',
      '系统设置',
      '患者管理',
      '蓝牙监测'
    ];

    return Scaffold(
      body: Row(
        children: [
          // ================= 左侧导航栏 (已修复报错) =================
          Container(
            width: 80,
            // 关键修复：color 必须放在 decoration 内部
            decoration: BoxDecoration(color: Colors.white, boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(2, 0))
            ]),
            child: Column(
              children: [
                const SizedBox(height: 50),
                const Icon(CupertinoIcons.waveform_path_ecg,
                    color: AppColors.primaryBlue, size: 32),
                const SizedBox(height: 40),
                _buildNavItem(0, Icons.assessment_outlined, Icons.assessment),
                _buildNavItem(1, Icons.layers_outlined, Icons.layers),
                _buildNavItem(
                    2, CupertinoIcons.doc_text, CupertinoIcons.doc_text_fill),
                _buildNavItem(3, CupertinoIcons.game_controller,
                    CupertinoIcons.game_controller_solid),
                _buildNavItem(
                    4, CupertinoIcons.gear, CupertinoIcons.gear_solid),
                _buildNavItem(
                    5, CupertinoIcons.person_3, CupertinoIcons.person_3_fill),
                _buildNavItem(6, CupertinoIcons.waveform_path_ecg,
                    CupertinoIcons.waveform_path_ecg),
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
                _selectedIndex == 3
                    ? Container()
                    : Container(
                        padding: const EdgeInsets.fromLTRB(40, 50, 40, 20),
                        color: AppColors.bg,
                        child: Row(
                          children: [
                            Text(
                              pageTitles[_selectedIndex],
                              style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textMain,
                                  letterSpacing: -1),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppOfflineMode.instance.mode ==
                                        AppNetworkMode.online
                                    ? AppColors.primaryBlue.withOpacity(0.12)
                                    : Colors.orange.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                AppOfflineMode.instance.bannerLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppOfflineMode.instance.mode ==
                                          AppNetworkMode.online
                                      ? AppColors.primaryBlue
                                      : Colors.orange.shade800,
                                ),
                              ),
                            ),
                            const Spacer(),
                            // 患者显示胶囊
                            GestureDetector(
                              onTap: () {
                                if (_currentPatient != null) {
                                  setCurrentPatient(null);
                                } else
                                  _showPatientDialog();
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: _currentPatient == null
                                          ? Colors.transparent
                                          : AppColors.primaryBlue
                                              .withOpacity(0.3)),
                                  boxShadow: [
                                    BoxShadow(
                                        color: Colors.black.withOpacity(0.03),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2))
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _currentPatient == null
                                          ? CupertinoIcons.person_add
                                          : CupertinoIcons
                                              .person_crop_square_fill,
                                      size: 16,
                                      color: _currentPatient == null
                                          ? Colors.grey
                                          : AppColors.primaryBlue,
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _currentPatient == null
                                              ? "选择档案"
                                              : _currentPatient!.name,
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: _currentPatient == null
                                                  ? Colors.grey[700]
                                                  : AppColors.primaryBlue),
                                        ),
                                        if (_currentPatient != null)
                                          Text(
                                            _currentPatient!.info,
                                            style: const TextStyle(
                                                fontSize: 10,
                                                color: AppColors.textSub),
                                          )
                                      ],
                                    ),
                                    if (_currentPatient != null) ...[
                                      const SizedBox(width: 12),
                                      const Icon(CupertinoIcons.xmark,
                                          size: 14, color: Colors.grey)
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
        child: Icon(isSelected ? activeIcon : icon,
            color: isSelected ? Colors.white : Colors.grey[400], size: 22),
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
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 40, right: 40, bottom: 64),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 组合演示按钮
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ComboDemoPage()),
                );
              },
              icon: const Icon(Icons.play_circle_outline),
              label: const Text('组合演示 (范式连续执行)'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.teal,
                side: const BorderSide(color: Colors.teal),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),

          const SizedBox(height: 40),
          _buildSectionHeader(
              "临床量表 (Clinical Scales)", CupertinoIcons.doc_text_search),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: Scale.values
                .map((item) =>
                    _buildScaleItemTile(item, globalState, context: context))
                .toList(),
          ),

          const SizedBox(height: 40),
          _buildSectionHeader(
              "认知任务 (Cognitive Tasks)", CupertinoIcons.game_controller),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: taskItems
                .map((item) =>
                    _buildGameItemTile(item, globalState, context: context))
                .toList(),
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
            BoxShadow(
                color: color.withOpacity(0.1),
                blurRadius: 6,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: color.withOpacity(0.8)),
            const Spacer(),
            Text(title,
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.bold, color: color),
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
          Text(title,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain)),
        ],
      ),
    );
  }

  Widget _buildProtocolCard(
      ComboSetupData combo, String subtitle, VoidCallback onTap,
      {bool isDisabled = false}) {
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
                border: Border.all(
                    color: isDisabled
                        ? Colors.grey[200]!
                        : Colors.grey.withOpacity(0.1)),
                boxShadow: isDisabled
                    ? []
                    : [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4))
                      ]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: isDisabled
                          ? Colors.grey[100]!
                          : combo.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4)),
                  child: Text(
                    "PROTOCOL",
                    style: TextStyle(
                        fontSize: 9,
                        color: isDisabled ? Colors.grey[400]! : combo.color,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5),
                  ),
                ),
                const Spacer(),
                Text(combo.title,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDisabled
                            ? Colors.grey[400]!
                            : AppColors.textMain)),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 12,
                        color: isDisabled
                            ? Colors.grey[400]!
                            : AppColors.textSub)),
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

  Widget _buildScaleItemTile(Scale item, GlobalState globalState,
      {required BuildContext context}) {
    return GestureDetector(
      onTap: () async {
        Patient? guineaPig = GlobalState.getInstance().currentPatient;

        if (guineaPig == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请选择当前患者')),
          );
          return;
        }

        ComboSetupData comboData = ComboSetupData(
          id: item.code,
          title: item.title,
          subtitle: item.subTitle,
          icon: CupertinoIcons.person_2_square_stack_fill,
          color: item.color, // Teal
          items: [],
        );

        // 量表
        comboData.items.add(item);

        // 导航到组合评估详细页面
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ScalePage(comboData: comboData),
          ),
        );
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
            BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 6,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(item.icon, size: 22, color: (item.color)?.withOpacity(0.8)),
            const Spacer(),
            Text(
              item.title,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain),
              maxLines: 1,
            ),
            Text(
              item.subTitle,
              style: TextStyle(fontSize: 10, color: Colors.grey[500]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameItemTile(Map<String, dynamic> item, GlobalState globalState,
      {required BuildContext context}) {
    return GestureDetector(
      onTap: () async {
        // 处理临床量表的特殊导航
        String title = item['title'];

        var exists = scaleItems.any((map) => map["title"] == title);
        if (exists) {
          Patient? guineaPig = GlobalState.getInstance().currentPatient;

          if (guineaPig == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('请选择当前患者')),
            );
            return;
          }
        }

        if (item['route'] != null) {
          globalState.updateFromSetting(false);

          Map params = await GameUtils().renderGameParams(globalState, title);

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
            BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 6,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(item['icon'] as IconData,
                size: 22, color: (item['color'] as Color).withOpacity(0.8)),
            const Spacer(),
            Text(
              item['title'] as String,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain),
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
              const Icon(CupertinoIcons.checkmark_shield_fill,
                  color: AppColors.activeGreen, size: 18),
              const SizedBox(width: 8),
              Text(
                "处方化数字疗法 (DTx Prescriptions)",
                style: TextStyle(
                    color: Colors.grey[600],
                    fontWeight: FontWeight.bold,
                    fontSize: 13),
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
            {
              'name': 'CBM 认知偏差矫正',
              'time': '15 min',
              'tag': '每日必做',
              'icon': Icons.tune
            },
            {
              'name': 'ABM 积极关注训练',
              'time': '10 min',
              'tag': '强化',
              'icon': Icons.filter_center_focus
            },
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
            {
              'name': '面部情绪解码',
              'time': '10 min',
              'tag': '核心能力',
              'icon': Icons.face_retouching_natural
            },
            {
              'name': 'ToM 情境推演',
              'time': '20 min',
              'tag': '以及难度',
              'icon': Icons.psychology
            },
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
            {
              'name': 'N-Back 记忆刷新',
              'time': '12 min',
              'tag': '金标准',
              'icon': Icons.memory
            },
            {
              'name': '海马体空间导航',
              'time': '15 min',
              'tag': '视觉空间',
              'icon': Icons.map_outlined
            },
            {
              'name': '双重任务干扰',
              'time': '8 min',
              'tag': '注意分配',
              'icon': Icons.splitscreen
            },
            {
              'name': '拾光相册',
              'time': '10 min',
              'tag': '记忆配对',
              'icon': Icons.photo_library
            },
            {
              'name': '打地鼠',
              'time': '8 min',
              'tag': '反应速度',
              'icon': Icons.sports_esports
            },
            {
              'name': '拾光拼图',
              'time': '12 min',
              'tag': '空间认知',
              'icon': Icons.image
            },
            {
              'name': '九宫寻序',
              'time': '10 min',
              'tag': '注意力',
              'icon': Icons.grid_4x4
            },
            {
              'name': '数独',
              'time': '15 min',
              'tag': '逻辑推理',
              'icon': Icons.grid_3x3
            },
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
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4)),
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
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textMain),
                          ),
                          const SizedBox(width: 8),
                          // 类别标签
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: accentColor.withOpacity(0.3)),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              category,
                              style: TextStyle(
                                  fontSize: 10,
                                  color: accentColor,
                                  fontWeight: FontWeight.w600),
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSub,
                            height: 1.4),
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
            separatorBuilder: (c, i) => Divider(
                height: 1,
                indent: 24,
                endIndent: 24,
                color: Colors.grey.withOpacity(0.05)),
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
                    Navigator.push(ctx, MaterialPageRoute(builder: (context) {
                      switch (task['name']) {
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
                    }));
                  } else {
                    // 其他任务仍然需要选择患者档案
                    onCheckPatient(() {});
                  }
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  color: AppColors.textMain),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(Icons.access_time,
                                    size: 12, color: Colors.grey[400]),
                                const SizedBox(width: 4),
                                Text(task['time'],
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey[500])),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                      color: Colors.grey[100],
                                      borderRadius: BorderRadius.circular(4)),
                                  child: Text(task['tag'],
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey[600])),
                                )
                              ],
                            )
                          ],
                        ),
                      ),
                      // 启动按钮
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border:
                                Border.all(color: accentColor.withOpacity(0.5)),
                            boxShadow: [
                              BoxShadow(
                                  color: accentColor.withOpacity(0.1),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2))
                            ]),
                        child: Text(
                          "开始",
                          style: TextStyle(
                              color: accentColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12),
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
  const AdminPage(
      {super.key, this.currentPlayer, required this.onPatientChanged});
  final Patient? currentPlayer;
  final Function(Patient?) onPatientChanged;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage>
    with SingleTickerProviderStateMixin {
  String version = '';

  @override
  void initState() {
    super.initState();
    VideoRecordPrefs.instance.addListener(_onVideoPrefChanged);
    getAppVersion();
  }

  @override
  void dispose() {
    VideoRecordPrefs.instance.removeListener(_onVideoPrefChanged);
    super.dispose();
  }

  void _onVideoPrefChanged() {
    if (mounted) setState(() {});
  }

  Future getAppVersion() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      version = packageInfo.version;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 40),
      children: [
        const SizedBox(height: 8),
        const Text("SESSION DATA",
            style: TextStyle(
                color: AppColors.textSub,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.5)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.withOpacity(0.1))),
          child: Column(
            children: [
              _buildSettingItem(
                  icon: CupertinoIcons.person_crop_circle,
                  title: "Active Patient",
                  value: widget.currentPlayer?.name ?? "None Selected",
                  isFirst: true,
                  context: context),
              Padding(
                  padding: const EdgeInsets.only(left: 56),
                  child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(
                  icon: CupertinoIcons.waveform,
                  title: "Severity Index",
                  value: widget.currentPlayer != null
                      ? "Level ${widget.currentPlayer!.severityRating}"
                      : "-",
                  context: context),
              Padding(
                  padding: const EdgeInsets.only(left: 56),
                  child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(
                  icon: CupertinoIcons.settings,
                  title: "Task Settings",
                  value: widget.currentPlayer != null
                      ? "Level ${widget.currentPlayer!.severityRating}"
                      : "-",
                  context: context),
            ],
          ),
        ),
        const SizedBox(height: 32),
        const Text("NETWORK",
            style: TextStyle(
                color: AppColors.textSub,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.5)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.withOpacity(0.1))),
          child: Column(
            children: [
              _buildSettingItem(
                icon: CupertinoIcons.wifi,
                title: "联网模式",
                value: AppOfflineMode.instance.mode.title,
                isFirst: true,
                context: context,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(56, 0, 20, 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppOfflineMode.instance.mode.subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSub, height: 1.35),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        const Text("RECORDING",
            style: TextStyle(
                color: AppColors.textSub,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.5)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.withOpacity(0.1))),
          child: SwitchListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            secondary: const Icon(CupertinoIcons.videocam,
                color: AppColors.textMain, size: 22),
            title: const Text('采集时录视频',
                style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 15,
                    color: AppColors.textMain)),
            subtitle: Text(
              VideoRecordPrefs.instance.sessionOverrideActive
                  ? (VideoRecordPrefs.instance.sessionOverrideEnabled == true
                      ? '当前组合已开启录像（仅本地）'
                      : '当前组合已禁止录像；优先于系统总开关')
                  : (VideoRecordPrefs.instance.enabled
                      ? '前置摄像头，视频仅本地保留、不上云'
                      : '默认关闭；综合评估可在各方案运行设置中单独开启'),
              style: const TextStyle(fontSize: 12, color: AppColors.textSub),
            ),
            value: VideoRecordPrefs.instance.enabled,
            activeColor: AppColors.primaryBlue,
            onChanged: (v) async {
              await VideoRecordPrefs.instance.setEnabled(v);
            },
          ),
        ),
        const SizedBox(height: 32),
        const Text("DATA EXPORT",
            style: TextStyle(
                color: AppColors.textSub,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.5)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.withOpacity(0.1))),
          child: Column(
            children: [
              _buildSettingItem(
                icon: CupertinoIcons.folder,
                title: "数据管理",
                value: "查看 / 导出",
                isFirst: true,
                context: context,
              ),
              Padding(
                  padding: const EdgeInsets.only(left: 56),
                  child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(
                icon: CupertinoIcons.doc_on_doc,
                title: "云端批量报告",
                value: "下载目录→PDF",
                context: context,
              ),
              Padding(
                  padding: const EdgeInsets.only(left: 56),
                  child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(
                  icon: CupertinoIcons.doc_chart,
                  title: "Export to CSV",
                  context: context),
              Padding(
                  padding: const EdgeInsets.only(left: 56),
                  child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(
                  icon: CupertinoIcons.share,
                  title: "Share Report",
                  context: context),
              Padding(
                  padding: const EdgeInsets.only(left: 56),
                  child: Divider(height: 1, color: Colors.grey[100])),
              _buildSettingItem(
                icon: CupertinoIcons.info_circle,
                title: "Version",
                value: version,
                context: context,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showNetworkModePicker() async {
    final current = AppOfflineMode.instance.mode;
    final picked = await showDialog<AppNetworkMode>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('选择联网模式'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: AppNetworkMode.values.map((m) {
                final selected = m == current;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    selected
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.circle,
                    color: selected ? AppColors.primaryBlue : Colors.grey,
                  ),
                  title: Text(m.title,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle:
                      Text(m.subtitle, style: const TextStyle(fontSize: 12)),
                  onTap: () => Navigator.pop(ctx, m),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          ],
        );
      },
    );
    if (picked == null || picked == current || !mounted) return;

    EasyLoading.show(status: '切换模式…');
    try {
      if (picked == AppNetworkMode.online) {
        // 先按目标模式打开 SDK 远程鉴权，再登录，再持久化模式 / 拉档
        final ok = await _loginCloud(forMode: picked);
        if (!ok) {
          applySdkRemoteAuthForMode(current);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  '云端登录失败，仍保持原模式。请确认网络后重试（需走 Supabase 鉴权）',
                ),
              ),
            );
          }
          return;
        }
        await AppOfflineMode.instance.setMode(picked);
        await EPStudioCtl.instance.supabaseCtl.init([SceneName.EEG]);
        final n = await refreshCloudSubjectsIntoSdk();
        if (mounted && n >= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('已切换为「${picked.title}」，加载云端被试 $n 人')),
          );
        }
      } else {
        await AppOfflineMode.instance.setMode(picked);
        applySdkRemoteAuthForMode(picked);
        await LocalSubjectStore.instance.hydrateIntoSdkState();
        if (picked == AppNetworkMode.localDeferred) {
          await _softSyncLocalSubjects();
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('已切换为「${picked.title}」')),
          );
        }
      }
      if (mounted) setState(() {});
    } finally {
      if (EasyLoading.isShow) EasyLoading.dismiss();
    }
  }

  Widget _buildSettingItem(
      {required IconData icon,
      required String title,
      required BuildContext context,
      String? value,
      bool isFirst = false}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Icon(icon, color: AppColors.textMain, size: 22),
      title: Text(title,
          style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 15,
              color: AppColors.textMain)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            Text(value,
                style: const TextStyle(color: AppColors.textSub, fontSize: 15)),
          const SizedBox(width: 8),
          const Icon(CupertinoIcons.chevron_forward,
              size: 14, color: Colors.grey),
        ],
      ),
      onTap: () {
        if (title == "联网模式") {
          _showNetworkModePicker();
        } else if (title == "Task Settings") {
          context.push("/task_settings");
        } else if (title == "数据管理") {
          context.push("/session_data_manager");
        } else if (title == "云端批量报告") {
          context.push("/cloud_batch_report");
        } else if (title == "Active Patient") {
          // 显示患者选择对话框
          // 从 GlobalStates 获取患者列表
          var guineaPigMap = GlobalStates.instance.guineaPig;
          List<dynamic> patients = guineaPigMap.values.toList();
          patients.sort((a, b) {
            final ac = (a.createTime ?? a.updateTime ?? '').toString();
            final bc = (b.createTime ?? b.updateTime ?? '').toString();
            final byTime = bc.compareTo(ac);
            if (byTime != 0) return byTime;
            return (b.name ?? '')
                .toString()
                .compareTo((a.name ?? '').toString());
          });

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
                                if (gender.toUpperCase() == 'MALE' ||
                                    gender.toUpperCase() == 'M') {
                                  gender = '男';
                                } else if (gender.toUpperCase() == 'FEMALE' ||
                                    gender.toUpperCase() == 'F') {
                                  gender = '女';
                                }

                                bool isSelected =
                                    selectedPatient?.id == patient.id;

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
                                        color: isSelected
                                            ? Colors.blue
                                            : Colors.grey,
                                        width: 1,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      color: isSelected
                                          ? Colors.blue.withOpacity(0.1)
                                          : Colors.transparent,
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
                                                  info:
                                                      '${gender} ${patient.age}岁',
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
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(patient.name,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w500)),
                                              Text('ID: ${patient.id}',
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.grey)),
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
