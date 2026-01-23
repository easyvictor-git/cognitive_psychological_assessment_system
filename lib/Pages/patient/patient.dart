import 'package:flutter/material.dart';
import 'dart:math';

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
  final int minMinutes;
  final String type;
  GameTask(this.name, this.minMinutes, this.type);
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
    return !date.isBefore(startDate) && !date.isAfter(endDate);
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

  @override
  Widget build(BuildContext context) {
    List<Patient> filteredList = _mockPatients.where((p) {
      bool nameMatch = p.name.contains(_searchKey);
      bool genderMatch = _selectedGender == "全部" || p.gender == _selectedGender;
      bool riskMatch = _selectedRisks.isEmpty || p.risks.keys.any((r) => _selectedRisks.contains(r));
      return nameMatch && genderMatch && riskMatch;
    }).toList();

    filteredList.sort((a, b) => _sortByAgeAsc ? a.age.compareTo(b.age) : b.age.compareTo(a.age));

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("患者管理中心",
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: kTextPrimary)
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: TextField(
                            onChanged: (v) => setState(() => _searchKey = v),
                            style: const TextStyle(fontSize: 16),
                            decoration: const InputDecoration(
                              hintText: "姓名搜索",
                              hintStyle: TextStyle(color: Colors.grey),
                              prefixIcon: Icon(Icons.search, color: Colors.grey),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      _buildHeaderButton(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedGender,
                            icon: const Icon(Icons.arrow_drop_down, color: Colors.black54),
                            style: const TextStyle(color: kTextPrimary, fontWeight: FontWeight.bold),
                            onChanged: (String? newValue) {
                              setState(() => _selectedGender = newValue!);
                            },
                            items: <String>['全部', '男', '女'].map<DropdownMenuItem<String>>((String value) {
                              return DropdownMenuItem<String>(value: value, child: Text(value));
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      InkWell(
                        onTap: () => setState(() => _sortByAgeAsc = !_sortByAgeAsc),
                        child: _buildHeaderButton(
                            child: Row(
                              children: [
                                const Text("年龄", style: TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(width: 4),
                                Icon(_sortByAgeAsc ? Icons.arrow_upward : Icons.arrow_downward, size: 16, color: Colors.grey)
                              ],
                            )
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text("风险筛选：", style: TextStyle(color: kTextSecondary, fontWeight: FontWeight.w500)),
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
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Divider(height: 1, color: Color(0xFFEEEEEE)),
            ),
            Expanded(
              child: Container(
                color: const Color(0xFFFAFAFA),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                child: filteredList.isEmpty
                    ? Center(child: Text("未找到相关患者", style: TextStyle(color: Colors.grey[400])))
                    : LayoutBuilder(
                    builder: (ctx, constraints) {
                      int cols = constraints.maxWidth > 800 ? 3 : 2;
                      double ratio = 2.7;
                      return GridView.builder(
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
              ),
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
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PatientDetailLevel2(patient: p))),
      child: Card(
        color: kCardColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kCardRadius),
          side: BorderSide(color: Colors.black.withOpacity(0.05), width: 0.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              CircleAvatar(radius: 26, backgroundImage: NetworkImage(p.imageUrl), backgroundColor: Colors.grey[200]),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text("${p.gender}, ${p.age}岁", style: const TextStyle(fontSize: 13, color: kTextSecondary)),
                  ],
                ),
              ),
              Container(width: 1, height: 36, color: Colors.grey[200]),
              const SizedBox(width: 12),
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
                _buildHeader("数字处方 (Prescription)"),
                PrescriptionCardWithMiniCalendar(prescriptions: _mockPrescriptions),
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

  Widget _buildReportHistoryList() {
    if (widget.patient.reports.isEmpty) return const Card(color: kCardColor, child: Padding(padding: EdgeInsets.all(20), child: Text("暂无历史报告")));
    return Column(children: widget.patient.reports.map((report) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportDetailLevel3(report: report))),
          child: Card(
            color: kCardColor, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey[200]!)),
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20), child: Row(children: [
              Container(padding: const EdgeInsets.all(10), decoration: const BoxDecoration(color: Color(0xFFEBF5FF), shape: BoxShape.circle), child: const Icon(Icons.assignment_outlined, color: kAccentBlue, size: 20)),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(report.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 4), Text(report.date, style: const TextStyle(color: kTextSecondary, fontSize: 12))])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(report.level, style: const TextStyle(color: kAccentOrange, fontWeight: FontWeight.bold)), const SizedBox(height: 4), const Row(children: [Text("查看详情", style: TextStyle(color: kTextSecondary, fontSize: 12)), Icon(Icons.chevron_right, size: 14, color: kTextSecondary)])])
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
  const PrescriptionCardWithMiniCalendar({super.key, required this.prescriptions});

  @override
  State<PrescriptionCardWithMiniCalendar> createState() => _PrescriptionCardWithMiniCalendarState();
}

class _PrescriptionCardWithMiniCalendarState extends State<PrescriptionCardWithMiniCalendar> {
  DateTime _currentMonth = DateTime.now();
  DateTime? _selectedDate;

  DateTime get firstDayOfMonth => DateTime(_currentMonth.year, _currentMonth.month, 1);
  DateTime get lastDayOfMonth => DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
  int get daysInMonth => lastDayOfMonth.day;
  int get firstDayWeekday => firstDayOfMonth.weekday;

  List<DateTime?> _getCalendarDays() {
    List<DateTime?> days = [];
    int leadingBlanks = (firstDayWeekday - 1) % 7;
    for (int i = 0; i < leadingBlanks; i++) {
      days.add(null);
    }
    for (int day = 1; day <= daysInMonth; day++) {
      days.add(DateTime(_currentMonth.year, _currentMonth.month, day));
    }
    while (days.length < 42) {
      days.add(null);
    }
    return days;
  }

  List<DigitalPrescription> _getActivePrescriptionsForDate(DateTime date) {
    return widget.prescriptions.where((p) => p.isActiveOn(date)).toList();
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      _selectedDate = date;
    });
  }

  void _deletePrescription(DigitalPrescription prescription, DateTime selectedDate) {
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
    final activePrescriptions = _selectedDate != null ? _getActivePrescriptionsForDate(_selectedDate!) : [];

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
              width: 180,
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
                            _selectedDate = null;
                          });
                        },
                        icon: const Icon(Icons.chevron_left, size: 18),
                      ),
                      Text('${_currentMonth.year}年${_currentMonth.month}月', style: const TextStyle(fontWeight: FontWeight.bold)),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
                            _selectedDate = null;
                          });
                        },
                        icon: const Icon(Icons.chevron_right, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: ['一', '二', '三', '四', '五', '六', '日']
                        .map((d) => Text(d, style: const TextStyle(fontSize: 10, color: kTextSecondary)))
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: calendarDays.map((date) {
                      if (date == null) {
                        return const SizedBox(width: 24, height: 24);
                      }
                      final isSelected = _selectedDate != null && _selectedDate == date;
                      final hasPrescription = widget.prescriptions.any((p) => p.isActiveOn(date));
                      return GestureDetector(
                        onTap: () => _onDateSelected(date),
                        child: Container(
                          width: 24,
                          height: 24,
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
                  else if (activePrescriptions.isEmpty)
                    Text("${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')} 无处方", style: const TextStyle(color: kTextSecondary))
                  else
                    ...activePrescriptions.map((prescription) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('处方 #${prescription.id}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: kAccentRed, size: 18),
                                    onPressed: () => _deletePrescription(prescription, _selectedDate!),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text.rich(TextSpan(children: [
                                const TextSpan(text: '开方人: ', style: TextStyle(fontWeight: FontWeight.bold)),
                                TextSpan(text: prescription.prescriber),
                              ])),
                              Text.rich(TextSpan(children: [
                                const TextSpan(text: '生效日期: ', style: TextStyle(fontWeight: FontWeight.bold)),
                                TextSpan(text: '${prescription.startDate.toLocal().toIso8601String().split('T')[0]}'),
                              ])),
                              Text.rich(TextSpan(children: [
                                const TextSpan(text: '到期日期: ', style: TextStyle(fontWeight: FontWeight.bold)),
                                TextSpan(text: '${prescription.endDate.toLocal().toIso8601String().split('T')[0]}'),
                              ])),
                              const SizedBox(height: 12),
                              const Text('任务内容:', style: TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              ...prescription.tasks.map((task) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.play_circle_outline, size: 16, color: kAccentBlue),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(task.name)),
                                      Text('${task.minMinutes} min', style: const TextStyle(color: kTextSecondary)),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      );
                    }),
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