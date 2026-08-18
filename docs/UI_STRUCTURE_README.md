# UI 结构说明文档

> **综合报告页**：见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)。

> **面向 Agent / 后续开发者**
>
> 本文档描述 App 的完整界面层级、每个界面的功能职责，以及 UI 与功能逻辑的耦合点（Controller / GlobalState / SDK 调用位置）。
> **修改 UI 前请务必阅读对应节的"功能耦合点"，确保 UI 重构时功能代码同步迁移，避免只改样式忘改逻辑。**

---

## 目录

1. [应用入口与全局框架](#1-应用入口与全局框架)
2. [主框架：左侧导航 + 五大页面](#2-主框架左侧导航--五大页面)
   - 2.1 [评估中心 AssessmentPage](#21-评估中心-assessmentpage)
   - 2.2 [数字疗法 TrainingPage](#22-数字疗法-trainingpage)
   - 2.3 [系统设置 AdminPage](#23-系统设置-adminpage)
   - 2.4 [患者管理 DashboardLevel1](#24-患者管理-dashboardlevel1)
   - 2.5 [蓝牙监测 BluetoothPage](#25-蓝牙监测-bluetoothpage)
3. [设置子页面：TaskSettings](#3-设置子页面-tasksettings)
4. [测评总控台：AdminDashboardApp](#4-测评总控台-admindashboardapp)
5. [认知任务范式（详细子流程）](#5-认知任务范式详细子流程)
   - 5.1 [通用范式流程约定](#51-通用范式流程约定)
   - 5.2 [颜色密码 StroopPage](#52-颜色密码-strooppage)
   - 5.3 [闪电定位器 DotProbePage](#53-闪电定位器-dotprobepage)
   - 5.4 [记忆寻宝图 CardPage](#54-记忆寻宝图-cardpage)
   - 5.5 [幸运挑战 IgtPage](#55-幸运挑战-igtpage)
   - 5.6 [信号守卫 GonogoPage](#56-信号守卫-gonogopage)
   - 5.7 [停止信号任务 SSTPage](#57-停止信号任务-sstpage)
   - 5.8 [时空回响 NBackPage](#58-时空回响-nbackpage)
   - 5.9 [数字字母迷宫 TMTPage](#59-数字字母迷宫-tmtpage)
   - 5.10 [情绪识别 FertPage](#510-情绪识别-fertpage)
   - 5.11 [秘密规则 WCSTMainController](#511-秘密规则-wcstmaincontroller)
   - 5.12 [恐惧图片 FearImagePage](#512-恐惧图片-fearimagepage)
6. [数字疗法小游戏（直接进入）](#6-数字疗法小游戏直接进入)
7. [临床量表 ClinicalScale](#7-临床量表-clinicalscale)
8. [患者管理子页面](#8-患者管理子页面)
9. [共用 Widget](#9-共用-widget)
10. [路由索引速查表](#10-路由索引速查表)

---

## 1. 应用入口与全局框架

```
lib/main.dart
  └─ main()
       ├─ EPStudioCtl.instance.init()          // EEG 控制台 SDK 初始化
       ├─ UserCtl.instance.login(...)           // 登录
       ├─ EPStudioSdkFlutter.instance.init()   // EEG 数据 SDK 初始化
       └─ runApp(DoctorPadApp())
```

**`DoctorPadApp`**（`lib/main.dart`）

- `StatefulWidget`，持有 EEG 数据流订阅（`dataStream` / `msgStream`）。
- `initState` 调用 `globalState.initMockMode()` 读取 Mock 开关持久值；调用 `_setupDataStreams()` 根据 Mock 开关选择真实 SDK 或虚拟数据流。
- `build` 返回 `MaterialApp.router`，路由配置在 `lib/Routers/router.dart`，初始路由 `/` 对应 `MainDashboard`。

**功能耦合点**
| 功能 | 代码位置 |
|---|---|
| EEG 数据流接入 / Mock 切换 | `DoctorPadApp._setupDataStreams()` `lib/main.dart:201` |
| 全局 Provider 注入 | `MultiProvider` `lib/main.dart:258` |
| 路由表 | `lib/Routers/router.dart` |

---

## 2. 主框架：左侧导航 + 五大页面

**`MainDashboard`**（`lib/main.dart:298`）

布局：水平 `Row`
- **左侧 80px 导航栏**：5 个圆角图标按钮（`_buildNavItem`），选中时背景变 `primaryBlue`，切换 `_selectedIndex`。
- **右侧内容区**：顶部 Header（标题 + 患者胶囊选择器），下方 `Expanded` 展示 `currentPages[_selectedIndex]`。

| `_selectedIndex` | 标题 | 页面 Widget |
|---|---|---|
| 0 | 评估中心 | `AssessmentPage` |
| 1 | 数字疗法 | `TrainingPage` |
| 2 | 系统设置 | `AdminPage` |
| 3 | 患者管理 | `DashboardLevel1`（隐藏顶部 Header）|
| 4 | 蓝牙监测 | `BluetoothPage` |

**患者胶囊**：点击时若已选患者则取消选择，否则弹出 `_showPatientDialog()`（搜索 + 列表选择）。选中患者后调用 `GuineaPigCtl.instance.setCurrentGuineaPigCache(id)` 写入 SDK 缓存，同时更新 `_currentPatient` 本地状态。

**功能耦合点**
| 功能 | 代码位置 |
|---|---|
| 患者选择写入 SDK 缓存 | `GuineaPigCtl.instance.setCurrentGuineaPigCache` `lib/main.dart:498` |
| 启动前检查患者是否选中 | `_ensurePatientSelected` `lib/main.dart:365` |
| 从 Supabase 拉取患者列表 | `_fetchPatientList()` `lib/main.dart:322` |

---

### 2.1 评估中心 AssessmentPage

**文件**：`lib/main.dart:660`  
**类型**：`StatelessWidget`，接收 `onCheckPatient` 回调。

**布局**（`SingleChildScrollView` + `Column`）：
```
AssessmentPage
├─ Expert Protocols 横向滚动卡片（3张：抑郁症筛查包、阿尔兹海默筛查、自闭症评估）
│    └─ onTap → onCheckPatient()（需要先选患者才能继续）
├─ 临床量表 (Clinical Scales) Wrap 列表（15个量表 Tile）
│    └─ onTap → 直接 Navigator.push 到对应量表页（无需路由参数）
└─ 认知任务 (Cognitive Tasks) Wrap 列表（11个任务 Tile）
     └─ onTap → 先 loadGameParams → context.push(route, extra: params)
```

**临床量表 → 量表页 映射**（`lib/main.dart:780`）

| 量表 title | 跳转目标 |
|---|---|
| PHQ-9 | `PHQ9App` |
| GAD-7 | `GAD7App` |
| MMSE | `MMSEAssessmentPage` |
| MoCA | `MoCAAssessmentPage` |
| M-CHAT | `MChatAssessmentPage` |
| AQ10 | `AQ10App` |
| AQ50 | `AQ50App` |
| AD8 | `AD8App` |
| HAMD | `HAMDApp` |
| HAMA | `HAMAApp` |
| DARS | `DARSApp` |
| PANAS | `PANASApp` |
| QIDS-SR16 | `QIDSSR16App` |
| S-AI | `SAIApp` |
| BIS/BAS | `BisBasApp` |

**认知任务 Tile 点击流程**（`lib/main.dart:887`）：
1. `globalState.updateFromSetting(false)` → 标记为"正式评估"模式（非设置预览）
2. `loadGameParams(key, defaultParams)` → 从 SharedPreferences 读取上次保存的参数
3. `context.push(route, extra: params)` → 携带参数跳转

**功能耦合点**
| 功能 | 代码位置 |
|---|---|
| 临床量表入口（按 title switch）| `lib/main.dart:780-885` |
| 认知任务参数加载（switch-case）| `lib/main.dart:899-1016` |
| `fromSetting` 标志（影响范式内流程）| `GlobalState.updateFromSetting()` |

---

### 2.2 数字疗法 TrainingPage

**文件**：`lib/main.dart:1058`  
**类型**：`StatelessWidget`，接收 `onCheckPatient` 回调。

**布局**：`ListView` + 三张 `_buildMedicalCard` 卡片

| 模块名 | 类别 | 包含任务 |
|---|---|---|
| 光合作用 (Photosynthesis) | 情绪干预 | CBM 认知偏差矫正、ABM 积极关注训练（暂无跳转）|
| 社交罗盘 (Social Compass) | 社交认知 | 面部情绪解码、ToM 情境推演（暂无跳转）|
| 脑力工坊 (Brain Workshop) | 执行功能康复 | N-Back、海马体空间导航、双重任务干扰、拾光相册、打地鼠、拾光拼图、九宫寻序、数独 |

**脑力工坊游戏入口**（`lib/main.dart:1226-1252`）：点击拾光相册/打地鼠/拾光拼图/九宫寻序/数独时，`globalState.updateFromSetting(false)` 后直接 `Navigator.push` 到对应 Page；其他任务点击仍调用 `onCheckPatient()` 占位。

**功能耦合点**
| 功能 | 代码位置 |
|---|---|
| 小游戏直接跳转（无需选患者）| `lib/main.dart:1224-1252` |

---

### 2.3 系统设置 AdminPage

**文件**：`lib/main.dart:1319`  
**类型**：`StatefulWidget`，接收 `currentPlayer` 和 `onPatientChanged` 回调。

**布局**（`ListView`）：
```
AdminPage
├─ SESSION DATA 组
│    ├─ Active Patient → 点击弹出患者选择对话框（同 MainDashboard._showPatientDialog）
│    ├─ Severity Index → 显示 currentPlayer.severityRating（静态展示）
│    └─ Task Settings → context.push("/task_settings")
└─ DATA EXPORT 组
     ├─ Export to CSV → 占位（暂未实现）
     └─ Share Report → 占位（暂未实现）
```

**功能耦合点**
| 功能 | 代码位置 |
|---|---|
| 跳转 TaskSettings | `lib/main.dart:1406` |
| 患者切换 | `GuineaPigCtl.instance.setCurrentGuineaPigCache` |

---

### 2.4 患者管理 DashboardLevel1

**文件**：`lib/Pages/Patient/patient.dart:209`  
**类型**：`StatefulWidget`

**布局**（`SingleChildScrollView`）：
```
DashboardLevel1
├─ 顶部标题栏（"患者管理中心" + 新建患者按钮）
├─ 筛选工具栏（搜索框 TextField + 性别单选 + 年龄排序 + 风险标签筛选）
└─ 患者卡片列表（GridView / ListView，每张卡片展示姓名、年龄、性别、风险评级、报告条目）
     └─ 点击卡片 → 进入 PatientDetailPage（患者详情+报告列表）
```

**数据来源**：`initState` 调用 `guineapig_dbListModel()` → Supabase 查询 `t_guineapig` 表 → 写入 `GlobalStates.instance.guineaPig`（供 MainDashboard 和其他页面使用）。

**功能耦合点**
| 功能 | 代码位置 |
|---|---|
| 拉取患者列表 | `EPStudioCtl.instance.supabaseCtl.dbListModel` `patient.dart:232` |
| 新建患者 | `Navigator.push → AddPatientPage` `patient.dart:322` |
| 全局患者缓存 | `GlobalStates.instance.guineaPig` |

---

### 2.5 蓝牙监测 BluetoothPage

**文件**：`lib/Pages/bluetooth_page.dart`  
**类型**：`StatefulWidget`

**布局**：
```
BluetoothPage
├─ 顶部：DeviceManager Widget（扫描/连接/断开设备）
└─ 底部（占2/3高度）：实时 EEG 示波器
     ├─ 频道选择下拉（deviceId--channelId 格式）
     ├─ 暂停/恢复按钮
     ├─ Y轴量程调节（幅值 ±μV）
     └─ LineChart（fl_chart）实时滚动波形
```

**功能耦合点**
| 功能 | 代码位置 |
|---|---|
| 设备扫描连接 | `DeviceManager` Widget `lib/Widget/device_manager.dart` |
| 实时 EEG 数据 | `GlobalState.dataList` / `GlobalState.devicesList` |
| 波形图渲染 | `fl_chart LineChart` `bluetooth_page.dart` |

---

## 3. 设置子页面：TaskSettings

**路由**：`/task_settings`  
**文件**：`lib/Pages/Setings/task_settings.dart`  
**入口**：AdminPage → "Task Settings" 列表项

**布局**（`SingleChildScrollView`）：
```
TaskSettings
├─ 认知任务设置 Wrap（9个任务 Tile，点击进入各范式的设置/配置页）
│    └─ onTap → GlobalState.updateFromSetting(true); context.push(route)
│         ⚠️ fromSetting=true：范式内只显示配置页，保存后返回，不直接进行评估
└─ 全局调控 Card
     ├─ SwitchListTile "是否出报告"
     │    └─ GlobalState.saveGameParams('common_params', {exportReport: ...})
     ├─ SwitchListTile "虚拟调试模式 (Mock Mode)"
     │    └─ GlobalState.toggleMockMode(v)
     │    └─ 展开状态：显示 Mock 设备参数说明卡片
     └─ ListTile "测评总控台" → context.push('/admin_dashboard')
```

**TaskSettings 任务列表**（仅9个，不含停止信号任务/WCST/TMT的部分）：

| Tile 标题 | 路由 | 范式 |
|---|---|---|
| Stroop | `/stroop` | StroopPage |
| Dot-Probe | `/dot_probe` | DotProbePage |
| 记忆翻牌 | `/card` | CardPage |
| IGT 决策 | `/igt` | IgtPage |
| Go/No-Go | `/gonogo` | GonogoPage |
| N-Back | `/nback` | NBackPage |
| 连线测试 | 无路由 | （占位）|
| 情绪识别 | `/fert` | FertPage |
| 恐惧图片 | `/fear_image` | FearImagePage |

**功能耦合点**
| 功能 | 代码位置 |
|---|---|
| fromSetting 标志（进入设置模式）| `GlobalState.updateFromSetting(true)` `task_settings.dart:263` |
| Mock 模式开关 | `GlobalState.toggleMockMode(v)` `task_settings.dart:167` |
| 全局参数保存 | `GlobalState.saveGameParams('common_params', ...)` `task_settings.dart:113` |

---

## 4. 测评总控台：AdminDashboardApp

**路由**：`/admin_dashboard`  
**文件**：`lib/Pages/config.dart`  
**入口**：TaskSettings → "测评总控台"

高级配置页面，提供各范式参数的精细化设置与组合测试方案（Combo）配置。

---

## 5. 认知任务范式（详细子流程）

### 5.1 通用范式流程约定

大多数带 EEG 采集的认知范式遵循以下四阶段流程：

```
fromSetting=true                    fromSetting=false
     │                                     │
     ▼                                     ▼
[ConfigView 配置页]             [ConfigView 配置页（只读预览）]
     │                                     │
     │ 保存参数（SharedPrefs）              │ 直接载入 SharedPrefs 参数
     │                                     │
     └─────────── [SelectionView / TutorialView 教学/选择页] ──────────
                                           │
                                  [GameEngine 游戏主引擎]
                                  ├─ RecordManager.safeStartRecord()
                                  ├─ postFrameCallback → DateTime.now() 记录 onset
                                  ├─ 导出 JSON：startTime/triggerTime（+帧补偿）← Trial 级 EEG 对齐
                                  └─ [ReportView 结果报告页]
                                       ├─ Controller.saveToLocal()
                                       ├─ Controller.saveToRecordingFolder()
                                       └─ Controller.uploadToCloud()
```

**关键全局状态**
| 字段 | 含义 | 设置位置 |
|---|---|---|
| `GlobalState.fromSetting` | true=仅配置，false=正式评估 | `updateFromSetting()` |
| `GlobalState.isMockMode` | Mock EEG 模式 | `toggleMockMode()` |
| `GlobalState.currentGuineaPig` | 当前选中患者 | `GuineaPigCtl.setCurrentGuineaPigCache()` |

---

### 5.2 颜色密码 StroopPage

**路由**：`/stroop`（设置入口）、`/stroop_instruction_page`（正式评估入口）  
**文件**：`lib/Pages/stroop.dart`

```
StroopPage（设置/配置）
  └─ 配置参数：startLevel, colorCount, conflictRate
       └─ context.push('/stroop_instruction_page', extra: params)
            └─ StroopInstructionPage（教学页）
                 └─ StroopGamePage（游戏页）
                      └─ 报告
```

---

### 5.3 闪电定位器 DotProbePage

**路由**：`/dot_probe`、`/dot_probe_instruction_page`  
**文件**：`lib/Pages/dotprobe.dart`

```
DotProbePage（设置）
  └─ 配置：level, stimDuration, responseWindow, probeOpacity, isDiscrTask, maxDuration, maxTrials, adaptiveEnabled
       └─ DotProbeInstructionPage（教学）
            └─ 游戏主体
```

---

### 5.4 记忆寻宝图 CardPage

**路由**：`/card`、`/card_instruction_page`  
**文件**：`lib/Pages/card.dart`

```
CardPage（设置）
  └─ 配置：currentLevels [level_a, level_b]
       └─ CardInstructionPage(params)
            └─ 游戏主体
```

---

### 5.5 幸运挑战 IgtPage

**路由**：`/igt`、`/igt_instruction_page`  
**文件**：`lib/Pages/igt.dart`

```
IgtPage（设置）
  └─ 配置：selectedPresetIndex(-1=自定义), customClarity, maxTrials=100, useAdaptive
       └─ InstructionPage(config: IgtGameConfig)
            └─ IGT 游戏主体（100 次翻牌决策）
                 └─ 报告（igt_rpt.dart）
```

---

### 5.6 信号守卫 GonogoPage

**路由**：`/gonogo`、`/gonogo_tutorial_view`  
**文件**：`lib/Pages/gonogo.dart`

```
GonogoPage（设置）
  └─ 配置：stimulusDurationMs, goProportion, imageSimilarity, maxDuration, maxTrials, isAdaptive
       └─ GonogoTutorialView（教学+演示）
            └─ 游戏主体
```

---

### 5.7 停止信号任务 SSTPage

**路由**：`/sst`（设置入口）、`/sst_configuration_view`（正式评估入口，均指向 `SSTPage`）、`/sst_tutorial_view`  
**文件**：`lib/Pages/sst_game.dart`

```
SSTPage
  ├─ fromSetting=true  → SSTConfigView（配置页）
  │                         ├─ 刺激间隔、SSD 初始值、Go/Stop 比例等参数
  │                         ├─ 保存 → SharedPrefs('sst_params')
  │                         └─ 跳转 /sst_tutorial_view
  └─ fromSetting=false → 直接载入参数 → SSTConfigView（只读）→ /sst_tutorial_view
                                                                    └─ SSTTutorialView(config)
                                                                         └─ SSTGameEngine
                                                                              ├─ RecordManager.safeStartRecord()
                                                                              ├─ postFrameCallback → _stimulusOnsetTime / _stopSignalOnsetTime
                                                                              ├─ _calculateReportData() → JSON startTime/triggerTime/rt（帧补偿）
                                                                              └─ SSTReportView
                                                                                   └─ SSTBehaviorController
                                                                                        ├─ saveToLocal()
                                                                                        ├─ saveToRecordingFolder()
                                                                                        └─ uploadToCloud()
```

**关键参数**（SharedPrefs key: `sst_params`）：刺激持续时间、SSD 初始值、Go/Stop Trial 比例、最大 Trial 数等。

**Trial 级 EEG 对齐**（详见 `docs/EEG_TRIAL_ALIGNMENT_README.md`）：不使用 SDK `event.edf` trial 码；以 JSON epoch ms 与 CSV `timestamp_ms` 对齐。

**时间戳精度处理**（详见 `docs/SST_TRIAL_README.md`）：
- 使用 `WidgetsBinding.instance.addPostFrameCallback` 内的 `DateTime.now()` 记录 onset
- 输出 JSON 时加 `_frameCompensationMs` 补偿

**功能耦合点**
| 功能 | 代码位置 |
|---|---|
| 帧补偿计算 | `_detectRefreshRate()` `sst_game.dart:749` |
| Stimulus Onset 记录 | `addPostFrameCallback` `sst_game.dart:903` |
| Stop Signal Onset 记录 | `addPostFrameCallback` `sst_game.dart:943` |
| 报告数据生成+补偿应用 | `_calculateReportData()` `sst_game.dart:1146` |
| 数据持久化 | `SSTBehaviorController` `lib/Controller/sst_behavior_controller.dart` |

---

### 5.8 时空回响 NBackPage

**路由**：`/nback`、`/tutorial_view`  
**文件**：`lib/Pages/nback.dart`

```
NBackPage（设置）
  └─ 配置：nValue, ISI, stimulusType(文字/图片/声音), maxDuration, maxTrials, isAdaptive
       └─ TutorialView(startParams, maxDuration, maxTrials, isAdaptive)
            └─ N-Back 游戏主体（序列判断：是否与N步前相同）
                 └─ 报告（nback_rpt.dart）
```

---

### 5.9 数字字母迷宫 TMTPage

**路由**：`/tmt`、`/tmt_instruction_page`  
**文件**：`lib/Pages/tmt.dart`

```
TMTPage（设置）
  └─ 配置：startLevel(A/B型), maxDuration, maxTrials, adaptiveEnabled
       └─ TMTInstructionPage(config: TMTGameConfig)
            └─ 游戏主体（点击连线，数字→字母→数字…顺序）
```

---

### 5.10 情绪识别 FertPage

**路由**：`/fert`、`/fert_instruction_page`  
**文件**：`lib/Pages/fert.dart`

```
FertPage（设置）
  └─ 配置：startLevel(1-5), difficultyFactor, maxDuration, maxTrials, isAdaptive, usePresetLevel
       └─ FertInstructionPage(config: AppConfig)
            └─ 游戏主体（Ekman 面部表情识别）
```

---

### 5.11 秘密规则 WCSTMainController

**路由**：`/wcst`、`/wcst_instruction_page`（均指向 `WCSTMainController`）  
**文件**：`lib/Pages/wcst.dart`

```
WCSTMainController
  ├─ fromSetting=true  → WCST 配置页
  └─ fromSetting=false → WCST 教学/游戏
                              └─ 游戏主体（Wisconsin Card Sorting Test）
                                   └─ 报告
```

---

### 5.12 恐惧图片 FearImagePage

**路由**：`/fear_image`  
**文件**：`lib/Pages/fear_image_task.dart`  
**Controller**：`lib/Controller/fear_image_controller.dart`

```
FearImagePage
  ├─ fromSetting=true  → FearImageConfigView（设置页）
  │                         ├─ stimulusDurationMs（图片显示时长，Slider）
  │                         ├─ interStimulusMs（间隔/注视点时长，Slider）
  │                         ├─ countJointFear（关节恐惧图片数量，1-20）
  │                         ├─ countGeneralFear（一般恐惧图片数量，1-20）
  │                         ├─ countNeutral（中性图片数量，1-20）
  │                         └─ 保存 → SharedPrefs('fear_image_params')
  └─ fromSetting=false → FearImageConfigView（只读预览）
                              └─ "下一步" → FearImageSelectionView（关节类型选择）
                                               ├─ 单选：踝关节 (ankle) / 膝关节 (knee)
                                               └─ "开始" → FearImageGameEngine
                                                              ├─ _loadImages()（预加载/precacheImage）
                                                              ├─ RecordManager.safeStartRecord()
                                                              ├─ 逐 Trial 循环：
                                                              │    ├─ 显示注视点 → postFrameCallback → fixationOnsetRaw
                                                              │    └─ 显示图片  → postFrameCallback → stimulusOnsetRaw
                                                              ├─ postFrameCallback → fixationOnset/stimulusOnset（JSON，帧补偿）
                                                              └─ FearImageReportView
                                                                   └─ FearImageController
                                                                        ├─ saveToLocal()
                                                                        ├─ saveToRecordingFolder()
                                                                        └─ uploadToCloud()
```

**图片资源目录**（`pubspec.yaml` 已注册）：
```
assets/images/踝膝恐惧/ankle sprain/   ← 踝关节恐惧 (20张)
assets/images/踝膝恐惧/knee sprain/    ← 膝关节恐惧 (20张)
assets/images/踝膝恐惧/一般恐惧/        ← 通用恐惧 (20张，两套复用)
assets/images/踝膝恐惧/一般照片/        ← 中性图片 (20张，两套复用)
```

**播放顺序**（固定，不随机）：
- 踝关节套：`ankle sprain(N张)` → `一般恐惧(N张)` → `一般照片(N张)`
- 膝关节套：`knee sprain(N张)` → `一般恐惧(N张)` → `一般照片(N张)`

**Trial 级 EEG 对齐**：`fixationOnset` / `stimulusOnset`（epoch ms，帧补偿）；与 SST 相同，**不依赖** `event.edf`（`_sendMarker` 为注释占位，勿参考）。

**功能耦合点**
| 功能 | 代码位置 |
|---|---|
| 图片预加载 | `_loadImages()` `fear_image_task.dart` |
| Fixation Onset 记录 | `addPostFrameCallback` `fear_image_task.dart` |
| Stimulus Onset 记录 | `addPostFrameCallback` `fear_image_task.dart` |
| 帧补偿应用 | `_buildTrialData()` `fear_image_task.dart` |
| 数据持久化 | `FearImageController` `lib/Controller/fear_image_controller.dart` |

---

## 6. 数字疗法小游戏（直接进入）

以下游戏从"数字疗法"页面直接 `Navigator.push`，无需配置页，`fromSetting=false`。

| 游戏名 | Widget 类 | 路由 | 文件 |
|---|---|---|---|
| 拾光相册 | `MatchPage` | `/match` | `lib/Pages/match.dart` |
| 打地鼠 | `MolePage` | `/mole` | `lib/Pages/mole.dart`（配置：`mole_config.dart`）|
| 拾光拼图 | `PuzzleGamePage` | `/puzzle` | `lib/Pages/puzzle.dart` |
| 九宫寻序 | `SchulteGamePage` | `/schulte` | `lib/Pages/schulte.dart` |
| 数独 | `SudokuGamePage` | `/sudou` | `lib/Pages/sudou.dart` |

---

## 7. 临床量表 ClinicalScale

**目录**：`lib/Pages/ClinicalScale/`  
所有量表均为独立 `StatefulWidget`，通过 `Navigator.push(MaterialPageRoute)` 跳转（非 go_router），完成后 `Navigator.pop` 返回评估中心。

| 文件 | Widget 类 | 量表全称 |
|---|---|---|
| `scale_phq9.dart` | `PHQ9App` | 抑郁症自评量表 |
| `scale_gad7.dart` | `GAD7App` | 广泛性焦虑量表 |
| `scale_mmse.dart` | `MMSEAssessmentPage` | 简易精神状态检查 |
| `scale_moca.dart` | `MoCAAssessmentPage` | 蒙特利尔认知评估 |
| `scale_mchatr.dart` | `MChatAssessmentPage` | 婴幼儿孤独症筛查 |
| `scale_aq10.dart` | `AQ10App` | 孤独症谱系筛查（简版）|
| `scale_aq50.dart` | `AQ50App` | 孤独症谱系筛查（完整）|
| `scale_ad8.dart` | `AD8App` | 早期痴呆筛查 |
| `scale_hamd.dart` | `HAMDApp` | 汉密尔顿抑郁量表 |
| `scale_hama.dart` | `HAMAApp` | 汉密尔顿焦虑量表 |
| `scale_dars.dart` | `DARSApp` | 快感缺失评定量表 |
| `scale_panas.dart` | `PANASApp` | 积极/消极情感量表 |
| `scale_qids.dart` | `QIDSSR16App` | 快速抑郁症状自评 |
| `scale_sai.dart` | `SAIApp` | 焦虑敏感问卷 |
| `scale_bis.dart` | `BisBasApp` | 行为抑制/激活量表 |

---

## 8. 患者管理子页面

**文件**：`lib/Pages/Patient/patient.dart`

```
DashboardLevel1（患者列表）
  ├─ AddPatientPage（新建患者）
  │    └─ 表单：姓名、性别、年龄、备注 → supabaseCtl.dbInsert
  └─ PatientDetailPage（患者详情）
       ├─ 基本信息卡片
       ├─ 风险评级图表
       └─ 历史报告列表
            └─ ReportDetailPage（报告详情）
```

---

## 9. 共用 Widget

### DeviceManager

**文件**：`lib/Widget/device_manager.dart`  
**类型**：`StatefulWidget`  
**使用位置**：`BluetoothPage`（蓝牙监测页）

```
DeviceManager
├─ 扫描按钮 → EPStudioSdkFlutter.instance.startScan() / stopScan()
├─ 设备列表（来自 GlobalState.devicesList）
│    └─ 点击设备 → 连接/断开
└─ 连接状态指示（动画 AnimationController，绿色=已连接）
```

**功能耦合点**
| 功能 | 代码位置 |
|---|---|
| 蓝牙扫描 | `EPStudioSdkFlutter.instance.startScan/stopScan` |
| 设备连接 | `EPStudioSdkFlutter.instance.connectDevice` |
| 设备状态读取 | `GlobalState.devicesList` |
| 定时检查连接（每5分钟）| `startConnectionTimer()` `device_manager.dart:57` |

### CommonTip

**文件**：`lib/Widget/commom_tip.dart`  
通用提示气泡 Widget，在各范式中用于展示操作说明。

---

## 10. 路由索引速查表

| 路由 | Widget | 文件 |
|---|---|---|
| `/` | `MainDashboard` | `lib/main.dart` |
| `/task_settings` | `TaskSettings` | `lib/Pages/Setings/task_settings.dart` |
| `/admin_dashboard` | `AdminDashboardApp` | `lib/Pages/config.dart` |
| `/stroop` | `StroopPage` | `lib/Pages/stroop.dart` |
| `/stroop_instruction_page` | `StroopInstructionPage` | `lib/Pages/stroop.dart` |
| `/stroop_game_page` | `StroopGamePage` | `lib/Pages/stroop.dart` |
| `/dot_probe` | `DotProbePage` | `lib/Pages/dotprobe.dart` |
| `/dot_probe_instruction_page` | `DotProbeInstructionPage` | `lib/Pages/dotprobe.dart` |
| `/card` | `CardPage` | `lib/Pages/card.dart` |
| `/card_instruction_page` | `CardInstructionPage` | `lib/Pages/card.dart` |
| `/igt` | `IgtPage` | `lib/Pages/igt.dart` |
| `/igt_instruction_page` | `InstructionPage` | `lib/Pages/igt.dart` |
| `/gonogo` | `GonogoPage` | `lib/Pages/gonogo.dart` |
| `/gonogo_tutorial_view` | `GonogoTutorialView` | `lib/Pages/gonogo.dart` |
| `/sst` | `SSTPage` | `lib/Pages/sst_game.dart` |
| `/sst_configuration_view` | `SSTPage` | `lib/Pages/sst_game.dart` |
| `/sst_tutorial_view` | `SSTTutorialView` | `lib/Pages/sst_game.dart` |
| `/nback` | `NBackPage` | `lib/Pages/nback.dart` |
| `/tutorial_view` | `TutorialView` | `lib/Pages/nback.dart` |
| `/tmt` | `TMTPage` | `lib/Pages/tmt.dart` |
| `/tmt_instruction_page` | `TMTInstructionPage` | `lib/Pages/tmt.dart` |
| `/fert` | `FertPage` | `lib/Pages/fert.dart` |
| `/fert_instruction_page` | `FertInstructionPage` | `lib/Pages/fert.dart` |
| `/wcst` | `WCSTMainController` | `lib/Pages/wcst.dart` |
| `/wcst_instruction_page` | `WCSTMainController` | `lib/Pages/wcst.dart` |
| `/fear_image` | `FearImagePage` | `lib/Pages/fear_image_task.dart` |
| `/match` | `MatchPage` | `lib/Pages/match.dart` |
| `/mole` | `MolePage` | `lib/Pages/mole.dart` |
| `/puzzle` | `PuzzleGamePage` | `lib/Pages/puzzle.dart` |
| `/schulte` | `SchulteGamePage` | `lib/Pages/schulte.dart` |
| `/sudou` | `SudokuGamePage` | `lib/Pages/sudou.dart` |
| `/scale_mchatr` | `MChatAssessmentPage` | `lib/Pages/ClinicalScale/scale_mchatr.dart` |
| `/scale_mmse` | `MMSEAssessmentPage` | `lib/Pages/ClinicalScale/scale_mmse.dart` |
| `/scale_moca` | `MoCAAssessmentPage` | `lib/Pages/ClinicalScale/scale_moca.dart` |

---

## 附：`fromSetting` 标志影响说明

`GlobalState.fromSetting`（`bool`）在范式内决定 UI 行为分支：

| `fromSetting` | 来源 | 范式内行为 |
|---|---|---|
| `true` | TaskSettings 页面点击 Tile | 显示完整配置页，提供"保存"按钮，保存后返回 TaskSettings |
| `false` | 评估中心 / 数字疗法 点击 Tile | 显示参数预览或直接跳过配置，进入教学/选择/游戏主流程 |

修改范式 UI 流程时，**必须保留此分支判断逻辑**，否则从设置页进入时行为异常。
