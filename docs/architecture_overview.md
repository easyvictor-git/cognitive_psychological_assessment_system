# 认知心理评估系统 - 代码框架与架构说明文档

> **相关文档**：[docs/README.md](README.md) · [PARADIGMS_MASTER_README.md](PARADIGMS_MASTER_README.md) · [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md) · [参考资料.md](参考资料.md)

## 1. 项目概述

**核心功能**：本系统是一个面向临床心理学和认知神经科学领域的数字化评估平台，集成认知心理范式测评、临床量表评估、脑电信号同步采集与AI智能分析功能。

**运行平台**：跨平台Flutter应用，支持Android、iOS及桌面端（Windows/macOS/Linux）。

**核心技术栈**：
- **前端框架**：Flutter 3.x + Dart
- **状态管理**：Provider (ChangeNotifier模式)
- **路由管理**：GoRouter 声明式路由
- **硬件SDK**：EPStudio SDK（脑电设备连接与数据采集）
- **本地存储**：SharedPreferences（参数持久化）
- **AI分析**：LangChain + 通义千问大模型
- **UI组件**：Material 3 + Cupertino 混合设计

---

## 2. 核心目录结构

```
lib/
├── main.dart                          # 应用入口，全局依赖注入与主题配置
├── Routers/
│   └── router.dart                    # GoRouter路由表配置，定义所有页面路由
├── States/
│   └── global_state.dart              # 全局状态管理，设备连接、Mock模式、参数存储
├── Pages/
│   ├── config.dart                    # 测评总控台，游戏参数统一配置面板
│   ├── difficulty.dart                # 难度等级调整算法工具函数
│   ├── game_difficulty_manager.dart   # 游戏难度管理器（连续难度值算法）
│   ├── stroop.dart                    # Stroop色词干扰范式（配置+游戏+报告）
│   ├── nback.dart                     # N-Back工作记忆范式（配置+游戏+报告）
│   ├── gonogo.dart                    # Go/No-Go抑制控制范式（配置+游戏+报告）
│   ├── dotprobe.dart                  # Dot-Probe注意偏向范式
│   ├── card.dart                      # 记忆翻牌视觉工作记忆范式
│   ├── igt.dart                       # Iowa赌博决策范式
│   ├── tmt.dart                       # Trail Making Test执行功能范式
│   ├── wcst.dart                      # WCST卡片分类认知灵活性范式
│   ├── fert.dart                      # 面部表情情绪识别范式
│   ├── match.dart                     # 拾光相册配对训练游戏
│   ├── mole.dart                      # 打地鼠反应速度训练游戏
│   ├── puzzle.dart                    # 拾光拼图空间认知训练
│   ├── schulte.dart                   # 九宫寻序注意力训练
│   ├── sudou.dart                     # 数独逻辑推理训练
│   ├── Setings/
│   │   └── task_settings.dart         # 任务设置页面
│   ├── ClinicalScale/                 # 临床量表评估模块
│   │   ├── scale_phq9.dart            # PHQ-9抑郁症筛查量表
│   │   ├── scale_gad7.dart            # GAD-7焦虑症筛查量表
│   │   ├── scale_ad8.dart             # AD8早期痴呆筛查量表
│   │   ├── scale_mmse.dart            # MMSE精神状态检查量表
│   │   ├── scale_moca.dart            # MoCA蒙特利尔认知评估量表
│   │   ├── scale_aq10.dart            # AQ10孤独症谱系筛查（简版）
│   │   ├── scale_aq50.dart            # AQ50孤独症谱系筛查（完整版）
│   │   ├── scale_hamd.dart            # HAMD汉密尔顿抑郁量表
│   │   ├── scale_hama.dart            # HAMA汉密尔顿焦虑量表
│   │   ├── scale_dars.dart            # DARS快感缺失评定量表
│   │   ├── scale_panas.dart           # PANAS正性负性情感量表
│   │   ├── scale_qids.dart            # QIDS-SR16抑郁症状快速量表
│   │   ├── scale_sai.dart             # S-AI状态焦虑量表
│   │   ├── scale_bis.dart             # BIS/BAS行为抑制/激活系统量表
│   │   └── scale_mchatr.dart          # M-CHAT婴幼儿孤独症筛查量表
│   └── Patient/
│       └── patient.dart               # 患者管理相关页面
├── Model/
│   ├── prescription_model.dart        # 处方数据模型
│   └── report_model.dart              # 测评报告数据模型
├── Widget/
│   ├── device_manager.dart            # 脑电设备管理组件（扫描/连接/状态显示）
│   └── commom_tip.dart                # 通用提示弹窗组件
├── Colors/
│   └── app_style.dart                 # 全局样式定义（颜色、阴影、卡片装饰）
└── Common/
    ├── Algorithms/
    │   └── paradigm_analyzer.dart     # 认知范式AI分析器（LangChain集成）
    ├── StreamManagement/
    │   └── stream_management.dart     # 数据流管理基础类
    └── Utils/
        └── request_permission.dart    # 权限请求工具（蓝牙/定位）

assets/                                  # 静态资源目录
├── images/                              # 图片资源
└── resource/                            # 其他资源文件

pubspec.yaml                             # 项目依赖配置
analysis_options.yaml                    # Dart静态分析配置
```

---

## 3. 核心模块与组件拆解

### 3.1 UI 与前端呈现

| 层级 | 负责文件 | 功能说明 |
|------|----------|----------|
| **主框架** | `lib/main.dart` | `MainDashboard` 提供四栏导航（评估中心/数字疗法/系统设置/患者管理），使用`Row+Container`布局实现左侧导航+右侧内容的经典医疗软件界面 |
| **范式页面** | `lib/Pages/{paradigm}.dart` | 每个范式包含四个阶段：①`ConfigPage`参数配置 → ②`InstructionPage`教程说明 → ③`GameEngine`游戏主界面 → ④`ResultPage`结果报告 |
| **量表页面** | `lib/Pages/ClinicalScale/` | 各临床量表采用独立的Wizard向导式界面，支持题目导航、进度保存和结果计算 |
| **配置面板** | `lib/Pages/config.dart` | 测评总控台`AdminDashboardApp`，提供全局参数配置和组合测试方案编排 |
| **设备卡片** | `lib/Widget/device_manager.dart` | `DeviceManager`组件显示EEG设备连接状态、信号强度、电量，支持设备扫描与连接 |

**关键UI模式**：
- 所有范式采用统一的设计系统（`AppStyle`类定义卡片阴影、圆角、主色调）
- 游戏界面使用`WillPopScope`拦截返回键防止误触退出
- 响应式布局通过`LayoutBuilder`实现屏幕适配

---

### 3.2 范式逻辑引擎

**范式实现架构（以Stroop为例）**：

```
StroopPage (StatelessWidget 入口)
    └── StroopConfigPage (有状态配置页)
            └── StroopInstructionPage (教程说明)
                    └── StroopGamePage (游戏引擎核心)
                            └── StroopResultPage (结果报告)
```

**核心控制逻辑位置**：

| 范式 | 核心逻辑文件 | 关键类/函数 | 职责说明 |
|------|-------------|-------------|----------|
| **Stroop** | `stroop.dart` | `_StroopGamePageState` | 刺激生成（字色冲突控制）、响应计时（`AnimationController`倒计时）、难度进阶（连续答对2题升级） |
| **N-Back** | `nback.dart` | `NBackGameEngine` | 九宫格刺激呈现、N步匹配判断、信号检测论指标计算（Hit/Miss/FA/CR） |
| **Go/No-Go** | `gonogo.dart` | `ClinicalGameEngine` | 刺激类型概率控制（Go/No-Go比例）、抑制控制判断、冲动错误统计 |
| **通用难度** | `game_difficulty_manager.dart` | `GameDifficultyManager` | 连续难度值算法（0-1范围），支持多维度权重配置（如`[0.5, 0.3, 0.2]`），自动计算整数等级映射 |

**自适应难度机制**：
- 所有范式共享`GameDifficultyManager`类管理难度等级
- 支持三维度动态调整（如刺激时间、任务类型、刺激间隔）
- 升级条件：连续答对2题且超过基础题目数（默认10题）

---

### 3.3 数据与硬件接口

**脑电设备连接层**：

| 组件 | 位置 | 核心功能 |
|------|------|----------|
| **设备管理** | `Widget/device_manager.dart` | 蓝牙扫描（`startScanDevices`）、设备连接（`connect`/`disconnect`）、自动重连定时器（5秒间隔） |
| **数据流监听** | `States/global_state.dart` | 订阅`EPStudioSdkFlutter.instance.dataStream`接收脑电数据包，订阅`msgStream`接收设备状态消息 |
| **Mock模式** | `States/global_state.dart` | `MockDataEvent`/`MockMsgEvent`模拟脑电信号（250Hz正弦波+噪声），用于无硬件调试 |

**EEG 录制与 Trial 级对齐**：

```dart
// 会话级录制（SDK 写 EDF/CSV，并在 event.edf 记 START_RECORD/STOP_RECORD）
await RecordManager.instance.safeStartRecord();
// … 游戏循环：postFrameCallback 记 onset → 导出行为学 JSON（startTime/triggerTime/rt + 帧补偿）
await RecordManager.instance.safeStopRecord();
```

- **Trial 级 ERP 锁时**：行为学 JSON 的 Unix ms 时间戳 + EEG CSV 的 `timestamp_ms` 后处理对齐（见 `docs/EEG_TRIAL_ALIGNMENT_README.md`、`docs/DATA_STORAGE_README.md` §12）。
- **不使用** 范式内 `eventAdd` / 已废弃的 `sendEvent`；`event.edf` 由 SDK 维护，不作为本 App 范式 trial 主索引。

**关键数据类型**：
- `EPData`：脑电数据包（包含5通道采样点、时间戳、包序号）
- `DeviceInfo`：设备信息（MAC地址、连接状态、电量、信号强度RSSI）
- `GlobalInfo`：全局状态（扫描中、连接状态、当前场景）

---

### 3.4 数据持久化

**本地存储策略**：

| 数据类型 | 存储位置 | 读写方法 | 说明 |
|----------|----------|----------|------|
| **游戏参数** | SharedPreferences | `GlobalState.saveGameParams()` / `loadGameParams()` | 每个范式独立Key（如`'stroop'`、`'nback'`），JSON序列化存储 |
| **全局配置** | SharedPreferences | `common_params` Key | 存储总时间、总题数、难度进阶开关等跨范式通用配置 |
| **设备ID** | SharedPreferences | `common_params_deviceId` Key | 上次连接设备的MAC地址，用于自动重连 |
| **患者数据** | Supabase后端 | `EPStudioCtl.instance.supabaseCtl` | 患者档案存储在云端数据库 |

**数据模型类**：
- `PrescriptionModel`（`Model/prescription_model.dart`）：处方任务数据
- `ReportModel`（`Model/report_model.dart`）：测评报告数据（含AI分析结果）

**AI分析接口**：
- `CognitiveParadigmAnalyzer`（`Common/Algorithms/paradigm_analyzer.dart`）
- 集成LangChain调用通义千问模型生成临床分析报告
- 支持13种认知范式和12种临床量表的智能解读

---

## 4. 核心数据流转（Data Flow）

### 4.1 完整实验流程数据流

```
┌─────────────────────────────────────────────────────────────────────┐
│                         一次完整实验流程                              │
└─────────────────────────────────────────────────────────────────────┘

1. 【参数配置阶段】
   用户操作 → ConfigPage读取SharedPreferences加载历史参数 
   → 用户调整难度等级 → 点击"开始测评"
   → 验证设备连接状态（globalState.isDeviceConnected）
   → 跳转InstructionPage

2. 【实验准备阶段】
   InstructionPage加载全局设置（是否显示说明）
   → 用户点击"开始"
   → RecordManager.safeStartRecord() 【会话级 EEG 录制开始】
   → 跳转GameEngine

3. 【刺激呈现-响应阶段】（循环）
   GameEngine._nextTrial()
   → 生成刺激参数（随机/自适应算法）
   → UI渲染刺激（setState + addPostFrameCallback 记录 onset）
   → 启动计时器（AnimationController）
   → 用户响应（点击按钮/超时）
   → 记录TrialLog（反应时、正确性、epoch 时间戳；导出时帧补偿）
   → 难度管理器评估是否升级（GameDifficultyManager.adjustDifficulty）
   → 进入下一轮

4. 【实验结束阶段】
   达到总题数/时间限制 → _finishGame()
   → RecordManager.safeStopRecord() 【会话级录制结束】
   → 行为学 JSON 落盘/上传（trial 级时间戳供 EEG 对齐）
   → 统计数据（正确率、平均RT、信号检测指标）
   → 跳转ResultPage显示报告
   → 可选：调用AI分析生成临床解读
```

### 4.2 全局状态管理架构

```
GlobalState (单例模式 - ChangeNotifier)
│
├── 设备状态管理
│   ├── devicesList: List<DeviceInfo>        // 扫描到的设备列表
│   ├── globalInfo: GlobalInfo               // 连接/采集全局状态
│   ├── isMockMode: bool                     // Mock模式开关
│   └── 方法: startScanDevices(), connect(), disconnect()
│
├── 参数存储接口
│   ├── saveGameParams(gameName, params)     // 保存范式参数
│   ├── loadGameParams(gameName, defaults)   // 加载范式参数
│   └── getGlobalParams()                    // 获取通用配置
│
└── Mock数据生成（调试用）
    ├── mockDataStream: StreamController     // 模拟脑电数据流
    ├── _mockDataTimer: Timer                // 250Hz数据生成定时器
    └── _generateMockData()                  // 正弦波+噪声生成
```

---

## 5. 扩展指南

### 5.1 开发全新实验范式

**步骤1：创建范式文件**
在 `lib/Pages/` 下新建 `{paradigm_name}.dart`，遵循以下结构：

```dart
// 1. 配置页面（可选，支持从Setting进入参数配置）
class XxxConfigPage extends StatefulWidget { }

// 2. 教程说明页面
class XxxInstructionPage extends StatefulWidget { }

// 3. 游戏引擎（核心）
class XxxGameEngine extends StatefulWidget {
  final int maxDuration;      // 从全局参数传入
  final int maxTrials;        // 从全局参数传入
  final bool isAdaptive;      // 自适应开关
  final XxxParams startParams; // 自定义参数对象
}

// 4. 结果报告页面
class XxxResultPage extends StatelessWidget {
  final List<XxxTrialLog> logs; // 试次日志列表
}

// 5. 数据类定义
class XxxParams { 
  // 定义难度参数（如刺激时长、刺激类型等）
}

class XxxTrialLog {
  // 定义单次试次记录字段（反应时、正确性、难度等）
}
```

**步骤2：注册路由**
在 `lib/Routers/router.dart` 的 `GoRouter` 配置中添加：

```dart
GoRoute(
  path: '/xxx_instruction_page',
  builder: (BuildContext context, GoRouterState state) {
    final parameter = state.extra as Map;
    return XxxInstructionPage(/* 解析参数 */);
  },
),
```

**步骤3：添加到主菜单**
在 `lib/main.dart` 的 `taskItems` 列表中添加：

```dart
final List<Map<String, dynamic>> taskItems = [
  // ... 其他任务
  {
    'title': '新范式名称',
    'route': '/xxx_instruction_page',
    'sub': '功能描述',
    'time': 5,
    'icon': Icons.your_icon,
    'color': Colors.yourColor,
  },
];
```

**步骤4：实现难度管理（推荐）**
继承或使用 `GameDifficultyManager`：

```dart
// 在GameEngine中初始化
_difficultyManager = GameDifficultyManager(
  maxLevels: [8, 4, 3],           // 三个维度的最大等级
  weights: [0.5, 0.3, 0.2],       // 各维度权重
  initialLevels: [1, 1, 1],       // 初始等级
);

// 答对后升级
_difficultyManager.adjustDifficulty(1, 0.05); // 方向1=升级，调整幅度5%
_currentLevels = _difficultyManager.currentLevels; // 获取新等级
```

**步骤5：集成 EEG 录制与 Trial 时间戳**
```dart
// 会话级录制
await RecordManager.instance.safeStartRecord();
// 每个 trial：addPostFrameCallback 记录 onset，结束导出 JSON（含帧补偿字段）
await RecordManager.instance.safeStopRecord();
```
详见 `docs/EEG_TRIAL_ALIGNMENT_README.md`；勿在范式内依赖 `event.edf` trial 码。

**步骤6：添加AI分析支持（可选）**
在 `lib/Common/Algorithms/paradigm_analyzer.dart` 的 `_initCognitiveParadigms()` 中注册新范式：

```dart
_paradigms['Paradigms-XXX'] = CognitiveParadigm(
  id: 'Paradigms-XXX',
  chineseName: '新范式中文名',
  category: '认知领域',
  scientificDescription: '科学原理描述...',
  indexDescriptions: {
    'Metric1': '指标1说明',
    'Metric2': '指标2说明',
  },
  interpretationGuidelines: {
    '优秀': '标准描述',
    '异常': '标准描述',
  },
);
```

---

### 5.2 开发新临床量表

在 `lib/Pages/ClinicalScale/` 下新建 `scale_xxx.dart`，参考现有量表结构：

- 实现题目列表数据结构（题目文本、选项、分值）
- 实现计分逻辑（部分量表有特殊计分规则如反向计分）
- 实现结果分级（轻度/中度/重度）
- 在 `lib/main.dart` 的 `scaleItems` 列表中注册
- 在 `router.dart` 中添加独立路由（或使用MaterialPageRoute直接跳转）

---

## 附录：关键依赖包

| 包名 | 用途 |
|------|------|
| `epstudio_sdk_flutter` | 脑电设备SDK（数据采集、设备管理） |
| `epstudio_ctl_flutter` | EPStudio控制层（Supabase、用户管理） |
| `go_router` | 声明式路由导航 |
| `provider` | 状态管理 |
| `shared_preferences` | 本地键值存储 |
| `flutter_easyloading` | 全局Loading提示 |
| `langchain` / `langchain_openai` | AI分析框架 |
| `permission_handler` | 权限管理（蓝牙/定位） |

---

*文档生成时间：2026年3月27日*
*架构版本：v1.0*
