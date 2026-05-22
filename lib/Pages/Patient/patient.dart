import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';

import '../../Colors/app_style.dart';
import '../../Model/prescription_model.dart';
import '../../Model/report_model.dart';
import '../../States/global_state.dart';
import '../ClinicalScale/scale_aq10.dart';
import '../../Controller/sst_behavior_controller.dart';

// ==========================================
// 0. 全局样式常量 (Apple Health / Clean Style)
// ==========================================
const Color kBgColor = Color(0xFFF2F2F7); // iOS 背景灰
const Color kCardColor = Colors.white;
const Color kTextPrimary = Color(0xFF1C1C1E); // Apple Black
const Color kTextSecondary = Color(0xFF8E8E93); // Apple Grey
const Color kAccentBlue = Color(0xFF007AFF);
const Color kAccentOrange = Color(0xFFFF9500);
const Color kAccentRed = Color(0xFFFF3B30);
const Color kAccentGreen = Color(0xFF34C759);
const double kCardRadius = 12.0;

// 图片中的淡紫色风格
const Color kTagBg = Color(0xFFFDFBFE);
const Color kTagBorder = Color(0xFFE3D6F5);

// ==========================================
// 1. 数据模型
// ==========================================

enum RiskType { depression, asd, ad }

class Report {
  final String id;
  final String date;
  final String title;
  final String summary;
  final int score;
  final String level;

  Report(this.id, this.date, this.title, this.summary, this.score, this.level);
}

class Patient {
  final String id;
  String name;
  String gender;
  int age;
  String imageUrl;
  Map<RiskType, int> risks;
  List<Report> reports;

  Patient({
    required this.id,
    required this.name,
    required this.gender,
    required this.age,
    required this.imageUrl,
    required this.risks,
    required this.reports,
  });
}

class GameTask {
  final String name;
  final int durationSeconds;
  final String type;
  GameTask(this.name, this.durationSeconds, this.type);
}

// 新增：数字处方模型
class DigitalPrescription {
  final String id;
  final String prescriber; // 开处方的人
  final DateTime startDate; // 生效日期
  final DateTime endDate;   // 到期日期（通常 start + 14 天）
  final List<GameTask> tasks;

  DigitalPrescription({
    required this.id,
    required this.prescriber,
    required this.startDate,
    required this.endDate,
    required this.tasks,
  });

  bool isActiveOn(DateTime date) {
    // 只比较日期部分，不考虑时间部分
    DateTime dateOnly = DateTime(date.year, date.month, date.day);
    DateTime startDateOnly = DateTime(startDate.year, startDate.month, startDate.day);
    DateTime endDateOnly = DateTime(endDate.year, endDate.month, endDate.day);
    return !dateOnly.isBefore(startDateOnly) && !dateOnly.isAfter(endDateOnly);
  }
}

// ==========================================
// 2. MOCK DATA
// ==========================================

final List<Report> _mockReports = [
  Report("r1", "2023-10-01", "CARS-2 孤独症评定量表", "社交互动存在明显障碍，目光接触少。", 34, "轻中度"),
  Report("r2", "2023-07-15", "ABC 孤独症行为量表", "感觉能力异常，语言沟通困难。", 62, "筛查阳性"),
  Report("r3", "2023-04-10", "PEP-3 心理教育量表", "认知发展滞后于同龄儿童约1.5年。", 0, "发展迟缓"),
];

final List<Patient> _mockPatients = [
  Patient(
    id: '1', name: '张子轩', gender: '男', age: 8,
    imageUrl: 'https://api.dicebear.com/7.x/avataaars/png?seed=Felix',
    risks: {RiskType.asd: 4, RiskType.ad: 2},
    reports: _mockReports,
  ),
  Patient(
    id: '2', name: '李小雅', gender: '女', age: 12,
    imageUrl: 'https://api.dicebear.com/7.x/avataaars/png?seed=Aneka',
    risks: {RiskType.depression: 3},
    reports: [Report("r4", "2023-09-01", "SDS 抑郁自评", "情绪低落，睡眠障碍。", 58, "轻度抑郁")],
  ),
  Patient(
    id: '3', name: '王浩然', gender: '男', age: 6,
    imageUrl: 'https://api.dicebear.com/7.x/avataaars/png?seed=Bob',
    risks: {RiskType.asd: 5},
    reports: _mockReports,
  ),
  Patient(
    id: '4', name: '陈思思', gender: '女', age: 9,
    imageUrl: 'https://api.dicebear.com/7.x/avataaars/png?seed=Lily',
    risks: {RiskType.ad: 3},
    reports: [],
  ),
  Patient(
    id: '5', name: '刘星', gender: '男', age: 10,
    imageUrl: 'https://api.dicebear.com/7.x/avataaars/png?seed=Jack',
    risks: {RiskType.ad: 4, RiskType.asd: 1},
    reports: [],
  ),
];

final List<GameTask> _mockTasks = [
  GameTask('快乐打地鼠', 15, '专注力'),
  GameTask('情绪连连看', 10, '认知'),
  GameTask('呼吸训练', 5, '放松'),
];

// Mock 处方数据（全局，简化处理）
final List<DigitalPrescription> _mockPrescriptions = [
  DigitalPrescription(
    id: 'p1',
    prescriber: '张医生',
    startDate: DateTime(2026, 1, 10),
    endDate: DateTime(2026, 1, 23), // 14天
    tasks: _mockTasks,
  ),
  DigitalPrescription(
    id: 'p2',
    prescriber: '李心理师',
    startDate: DateTime(2026, 1, 20),
    endDate: DateTime(2026, 2, 2),
    tasks: [
      GameTask('专注力训练', 20, '专注力'),
      GameTask('情绪日记', 10, '认知'),
    ],
  ),
];

// ==========================================
// 3. MAIN APP
// ==========================================

void main() {
  runApp(const PatientCareApp());
}

class PatientCareApp extends StatelessWidget {
  const PatientCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NeuroCare iPad',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFBFBFD),
        primaryColor: kAccentBlue,
        colorScheme: ColorScheme.fromSwatch().copyWith(secondary: kAccentBlue),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          titleTextStyle: TextStyle(color: kTextPrimary, fontSize: 20, fontWeight: FontWeight.bold),
          iconTheme: IconThemeData(color: kAccentBlue),
        ),
      ),
      home: const DashboardLevel1(),
    );
  }
}

// ==========================================
// LEVEL 1: DASHBOARD (保持不变)
// ==========================================

class DashboardLevel1 extends StatefulWidget {
  const DashboardLevel1({super.key});

  @override
  State<DashboardLevel1> createState() => _DashboardLevel1State();
}

class _DashboardLevel1State extends State<DashboardLevel1> {
  String _searchKey = "";
  String _selectedGender = "全部";
  bool _sortByAgeAsc = true;
  Set<RiskType> _selectedRisks = {};
  List<SupabaseGuineapigVO> guineapigList = [];

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    guineapig_dbListModel();
  }

  guineapig_dbListModel() async {
    SupabaseGuineapigVO supabaseGuineapigVO = SupabaseGuineapigVO();
    var currentResult = await UserCtl.instance.currentUser();
    final String teamId = (currentResult != null && currentResult.result == true && currentResult.data != null)
        ? (currentResult.data as UserVO).teamId
        : "";
    if (teamId.isEmpty) {
      SDKLogger.instance.w("guineapig_dbListModel: 未登录或 teamId 为空，跳过患者列表查询");
      return;
    }
    var res = await EPStudioCtl.instance.supabaseCtl.dbListModel(supabaseGuineapigVO,
            (data) => SupabaseGuineapigVO.fromJson(data),
        filter: (f) => f
            .eq("team_id", teamId)
            .eq("delete_flag", 0)
            .order("update_time", ascending: false),
        column: "id,team_id,name,creator_id,gender,age,remark,meta_data");
    SDKLogger.instance.i("患者列表 : ${res}");
    if (res.result) {
      var configSchemeList = res.data;

      // 清空现有患者列表
      guineapigList.clear();

      if (configSchemeList == null || (configSchemeList != null && configSchemeList.isEmpty) ) {
        return;
      }

      guineapigList = configSchemeList;

      if (guineapigList.isNotEmpty) {
        var source = guineapigList.asMap().map((key, value) => MapEntry(value.id!, value.toGuineaPig()));
        GlobalStates.instance.guineaPig.addAll(source);
      }

      // 更新UI
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    // 将 guineapigList 转换为 Patient 对象列表
    List<Patient> patientList = guineapigList.map((guinea) {
      // 提取头像URL（从meta_data或使用默认值）
      String imageUrl = "https://api.dicebear.com/7.x/avataaars/png?seed=${guinea.name ?? 'default'}";
      
      // 性别映射：云端 varchar 兼容 MALE/FEMALE/M/F
      String gender = guinea.gender ?? '';
      if (gender.toUpperCase() == 'MALE' || gender.toUpperCase() == 'M') {
        gender = '男';
      } else if (gender.toUpperCase() == 'FEMALE' || gender.toUpperCase() == 'F') {
        gender = '女';
      }
      
      return Patient(
        id: guinea.id ?? '',
        name: guinea.name ?? '',
        gender: gender,
        age: guinea.age ?? 0,
        imageUrl: imageUrl,
        risks: {RiskType.asd: 4, RiskType.ad: 2}, // 暂时为空，可根据实际数据添加
        reports: [Report("r1", "2023-10-01", "CARS-2 孤独症评定量表", "社交互动存在明显障碍，目光接触少。", 34, "轻中度"),
          Report("r2", "2023-07-15", "ABC 孤独症行为量表", "感觉能力异常，语言沟通困难。", 62, "筛查阳性"),
          Report("r3", "2023-04-10", "PEP-3 心理教育量表", "认知发展滞后于同龄儿童约1.5年。", 0, "发展迟缓"),
          Report("r4", "2023-09-01", "SDS 抑郁自评", "情绪低落，睡眠障碍。", 58, "轻度抑郁")], // 暂时为空，可根据实际数据添加
      );
    }).toList();

    // 过滤和排序
    List<Patient> filteredList = patientList.where((p) {
      bool nameMatch = p.name.contains(_searchKey);
      bool genderMatch = _selectedGender == "全部" || p.gender == _selectedGender;
      bool riskMatch = _selectedRisks.isEmpty || p.risks.keys.any((r) => _selectedRisks.contains(r));
      return nameMatch && genderMatch && riskMatch;
    }).toList();

    filteredList.sort((a, b) => _sortByAgeAsc ? a.age.compareTo(b.age) : b.age.compareTo(a.age));

    return Scaffold(
      backgroundColor: AppStyle.bg,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(40, 50, 40, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text("患者管理中心", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppStyle.textMain)),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(right: 24),
                  child: ElevatedButton.icon(
                    onPressed: () async {
                        final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => AddPatientPage()));
                        if (result != null) {
                          // 添加成功，重新从数据库获取患者列表
                          await guineapig_dbListModel();
                        }
                      },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text("添加患者"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppStyle.primaryBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // 搜索和筛选部分放在一个大的白色带圆角的卡片中
            Container(
              decoration: AppStyle.cardDecoration,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 姓名搜索、年龄筛选和性别筛选在同一行
                  Row(
                    children: [
                      // 姓名搜索
                      Expanded(
                        flex: 4,
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: TextField(
                            onChanged: (v) => setState(() => _searchKey = v),
                            style: TextStyle(fontSize: 16, color: AppStyle.textMain),
                            decoration: InputDecoration(
                              hintText: "姓名搜索",
                              hintStyle: TextStyle(color: AppStyle.textSub),
                              prefixIcon: Icon(Icons.search, color: AppStyle.textSub),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // 年龄筛选
                      Expanded(
                        flex: 1,
                        child: InkWell(
                          onTap: () => setState(() => _sortByAgeAsc = !_sortByAgeAsc),
                          child: _buildHeaderButton(
                              child: Row(
                                children: [
                                  Text("年龄", style: TextStyle(fontWeight: FontWeight.bold, color: AppStyle.textMain)),
                                  const SizedBox(width: 4),
                                  Icon(_sortByAgeAsc ? Icons.arrow_upward : Icons.arrow_downward, size: 16, color: AppStyle.textSub)
                                ],
                              )
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // 性别筛选
                      Expanded(
                        flex: 1,
                        child: _buildHeaderButton(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedGender,
                              icon: Icon(Icons.arrow_drop_down, color: AppStyle.textSub),
                              style: TextStyle(color: AppStyle.textMain, fontWeight: FontWeight.bold),
                              onChanged: (String? newValue) {
                                setState(() => _selectedGender = newValue!);
                              },
                              items: <String>['全部', '男', '女'].map<DropdownMenuItem<String>>((String value) {
                                return DropdownMenuItem<String>(value: value, child: Text(value));
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // 风险筛选
                  Row(
                    children: [
                      Text("风险筛选：", style: TextStyle(color: AppStyle.textSub, fontWeight: FontWeight.w500)),
                      const SizedBox(width: 8),
                      _buildRiskFilterChip("ASD", RiskType.asd),
                      const SizedBox(width: 8),
                      _buildRiskFilterChip("抑 (Depression)", RiskType.depression),
                      const SizedBox(width: 8),
                      _buildRiskFilterChip("AD", RiskType.ad),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // 患者列表
            filteredList.isEmpty
                ? Center(child: Text("未找到相关患者", style: TextStyle(color: AppStyle.textSub)))
                : LayoutBuilder(
                    builder: (ctx, constraints) {
                      int cols = constraints.maxWidth > 800 ? 3 : 2;
                      double ratio = 2.7;
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: ratio,
                        ),
                        itemCount: filteredList.length,
                        itemBuilder: (ctx, idx) => _buildCleanCard(filteredList[idx]),
                      );
                    }
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderButton({required Widget child}) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }

  Widget _buildRiskFilterChip(String label, RiskType type) {
    bool isSelected = _selectedRisks.contains(type);
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedRisks.remove(type);
          } else {
            _selectedRisks.add(type);
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: isSelected ? kTagBg : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
                color: isSelected ? Colors.purple.withOpacity(0.5) : Colors.grey[300]!,
                width: 1
            )
        ),
        child: Text(
            label,
            style: TextStyle(
                fontSize: 13,
                color: isSelected ? Colors.purple[800] : kTextSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal
            )
        ),
      ),
    );
  }

  Widget _buildCleanCard(Patient p) {
    return Dismissible(
      key: Key(p.id),
      direction: DismissDirection.endToStart,
      dismissThresholds: const {
        DismissDirection.endToStart: 0.2, // 只需要滑动20%的宽度就会触发删除
      },
      background: Container(
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16.0),
        child: const Align(
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(Icons.delete, color: Colors.white),
              SizedBox(width: 8),
              Text('删除', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
      confirmDismiss: (direction) async {
        return await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('确认删除'),
            content: Text('确定要删除患者 ${p.name} 吗？'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('删除', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) {
        // 执行删除操作
        _deletePatient(p);
      },
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PatientDetailLevel2(patient: p))),
        child: Container(
          decoration: AppStyle.cardDecoration,
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              CircleAvatar(radius: 26, backgroundImage: NetworkImage(p.imageUrl), backgroundColor: Colors.grey[200]),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppStyle.textMain)),
                    const SizedBox(height: 4),
                    Text("${p.gender}, ${p.age}岁", style: TextStyle(fontSize: 13, color: AppStyle.textSub)),
                  ],
                ),
              ),
              Container(width: 1, height: 40, color: Colors.grey[200]),
              const SizedBox(width: 16),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: p.risks.entries.map((e) {
                  Color c = _getRiskColor(e.key);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_getRiskName(e.key), style: TextStyle(fontSize: 10, color: c, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 5),
                        Row(children: List.generate(5, (i) => Container(
                          margin: const EdgeInsets.only(right: 2),
                          width: 5, height: 5,
                          decoration: BoxDecoration(
                              color: i < e.value ? c : Colors.grey[200],
                              shape: BoxShape.circle
                          ),
                        ))),
                      ],
                    ),
                  );
                }).toList(),
              )
            ],
          ),
        ),
      ),
    );
  }

  // 删除患者
  void _deletePatient(Patient p) async {
    // 创建 SupabaseGuineapigVO 对象
    SupabaseGuineapigVO supabaseGuineapigVO = SupabaseGuineapigVO(id: p.id);
    
    // 调用删除接口
    var result = await EPStudioCtl.instance.supabaseCtl.dbDeleteModel(supabaseGuineapigVO);
    
    if (result.result) {
      // 删除成功，重新获取患者列表
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('患者删除成功')),
      );
      
      // 重新获取患者列表
      guineapig_dbListModel();
    } else {
      // 删除失败
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('删除失败')),
      );
    }
  }

  String _getRiskName(RiskType r) => r == RiskType.depression ? "抑" : r.toString().split('.').last.toUpperCase();
  Color _getRiskColor(RiskType r) {
    switch(r) {
      case RiskType.asd: return kAccentOrange;
      case RiskType.depression: return kAccentBlue;
      case RiskType.ad: return kAccentRed;
    }
  }
}

// ==========================================
// LEVEL 2: PATIENT DETAIL
// ==========================================

class PatientDetailLevel2 extends StatefulWidget {
  final Patient patient;
  const PatientDetailLevel2({super.key, required this.patient});

  @override
  State<PatientDetailLevel2> createState() => _PatientDetailLevel2State();
}

class _PatientDetailLevel2State extends State<PatientDetailLevel2> {
  String evaluationType = "evaluationClinicalScales";
  List reportLimitList = [];//限制最新三个
  List<DigitalPrescription> _prescriptions = []; // 患者的处方列表
  GlobalState _globalState = GlobalState.getInstance();
  int _totalGameTimeSeconds = 100; // 默认100秒

  List<EvaluationRecordsVO> prescriptionList = [];
  DateTime _selectedDate = DateTime.now(); // 当前选中的日期
  
  @override
  void initState() {
    super.initState();
    // 加载初始全局参数
    _loadGlobalParams();
    // 监听全局参数变化
    _globalState.addListener(_onGlobalStateChanged);
    
    // 原来的初始化代码
    listEvaluationRecord();
    String formattedDate = "${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}";
    listEvaluationPrescription(formattedDate);
  }
  
  // 更新选中的日期
  void updateSelectedDate(DateTime date) {
    setState(() {
      _selectedDate = date;
      String formattedDate = "${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}";
      listEvaluationPrescription(formattedDate);
    });
  }
  
  @override
  void dispose() {
    // 移除监听器
    _globalState.removeListener(_onGlobalStateChanged);
    super.dispose();
  }
  
  // 加载全局参数
  void _loadGlobalParams() async {
    final params = await _globalState.getGlobalParams();
    setState(() {
      _totalGameTimeSeconds = params['maxGameTimeSec'] as int? ?? 100;
    });
  }
  
  // 全局参数变化时的回调
  void _onGlobalStateChanged() {
    _loadGlobalParams();
  }

  //评估表
  listEvaluationRecord() async {
    if (widget.patient != null) {
      var res = await EPStudioCtl.instance.supabaseCtl.listPageEvaluationRecord(1,3,
          evaluationType : evaluationType,
          guineaPigIds: [widget.patient.id]
      );
      print("res : ${res}");
      if (res.result) {
        var recordList = res.data?.data;

        if (recordList != null && recordList.isNotEmpty) {
          List temp = [];
          for (var item in recordList) {
            try {
              print("item : ${item.toJSON()}");
              print("item.reportData : ${item.reportData}");
              if (item.reportData != null) {
                ReportModel reportModel = ReportModel.fromJson(item.reportData!);
                temp.add(reportModel);
              }
            } catch (e) {
              print("解析动作数据出错: $e");
            }
          }
          reportLimitList = temp.take(3).toList();
        }
      }

      // 合并本地SST行为学数据（无论云端是否有记录都执行）
      await _loadLocalSSTRecords();
      
    } else { //没有患者不做操作
      reportLimitList = [];
    }

    setState(() {
    });
  }
  
  /// 加载本地SST行为学数据记录
  Future<void> _loadLocalSSTRecords() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final sstDir = Directory('${directory.path}/sst_behavioral_records');
      
      if (!await sstDir.exists()) {
        print('⚠️ [Patient] SST本地记录目录不存在');
        return;
      }
      
      final files = await sstDir.list().where((f) => f.path.endsWith('.json')).toList();
      print('📂 [Patient] 发现 ${files.length} 个本地SST记录');
      
      for (final file in files) {
        try {
          final content = await File(file.path).readAsString();
          final data = jsonDecode(content) as Map<String, dynamic>;
          
          // 检查是否属于当前患者
          if (data['guinea_pig_id'] != widget.patient.id) {
            continue;
          }
          
          // 转换为ReportModel
          final reportModel = _convertSSTToReportModel(data);
          if (reportModel != null) {
            reportLimitList.insert(0, reportModel); // 插入到列表开头
          }
        } catch (e) {
          print('⚠️ [Patient] 读取SST文件失败: ${file.path}, 错误: $e');
        }
      }
      
      // 只保留最新的3条记录
      if (reportLimitList.length > 3) {
        reportLimitList = reportLimitList.take(3).toList();
      }
    } catch (e) {
      print('❌ [Patient] 加载本地SST记录失败: $e');
    }
  }
  
  /// 将SST本地数据转换为ReportModel
  ReportModel? _convertSSTToReportModel(Map<String, dynamic> sstData) {
    try {
      final summaryData = sstData['summary_data'] as Map<String, dynamic>? ?? {};
      
      return ReportModel(
        id: sstData['id']?.toString() ?? '',
        name: '停止信号任务 (SST)',
        type: 'SST',
        updateTime: DateTime.fromMillisecondsSinceEpoch(
          sstData['create_time'] as int? ?? DateTime.now().millisecondsSinceEpoch
        ).toString().substring(0, 19),
        totalScore: (summaryData['ssrtEstimated'] as num?)?.toDouble() ?? 0.0,
        maxScore: 1000.0, // SSRT的最大参考值
        severityLevel: _getSSRTLevel(summaryData['ssrtEstimated'] as num? ?? 0),
        desc: _generateSSTDescription(summaryData),
        color: _getSSRTColor(summaryData['ssrtEstimated'] as num? ?? 0),
        questionScores: [
          (summaryData['goAccuracy'] as num? ?? 0).toDouble(),
          (summaryData['stopSuccessRate'] as num? ?? 0).toDouble(),
          (summaryData['meanGoRt'] as num? ?? 0).toDouble(),
          (summaryData['ssrtEstimated'] as num? ?? 0).toDouble(),
        ],
        AIDesc: '',
      );
    } catch (e) {
      print('❌ [Patient] 转换SST数据失败: $e');
      return null;
    }
  }
  
  /// 根据SSRT值获取等级
  String _getSSRTLevel(num ssrt) {
    final ssrtValue = ssrt.toDouble();
    if (ssrtValue < 150) return '优秀';
    if (ssrtValue < 200) return '良好';
    if (ssrtValue < 250) return '正常';
    if (ssrtValue < 300) return '一般';
    return '需改善';
  }
  
  /// 生成SST描述
  String _generateSSTDescription(Map<String, dynamic> summaryData) {
    final goAccuracy = (((summaryData['goAccuracy'] as num?)?.toDouble() ?? 0.0) * 100).toStringAsFixed(1);
    final stopSuccessRate = (((summaryData['stopSuccessRate'] as num?)?.toDouble() ?? 0.0) * 100).toStringAsFixed(1);
    final meanGoRt = (summaryData['meanGoRt'] as num?)?.toDouble() ?? 0.0;
    final ssrt = (summaryData['ssrtEstimated'] as num?)?.toDouble() ?? 0.0;
    
    return 'Go正确率: ${goAccuracy}%, 停止成功率: ${stopSuccessRate}%, Go平均RT: ${meanGoRt.toStringAsFixed(0)}ms, SSRT: ${ssrt.toStringAsFixed(0)}ms';
  }
  
  /// 根据SSRT值获取颜色
  Color _getSSRTColor(num ssrt) {
    final ssrtValue = ssrt.toDouble();
    if (ssrtValue < 150) return const Color(0xFF34C759); // 绿色 - 优秀
    if (ssrtValue < 200) return const Color(0xFF007AFF); // 蓝色 - 良好
    if (ssrtValue < 250) return const Color(0xFFFF9500); // 橙色 - 正常
    if (ssrtValue < 300) return const Color(0xFFFFCC00); // 黄色 - 一般
    return const Color(0xFFFF3B30); // 红色 - 需改善
  }

  //处方表
  listEvaluationPrescription(String? nowTime) async {
    // 每次调用前先清空处方列表
    prescriptionList.clear();

    if (widget.patient != null) {
      var res = await EPStudioCtl.instance.supabaseCtl
          .listEvaluationRecord(evaluationType: "evaluationTask", guineaPigIds: [
        widget.patient!.id
      ], timeRange: [
        Triple("scheduled_start_time", null, nowTime),
        Triple("scheduled_end_time", nowTime, null)
      ]
        // timeRange: Triple("scheduled_start_time", startTime, endTime)
      );
      print("res 处方列表 : ${res}");
      if (res.result) {
        var recordList = res.data;

        if (recordList == null || (recordList != null && recordList.isEmpty) ) {
          return;
        }

        for (var item in recordList) {
          try {
            print("item : ${item.toJSON()}");
            print("item.configData : ${item.configData}");
            prescriptionList.add(item);
          } catch (e) {
            print("解析动作数据出错: $e");
          }
        }
      }
    } else { //没有患者不做操作
      prescriptionList = [];
    }

    setState(() {
    });
  }

  addEvaluationRecord(EvaluationRecordsVO recordsVO) async {
    var result = await EPStudioCtl.instance.supabaseCtl.addEvaluationRecord(recordsVO);
    print("result 添加处方: ${result}");
    if (result.result) {
      String datePart = "${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}";
      listEvaluationPrescription(datePart);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('保存成功')),
      );

      // setState(() {
      // });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('保存失败')),
      );
    }
  }

  // 处理删除处方
  Future<void> handleDeletePrescription(EvaluationRecordsVO prescription) async {
    // 显示确认对话框
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除处方'),
        content: const Text('确定要删除这个处方吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              // 找到处方在列表中的索引
              int index = prescriptionList.indexWhere((p) => p.id == prescription.id);
              if (index != -1) {
                // 调用删除方法
                await removeEvaluationRecord(index);
                // 刷新处方列表
                String datePart = "${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}";
                listEvaluationPrescription(datePart);
              }
              Navigator.pop(ctx);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  removeEvaluationRecord(int index) async {
    EvaluationRecordsVO recordsVO = prescriptionList[index];
    var result = await EPStudioCtl.instance.supabaseCtl.removeEvaluationRecord(recordsVO.id!);
    print("result 删除处方: ${result}");
    if (result.result) {
      prescriptionList.removeAt(index);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('删除成功')),
      );

      setState(() {
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('删除失败')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.patient.name)),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 300,
            decoration: BoxDecoration(
              color: kCardColor,
              border: Border(right: BorderSide(color: Colors.grey[300]!, width: 0.5)),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                CircleAvatar(radius: 50, backgroundImage: NetworkImage(widget.patient.imageUrl)),
                const SizedBox(height: 16),
                Text(widget.patient.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                Text("ID: ${widget.patient.id}", style: const TextStyle(color: kTextSecondary)),
                const SizedBox(height: 32),
                _buildInfoRow("性别", widget.patient.gender),
                _buildInfoRow("年龄", "${widget.patient.age}岁"),
                const Divider(height: 40),
                const Text("风险评估", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 16),
                ...widget.patient.risks.entries.map((e) => _buildRiskRow(e.key, e.value)),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildHeader("历史测评档案 (History)"),
                _buildReportHistoryList(),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("数字处方 (Prescription)", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ElevatedButton.icon(
                      onPressed: () {
                        // 显示添加处方对话框
                        showDialog(
                          context: context,
                          builder: (ctx) {
                            final TextEditingController _doctorNameController = TextEditingController();
                            final FocusNode _doctorNameFocusNode = FocusNode();
                            DateTime _startDate = DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0);
                            DateTime _endDate = DateTime.now().add(const Duration(days: 30)).copyWith(hour: 0, minute: 0, second: 0, millisecond: 0);
                            List<GameTask> _selectedTasks = [];
                            // 游戏列表数据（使用全局的taskItems）
                            final List<Map<String, dynamic>> games = taskItems;

                            // 对话框显示后自动将焦点设置到医生名称输入框
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _doctorNameFocusNode.requestFocus();
                            });
                            
                            // 使用StatefulBuilder来管理弹窗内的状态
                            return Dialog(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: StatefulBuilder(
                                builder: (BuildContext context, StateSetter setState) {
                                  // 使用类级别的_totalGameTimeSeconds变量
                                  int totalGameTimeSeconds = _totalGameTimeSeconds;
                                  
                                  // 监听全局参数变化
                                  GlobalState globalState = GlobalState.getInstance();
                                  globalState.addListener(() {
                                    setState(() {
                                      totalGameTimeSeconds = _totalGameTimeSeconds;
                                    });
                                  });
                                  
                                  return Container(
                                    width: MediaQuery.of(context).size.width * 0.5,
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // 标题和关闭按钮
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Text('添加处方', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                            IconButton(
                                              onPressed: () => Navigator.pop(ctx),
                                              icon: const Icon(Icons.close),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 20),
                                        
                                        // 医生名称输入
                                        Row(
                                          children: [
                                            const Text('医生名称', style: TextStyle(fontWeight: FontWeight.bold)),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: TextField(
                                                controller: _doctorNameController,
                                                focusNode: _doctorNameFocusNode,
                                                onTapOutside: (event) {
                                                  // 点击输入框外部时移除焦点
                                                  _doctorNameFocusNode.unfocus();
                                                },
                                                decoration: const InputDecoration(
                                                  hintText: '请输入医生名称',
                                                  border: OutlineInputBorder(),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 20),
                                        
                                        // 时间选择
                                        Row(
                                          children: [
                                            const Text('开始时间', style: TextStyle(fontWeight: FontWeight.bold)),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () async {
                                                  final DateTime? picked = await showDatePicker(
                                                    context: ctx,
                                                    initialDate: _startDate,
                                                    firstDate: DateTime.now(),
                                                    lastDate: DateTime.now().add(const Duration(days: 365)),
                                                  );
                                                  if (picked != null) {
                                                    setState(() {
                                                      _startDate = picked.copyWith(hour: 0, minute: 0, second: 0, millisecond: 0);
                                                    });
                                                  }
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.white,
                                                  foregroundColor: Colors.black,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(8),
                                                    side: const BorderSide(color: Colors.grey),
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    const Icon(Icons.calendar_today, size: 14),
                                                    const SizedBox(width: 8),
                                                    Text('${_startDate.year}-${_startDate.month.toString().padLeft(2, '0')}-${_startDate.day.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 12)),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 16),
                                            const Text('结束时间', style: TextStyle(fontWeight: FontWeight.bold)),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () async {
                                                  final DateTime? picked = await showDatePicker(
                                                    context: ctx,
                                                    initialDate: _endDate,
                                                    firstDate: _startDate,
                                                    lastDate: _startDate.add(const Duration(days: 365)),
                                                  );
                                                  if (picked != null) {
                                                    setState(() {
                                                      _endDate = picked.copyWith(hour: 0, minute: 0, second: 0, millisecond: 0);
                                                    });
                                                  }
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.white,
                                                  foregroundColor: Colors.black,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(8),
                                                    side: const BorderSide(color: Colors.grey),
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    const Icon(Icons.calendar_today, size: 14),
                                                    const SizedBox(width: 8),
                                                    Text('${_endDate.year}-${_endDate.month.toString().padLeft(2, '0')}-${_endDate.day.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 12)),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 20),
                                        
                                        // 选择游戏
                                        const Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text('选择游戏', style: TextStyle(fontWeight: FontWeight.bold)),
                                        ),
                                        const SizedBox(height: 12),
                                        Container(
                                          height: 200,
                                          child: SingleChildScrollView(
                                            child: Column(
                                              children: games.map((game) {
                                                GameTask gameTask = GameTask(game['title'] as String, totalGameTimeSeconds, game['sub']as String);
                                                bool isSelected = _selectedTasks.any((task) => task.name == game['title']);
                                                return GestureDetector(
                                                  onTap: () {
                                                    setState(() {
                                                      if (isSelected) {
                                                        _selectedTasks.removeWhere((task) => task.name == game['title']);
                                                      } else {
                                                        _selectedTasks.add(gameTask);
                                                      }
                                                    });
                                                  },
                                                  child: Container(
                                                    margin: const EdgeInsets.only(bottom: 12),
                                                    padding: const EdgeInsets.all(16),
                                                    decoration: BoxDecoration(
                                                      border: Border.all(
                                                        color: isSelected ? kAccentBlue : Colors.grey.shade300,
                                                        width: 1,
                                                      ),
                                                      borderRadius: BorderRadius.circular(8),
                                                      color: isSelected ? kAccentBlue.withOpacity(0.2) : Colors.white,
                                                    ),
                                                    child: Row(
                                                      children: [
                                                        Icon(game['icon'] as IconData, size: 20, color: game['color'] as Color),
                                                        const SizedBox(width: 12),
                                                        Expanded(
                                                          child: Column(
                                                            crossAxisAlignment: CrossAxisAlignment.start,
                                                            children: [
                                                              Text(game['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                                                              Text('${game['sub']} | ${totalGameTimeSeconds} s', style: const TextStyle(color: kTextSecondary, fontSize: 12)),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 24),
                                        
                                        // 确定按钮
                                        SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton(
                                            onPressed: () {
                                              // 检查必填项
                                              if (_doctorNameController.text.isEmpty) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(content: Text('请输入医生名称')),
                                                );
                                                return;
                                              }
                                              
                                              if (_selectedTasks.isEmpty) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(content: Text('请选择至少一个游戏')),
                                                );
                                                return;
                                              }

                                              final prescriptionId = 'Rx-${DateTime.now().millisecondsSinceEpoch}';
                                              // 创建新处方
                                              DigitalPrescription newPrescription = DigitalPrescription(
                                                id: prescriptionId,
                                                prescriber: _doctorNameController.text,
                                                startDate: _startDate,
                                                endDate: _endDate,
                                                tasks: _selectedTasks,
                                              );

                                              String id = StringUtil.uuid();
                                              String doctorName = _doctorNameController.text;
                                              String formattedDate = "${_startDate.year}-${_startDate.month.toString().padLeft(2, '0')}-${_startDate.day.toString().padLeft(2, '0')}";
                                              String formattedEndDate = "${_endDate.year}-${_endDate.month.toString().padLeft(2, '0')}-${_endDate.day.toString().padLeft(2, '0')}";
                                              // 构建tasks数组，包含_selectedTasks中元素的name
                                              List tasks = _selectedTasks.map((task) => task.name).toList();

                                              PrescriptionModel prescriptionModel = PrescriptionModel(
                                                  id: id,
                                                  name: doctorName,
                                                  num: prescriptionId,
                                                  startTime: formattedDate,
                                                  endTime: formattedEndDate,
                                                  scheduledStartTime: formattedDate,
                                                  scheduledEndTime: formattedEndDate,
                                                  scheduledDuration: 0,
                                                  desc: "",
                                                  tasks: tasks
                                              );

                                              EvaluationRecordsVO recordsVO = EvaluationRecordsVO(
                                                  id: id,
                                                  evaluationName : doctorName,
                                                  evaluationType: "evaluationTask",
                                                  subjects: {widget.patient.id : {}},
                                                  configData : prescriptionModel.toJson(),
                                                  startTime: formattedDate,
                                                  endTime: formattedEndDate,
                                                  scheduledStartTime: formattedDate,
                                                  scheduledDuration: 0,
                                                  scheduledEndTime: formattedEndDate
                                              );

                                              addEvaluationRecord(recordsVO);

                                              // 回调传递参数
                                              print('添加处方: ${newPrescription.id}');
                                              print('医生: ${newPrescription.prescriber}');
                                              print('开始时间: ${newPrescription.startDate}');
                                              print('结束时间: ${newPrescription.endDate}');
                                              print('游戏列表: ${newPrescription.tasks.map((t) => t.name).toList()}');
                                              
                                              // 关闭对话框
                                              Navigator.pop(ctx, newPrescription);
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: kAccentBlue,
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(vertical: 12),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                            ),
                                            child: const Text('确定'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }
                              ),
                            );
                          },
                        ).then((value) {
                          if (value != null) {
                            // 添加新处方到列表并更新UI
                            setState(() {
                              _prescriptions.add(value);
                            });
                          }
                        });
                      },
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('添加处方'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kAccentBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PrescriptionCardWithMiniCalendar(
                  prescriptions: _prescriptions, 
                  prescriptionList: prescriptionList,
                  onDateSelected: updateSelectedDate,
                  onDeletePrescription: handleDeletePrescription,
                ),
                // 依从性卡片已删除
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildHeader(String title) => Padding(padding: const EdgeInsets.only(bottom: 12, left: 4), child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)));
  Widget _buildInfoRow(String k, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(k, style: const TextStyle(color: kTextSecondary)), Text(v, style: const TextStyle(fontWeight: FontWeight.w600))]));
  Widget _buildRiskRow(RiskType r, int v) {
    String name = r == RiskType.asd ? "ASD" : (r == RiskType.ad ? "AD" : "抑郁");
    Color color = r == RiskType.asd ? kAccentOrange : (r == RiskType.ad ? kAccentRed : kAccentBlue);
    return Container(
      margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(name, style: TextStyle(color: color, fontWeight: FontWeight.bold)), Row(children: List.generate(5, (i) => Icon(Icons.star, size: 14, color: i < v ? color : Colors.white)))]),
    );
  }

  /// 根据 reportModel.type 在 scaleItems 或 taskItems 中查找对应图标和颜色，找不到则返回默认值
  Map<String, dynamic> _resolveReportIcon(ReportModel reportModel) {
    // 先从量表列表按 sub 匹配
    final fromScale = scaleItems.firstWhere(
      (e) => e['sub'] == reportModel.type,
      orElse: () => <String, dynamic>{},
    );
    if (fromScale.isNotEmpty) return fromScale;

    // 再从任务列表按 title 匹配
    final fromTask = taskItems.firstWhere(
      (e) => e['title'] == reportModel.name || e['sub'] == reportModel.type,
      orElse: () => <String, dynamic>{},
    );
    if (fromTask.isNotEmpty) return fromTask;

    // 默认：认知任务图标
    return {'icon': Icons.psychology_alt, 'color': Colors.blueGrey};
  }

  Widget _buildReportHistoryList() {
    if (reportLimitList.isEmpty) return const Card(color: kCardColor, child: Padding(padding: EdgeInsets.all(20), child: Text("暂无历史报告")));
    return Column(children: reportLimitList.map((report) {
      ReportModel reportModel = report;
      final iconMeta = _resolveReportIcon(reportModel);
      final IconData iconData = iconMeta['icon'] as IconData? ?? Icons.psychology_alt;
      final Color iconColor = iconMeta['color'] as Color? ?? Colors.blueGrey;
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ScaleReportDetailPage(report: report))),
          child: Card(
            color: kCardColor, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey[200]!)),
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20), child: Row(children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: iconColor.withOpacity(0.12), shape: BoxShape.circle), child: Icon(iconData, color: iconColor, size: 20)),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(reportModel.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 4), Text(reportModel.updateTime, style: const TextStyle(color: kTextSecondary, fontSize: 12))])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(reportModel.severityLevel, style: TextStyle(color: reportModel.color, fontWeight: FontWeight.bold)), const SizedBox(height: 4), const Row(children: [Text("查看详情", style: TextStyle(color: kTextSecondary, fontSize: 12)), Icon(Icons.chevron_right, size: 14, color: kTextSecondary)])])
            ])),
          ),
        ),
      );
    }).toList());
  }
}

// ==========================================
// CARD: PRESCRIPTION (With Mini Calendar) —— 已重写
// ==========================================

class PrescriptionCardWithMiniCalendar extends StatefulWidget {
  final List<DigitalPrescription> prescriptions;
  final List<EvaluationRecordsVO> prescriptionList;
  final Function(DateTime) onDateSelected;
  final Future<void> Function(EvaluationRecordsVO) onDeletePrescription;
  const PrescriptionCardWithMiniCalendar({super.key, required this.prescriptions, required this.prescriptionList, required this.onDateSelected, required this.onDeletePrescription});

  @override
  State<PrescriptionCardWithMiniCalendar> createState() => _PrescriptionCardWithMiniCalendarState();
}

class _PrescriptionCardWithMiniCalendarState extends State<PrescriptionCardWithMiniCalendar> {
  DateTime _currentMonth = DateTime.now();
  DateTime? _selectedDate;
  int _selectedPrescriptionIndex = 0; // 当前选中的处方索引
  int _totalGameTimeSeconds = 100; // 默认100秒

  GlobalState _globalState = GlobalState.getInstance();

  @override
  void initState() {
    super.initState();
    // 默认选中今天
    _selectedDate = DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0);
    // 加载初始全局参数
    _loadGlobalParams();
    // 监听全局参数变化
    _globalState.addListener(_onGlobalStateChanged);
  }
  
  @override
  void dispose() {
    // 移除监听器
    _globalState.removeListener(_onGlobalStateChanged);
    super.dispose();
  }
  
  // 加载全局参数
  void _loadGlobalParams() async {
    final params = await _globalState.getGlobalParams();
    setState(() {
      _totalGameTimeSeconds = params['maxGameTimeSec'] as int? ?? 100;
    });
  }
  
  // 全局参数变化时的回调
  void _onGlobalStateChanged() {
    _loadGlobalParams();
  }

  DateTime get firstDayOfMonth => DateTime(_currentMonth.year, _currentMonth.month, 1);
  DateTime get lastDayOfMonth => DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
  int get daysInMonth => lastDayOfMonth.day;
  int get firstDayWeekday => firstDayOfMonth.weekday;

  List<DateTime?> _getCalendarDays() {
    List<DateTime?> days = [];
    // 计算月初的空白天数（周一为1，周日为7）
    int leadingBlanks = (firstDayWeekday - 1) % 7;
    for (int i = 0; i < leadingBlanks; i++) {
      days.add(null);
    }
    // 添加月份的天数
    for (int day = 1; day <= daysInMonth; day++) {
      days.add(DateTime(_currentMonth.year, _currentMonth.month, day));
    }
    // 补全到6行7列（42个格子）
    while (days.length < 42) {
      days.add(null);
    }
    return days;
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      // 确保日期的时间部分是00:00:00，这样才能与处方的startDate和endDate进行正确比较
      _selectedDate = date.copyWith(hour: 0, minute: 0, second: 0, millisecond: 0);
      // 重置选中的处方索引，默认显示第一个处方
      _selectedPrescriptionIndex = 0;
      // 通知父组件日期被选中
      widget.onDateSelected(_selectedDate!);
    });
  }

  // 处理删除处方后的索引调整
  void _adjustSelectedIndexAfterDelete() {
    setState(() {
      // 检查处方列表是否为空
      if (widget.prescriptionList.isEmpty) {
        // 如果处方列表为空，设置索引为-1
        _selectedPrescriptionIndex = -1;
      } else {
        // 确保索引有效
        if (_selectedPrescriptionIndex < 0 || _selectedPrescriptionIndex >= widget.prescriptionList.length) {
          // 索引无效，选中第一个处方
          _selectedPrescriptionIndex = 0;
        }
        // 如果索引有效，保持不变
      }
    });
  }

  void _deletePrescription(EvaluationRecordsVO prescription, DateTime selectedDate) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除处方'),
        content: const Text('请选择删除范围：'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              // TODO: 实际删除逻辑（此处仅打印）
              print('【操作】删除处方 ${prescription.id} 从 $selectedDate 开始之后的所有任务');
              Navigator.pop(ctx);
            },
            child: const Text('删除后续所有'),
          ),
          TextButton(
            onPressed: () {
              print('【操作】仅跳过 $selectedDate 的任务（非真正删除处方）');
              Navigator.pop(ctx);
            },
            child: const Text('仅删今天'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final calendarDays = _getCalendarDays();

    return Card(
      color: kCardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                  width: 220,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
                          });
                        },
                        icon: const Icon(Icons.chevron_left, size: 18),
                      ),
                      Text('${_currentMonth.year}年${_currentMonth.month}月', style: const TextStyle(fontWeight: FontWeight.bold)),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
                          });
                        },
                        icon: const Icon(Icons.chevron_right, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: ['一', '二', '三', '四', '五', '六', '日']
                        .asMap()
                        .entries
                        .map((entry) {
                          int index = entry.key;
                          String day = entry.value;
                          return Container(
                            width: 26,
                            margin: index < 6 ? const EdgeInsets.only(right: 4) : null,
                            alignment: Alignment.center,
                            child: Text(day, style: const TextStyle(fontSize: 10, color: kTextSecondary)),
                          );
                        })
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    alignment: WrapAlignment.start,
                    children: calendarDays.map((date) {
                      if (date == null) {
                        return const SizedBox(width: 26, height: 26);
                      }
                      final isSelected = _selectedDate != null && _selectedDate!.year == date.year && _selectedDate!.month == date.month && _selectedDate!.day == date.day;
                      final hasPrescription = widget.prescriptions.any((p) => p.isActiveOn(date));
                      return GestureDetector(
                        onTap: () => _onDateSelected(date),
                        child: Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? kAccentBlue
                                : hasPrescription
                                ? kAccentBlue.withOpacity(0.1)
                                : Colors.transparent,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? null
                                : Border.all(color: Colors.grey.shade200, width: 0.5),
                          ),
                          child: Text(
                            '${date.day}',
                            style: TextStyle(
                              fontSize: 12,
                              color: isSelected ? Colors.white : kTextPrimary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(color: kAccentBlue.withOpacity(0.3), shape: BoxShape.circle)),
                      const SizedBox(width: 4),
                      const Text("有处方", style: TextStyle(fontSize: 10, color: kTextSecondary)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_selectedDate == null)
                    const Text("请选择一个日期查看处方", style: TextStyle(color: kTextSecondary, fontStyle: FontStyle.italic))
                  else if (widget.prescriptionList.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 60),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.calendar_today, size: 60, color: Colors.grey[300]),
                          const SizedBox(height: 16),
                          const Text("暂无处方，点击上方添加处方", style: TextStyle(color: kTextSecondary, fontSize: 16)),
                        ],
                      ),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 横向处方标签
                        SizedBox(
                          height: 40,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: widget.prescriptionList.length,
                            itemBuilder: (context, index) {
                              EvaluationRecordsVO prescription = widget.prescriptionList[index];
                              PrescriptionModel? prescriptionModel;
                              if (prescription.configData != null) {
                                prescriptionModel = PrescriptionModel.fromJson(prescription.configData!);
                              }

                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedPrescriptionIndex = index;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: _selectedPrescriptionIndex == index ? kAccentBlue : Colors.grey[100],
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '处方${index + 1}',
                                    style: TextStyle(
                                      color: _selectedPrescriptionIndex == index ? Colors.white : kTextPrimary,
                                      fontWeight: _selectedPrescriptionIndex == index ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        // 处方详情
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 检查是否有选中的处方
                                if (_selectedPrescriptionIndex >= 0 && _selectedPrescriptionIndex < widget.prescriptionList.length) ...[
                                  // 获取当前选中的处方及其模型
                                  ...(() {
                                    EvaluationRecordsVO prescription = widget.prescriptionList[_selectedPrescriptionIndex];
                                    PrescriptionModel? prescriptionModel;
                                    if (prescription.configData != null) {
                                      prescriptionModel = PrescriptionModel.fromJson(prescription.configData!);
                                    }
                                    
                                    List<Widget> widgets = [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text('处方编号: ${prescriptionModel?.num ?? '未知'}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                          IconButton(
                                            icon: const Icon(Icons.delete, color: kAccentRed, size: 18),
                                            onPressed: () async {
                                              // 调用回调函数删除处方
                                              await widget.onDeletePrescription(prescription);
                                              // 延迟一下，确保处方列表已经更新
                                              Future.delayed(const Duration(milliseconds: 100), () {
                                                // 调整选中的索引
                                                _adjustSelectedIndexAfterDelete();
                                              });
                                            },
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Text('开方医生 ${prescriptionModel?.name ?? '未知'}'),
                                      const SizedBox(height: 8),
                                      Text('有效日期 ${prescriptionModel?.scheduledStartTime ?? '未知'} 至 ${prescriptionModel?.scheduledEndTime ?? '未知'}'),
                                      const SizedBox(height: 16),
                                      const Text('训练内容:', style: TextStyle(fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 12),
                                    ];
                                    
                                    if (prescriptionModel != null && prescriptionModel.tasks != null) {
                                      widgets.addAll(prescriptionModel.tasks!.map((task) {
                                        // 从全局taskItems中查找对应的游戏信息
                                        Map<String, dynamic>? gameInfo;
                                        for (var item in taskItems) {
                                          if (item['title'] == task) {
                                            gameInfo = item;
                                            break;
                                          }
                                        }
                                        
                                        return Container(
                                          margin: const EdgeInsets.only(bottom: 12),
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: Colors.grey[50],
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            children: [
                                              // 圆圈
                                              Container(
                                                width: 20,
                                                height: 20,
                                                decoration: BoxDecoration(
                                                  border: Border.all(color: kAccentBlue, width: 1),
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              // 游戏名称和sub
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(task, style: const TextStyle(fontWeight: FontWeight.bold)),
                                                    if (gameInfo != null && gameInfo['sub'] != null)
                                                      Text(gameInfo['sub'] as String, style: const TextStyle(color: kTextSecondary, fontSize: 12)),
                                                  ],
                                                ),
                                              ),
                                              // 游戏时间
                                              Text('${_totalGameTimeSeconds}s', style: const TextStyle(color: kTextSecondary)),
                                            ],
                                          ),
                                        );
                                      }));
                                    } else {
                                      widgets.add(const Text('暂无训练内容', style: TextStyle(color: kTextSecondary)));
                                    }
                                    
                                    return widgets;
                                  }()),
                                ] else ...[
                                  // 没有选中的处方时显示的内容
                                  Container(
                                    padding: const EdgeInsets.symmetric(vertical: 40),
                                    alignment: Alignment.center,
                                    child: const Text('暂无处方', style: TextStyle(color: kTextSecondary)),
                                  ),
                                ]
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// LEVEL 3: REPORT DETAIL (保持不变)
// ==========================================

class ReportDetailLevel3 extends StatelessWidget {
  final Report report;
  const ReportDetailLevel3({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(report.title)),
      body: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: double.infinity, padding: const EdgeInsets.all(24), decoration: BoxDecoration(gradient: const LinearGradient(colors: [kAccentBlue, Color(0xFF4A90E2)]), borderRadius: BorderRadius.circular(kCardRadius), boxShadow: [BoxShadow(color: kAccentBlue.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("测评日期: ${report.date}", style: const TextStyle(color: Colors.white70)), const SizedBox(height: 8), Text("得分: ${report.score}", style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)), child: Text(report.level, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))])),
        const SizedBox(height: 24),
        const Text("详细分析 (Analysis)", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Card(color: kCardColor, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey[200]!)), child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text("摘要", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 8), Text(report.summary, style: const TextStyle(height: 1.5, color: Colors.black87)), const SizedBox(height: 20), const Divider(), const SizedBox(height: 20), const Text("能力雷达图", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 24), Center(child: Container(width: 200, height: 200, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.grey[100]!), color: Colors.grey[50]), child:  Stack(alignment: Alignment.center, children: [Icon(Icons.hexagon_outlined, size: 180, color: Colors.blue[50]), Icon(Icons.hexagon_outlined, size: 120, color: Colors.blue[100]), Icon(Icons.hexagon_outlined, size: 60, color: Colors.blue[200]), const Icon(Icons.show_chart, size: 100, color: kAccentBlue), const Text("Mock Chart", style: TextStyle(color: kAccentBlue, fontSize: 10))])))])))
      ])),
    );
  }
}

// ==========================================
// ADD PATIENT PAGE
// ==========================================

class AddPatientPage extends StatefulWidget {
  const AddPatientPage({super.key});

  @override
  State<AddPatientPage> createState() => _AddPatientPageState();
}

class _AddPatientPageState extends State<AddPatientPage> {
  final TextEditingController _nameController = TextEditingController();
  String _selectedGender = "男";
  DateTime _selectedDate = DateTime.now();

  //新增患者
  dbInsertModel(SupabaseGuineapigVO model) async {
    var result = await EPStudioCtl.instance.supabaseCtl.dbInsertModel(model);

    if (result.result) {
      // 保存成功后返回上一界面，携带成功标志
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('患者添加成功')),
      );

      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('添加失败')),
      );
    }
    print("新增患者 result : $result");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFBFD),
      appBar: AppBar(
        title: const Text("添加患者"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: const TextStyle(color: kTextPrimary, fontSize: 20, fontWeight: FontWeight.bold),
        iconTheme: const IconThemeData(color: kAccentBlue),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "患者基本信息",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kTextPrimary),
            ),
            const SizedBox(height: 32),
            
            // 姓名输入
            Card(
              color: kCardColor,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kCardRadius),
                side: BorderSide(color: Colors.black.withOpacity(0.05), width: 0.5),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("姓名", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kTextPrimary)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(fontSize: 16),
                      decoration: const InputDecoration(
                        hintText: "请输入患者姓名",
                        hintStyle: TextStyle(color: Colors.grey),
                        border: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.grey, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: kAccentBlue, width: 2),
                        ),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // 性别选择
            Card(
              color: kCardColor,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kCardRadius),
                side: BorderSide(color: Colors.black.withOpacity(0.05), width: 0.5),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("性别", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kTextPrimary)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildGenderOption("男"),
                        const SizedBox(width: 24),
                        _buildGenderOption("女"),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // 日期选择
            Card(
              color: kCardColor,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kCardRadius),
                side: BorderSide(color: Colors.black.withOpacity(0.05), width: 0.5),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("出生日期", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kTextPrimary)),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(1900),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() {
                            _selectedDate = picked;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey, width: 1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}",
                              style: const TextStyle(
                                fontSize: 16,
                                color: kTextPrimary,
                              ),
                            ),
                            const Icon(Icons.calendar_today, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 48),
            
            // 提交按钮
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kAccentBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                child: const Text("添加患者"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenderOption(String gender) {
    bool isSelected = _selectedGender == gender;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedGender = gender;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? kAccentBlue : Colors.grey,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          color: isSelected ? kAccentBlue.withOpacity(0.1) : Colors.transparent,
        ),
        child: Text(
          gender,
          style: TextStyle(
            fontSize: 16,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? kAccentBlue : kTextPrimary,
          ),
        ),
      ),
    );
  }

  int _calculateAge(DateTime birthDate) {
    DateTime today = DateTime.now();
    int age = today.year - birthDate.year;
    int month1 = today.month;
    int month2 = birthDate.month;
    if (month2 > month1) {
      age--;
    } else if (month1 == month2) {
      int day1 = today.day;
      int day2 = birthDate.day;
      if (day2 > day1) {
        age--;
      }
    }
    return age;
  }

  Future<void> _submitForm() async {
    if (_nameController.text.isEmpty) {
      _showErrorDialog("请输入患者姓名");
      return;
    }
    
    // 计算年龄
    int age = _calculateAge(_selectedDate);
    if (age < 0) {
      _showErrorDialog("请选择有效的出生日期");
      return;
    }

    var currentResult = await UserCtl.instance.currentUser();
    if (currentResult == null || currentResult.result != true || currentResult.data == null) {
      _showErrorDialog("未登录，无法新建患者，请检查网络后重启应用");
      return;
    }
    String teamId = (currentResult.data as UserVO).teamId;
    String creatorId = (currentResult.data as UserVO).account;

    // 生成随机头像
    //String randomSeed = _nameController.text + DateTime.now().millisecondsSinceEpoch.toString();
    //String avatarUrl = "https://api.dicebear.com/7.x/avataaars/png?seed=$randomSeed";

    var nowTime = base.DateUtils.dateToStr();
    var newId = StringUtil.uuid();
    
    var model = SupabaseGuineapigVO(
      id: newId,
      name: _nameController.text,
      gender: _selectedGender == "男" ? "M" : "F",
      age: age,
      teamId: teamId,
      creatorId: creatorId,
      createTime: nowTime,
      updateTime: nowTime,
      headImgUrl: null,
      deleteFlag: 0,
    );

    // ================= 👇 开始添加抓虫打印代码 👇 =================
    try {
      var payload = model.toJSON();
      print("====== 🚨 抓虫：准备发给数据库的真实数据 🚨 ======");
      print(payload);
      print("==================================================");
    } catch (e) {
      print("🚨 序列化 VO 失败: $e");
    }
    // ================= 👆 结束添加抓虫打印代码 👆 =================

    // 原来的插入操作，建议加上 await
    await dbInsertModel(model);
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('输入错误'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 4. SCALE REPORT DETAIL PAGE
// ==========================================

class ScaleReportDetailPage extends StatefulWidget {
  final ReportModel report;
  const ScaleReportDetailPage({super.key, required this.report});

  @override
  State<ScaleReportDetailPage> createState() => _ScaleReportDetailPageState();
}

class _ScaleReportDetailPageState extends State<ScaleReportDetailPage> {
  String analysisContent = '';
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    analysisContent = widget.report.AIDesc ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final ReportModel report = widget.report;
    final Color themeColor = report.color ?? Colors.blue;
    final String level = report.severityLevel ?? '';
    final String description = report.desc ?? '';
    final List<dynamic> questionScores = report.questionScores;

    return Scaffold(
      appBar: AppBar(
        title: const Text("测评报告详情"),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            // 分数展示卡片和折线图
            Row(
              children: [
                // 左侧分数展示卡片
                Expanded(
                  flex: 1,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: themeColor.withOpacity(0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          "总得分",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 140,
                              height: 140,
                              child: CircularProgressIndicator(
                                value: report.totalScore / report.maxScore,
                                strokeWidth: 12,
                                backgroundColor: Colors.grey[100],
                                valueColor: AlwaysStoppedAnimation<Color>(themeColor),
                                strokeCap: StrokeCap.round,
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "${report.totalScore}",
                                  style: TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold,
                                    color: themeColor,
                                    height: 1.0,
                                  ),
                                ),
                                Text(
                                  "/${report.maxScore}",
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[500],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: themeColor,
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: Text(
                            level,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // 右侧题目得分分布
                Expanded(
                  flex: 1,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: themeColor.withOpacity(0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          "题目得分分布",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          width: double.infinity,
                          height: 200,
                          child: ScaleScoreLineChart(questionScores, themeColor: themeColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // 说明文字
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.analytics_outlined, color: Colors.grey[800]),
                      const SizedBox(width: 8),
                      Text(
                        "结果解读",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (isLoading)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: themeColor),
                        const SizedBox(width: 12),
                        const Text("正在生成专业分析...", style: TextStyle(color: Colors.grey)),
                      ],
                    )
                  else if (analysisContent.isNotEmpty)
                    Text(
                      analysisContent,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.6,
                        color: Colors.grey[800],
                      ),
                    )
                  else
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.6,
                        color: Colors.grey[800],
                      ),
                    ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED), // Orange 50
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFCC80)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFFEA580C),
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              "重要免责声明",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFEA580C),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "本测评结果仅用于筛查和参考，不能作为正式诊断依据。如果您因相关症状感到痛苦，请务必前往专业医疗机构进行综合评估。",
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF9A3412), // Orange 900
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 分数折线图组件
class ScaleScoreLineChart extends StatelessWidget {
  final List<dynamic> scores;
  final Color themeColor;

  const ScaleScoreLineChart(this.scores, {super.key, required this.themeColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      child: CustomPaint(
        painter: ScaleLineChartPainter(
          scores: scores,
          themeColor: themeColor,
        ),
      ),
    );
  }
}

class ScaleLineChartPainter extends CustomPainter {
  final List<dynamic> scores;
  final Color themeColor;

  ScaleLineChartPainter({required this.scores, required this.themeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final double width = size.width;
    final double height = size.height;
    final double padding = 40;
    final double chartWidth = width - padding * 2;
    final double chartHeight = height - padding * 2;

    // 绘制坐标轴
    final Paint axisPaint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 2;

    // X轴
    canvas.drawLine(
      Offset(padding, height - padding),
      Offset(width - padding, height - padding),
      axisPaint,
    );

    // Y轴
    canvas.drawLine(
      Offset(padding, padding),
      Offset(padding, height - padding),
      axisPaint,
    );

    // 绘制Y轴刻度和标签
    final TextPainter textPainter = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );

    // 计算最大分数值
    int maxScoreValue = scores.isNotEmpty ? scores.reduce((a, b) => a > b ? a : b) : 1;
    if (maxScoreValue == 0) maxScoreValue = 1;

    // 绘制Y轴刻度和标签
    for (int i = 0; i <= maxScoreValue; i++) {
      final double y = height - padding - (i / maxScoreValue) * chartHeight;
      canvas.drawLine(
        Offset(padding - 5, y),
        Offset(padding, y),
        axisPaint,
      );

      textPainter.text = TextSpan(
        text: "$i",
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 12,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(padding - 25, y - textPainter.height / 2),
      );
    }

    // 绘制X轴刻度和标签
    for (int i = 0; i < scores.length; i++) {
      final double x = padding + (i / (scores.length - 1)) * chartWidth;
      canvas.drawLine(
        Offset(x, height - padding),
        Offset(x, height - padding + 5),
        axisPaint,
      );

      textPainter.text = TextSpan(
        text: "${i + 1}",
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 12,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, height - padding + 10),
      );
    }

    // 绘制Y轴单位标签
    textPainter.text = TextSpan(
      text: "分数",
      style: TextStyle(
        color: Colors.grey[600],
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(padding - 30, padding - 30),
    );

    // 绘制X轴单位标签
    textPainter.text = TextSpan(
      text: "题目数量",
      style: TextStyle(
        color: Colors.grey[600],
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(width - padding - textPainter.width / 2, height - padding + 30),
    );

    // 绘制数据线
    final Paint linePaint = Paint()
      ..color = themeColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    // 绘制点
    final Paint pointPaint = Paint()
      ..color = themeColor
      ..style = PaintingStyle.fill;

    final double pointRadius = 4;

    // 绘制连线
    for (int i = 0; i < scores.length - 1; i++) {
      final double x1 = padding + (i / (scores.length - 1)) * chartWidth;
      final double y1 = height - padding - (scores[i] / maxScoreValue) * chartHeight;
      final double x2 = padding + ((i + 1) / (scores.length - 1)) * chartWidth;
      final double y2 = height - padding - (scores[i + 1] / maxScoreValue) * chartHeight;

      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), linePaint);
    }

    // 绘制数据点
    for (int i = 0; i < scores.length; i++) {
      final double x = padding + (i / (scores.length - 1)) * chartWidth;
      final double y = height - padding - (scores[i] / maxScoreValue) * chartHeight;

      canvas.drawCircle(Offset(x, y), pointRadius, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
