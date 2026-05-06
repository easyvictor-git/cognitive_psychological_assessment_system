# 示波器功能技术文档

> 文件路径：`lib/Pages/bluetooth_page.dart`、`lib/States/global_state.dart`、`lib/main.dart`

---

## 目录

1. [功能概述](#1-功能概述)
2. [相关文件一览](#2-相关文件一览)
3. [SDK 集成：EPStudio](#3-sdk-集成epstudio)
4. [数据流全链路](#4-数据流全链路)
5. [GlobalState 缓冲机制](#5-globalstate-缓冲机制)
6. [UI 层结构](#6-ui-层结构)
7. [波形渲染实现](#7-波形渲染实现)
8. [背景网格实现](#8-背景网格实现)
9. [控制栏与配置项](#9-控制栏与配置项)
10. [暂停 / 冻结机制](#10-暂停--冻结机制)
11. [Mock 模式](#11-mock-模式)
12. [关键类与方法索引](#12-关键类与方法索引)
13. [设计要点与注意事项](#13-设计要点与注意事项)

---

## 1. 功能概述

示波器（Oscilloscope）是本系统的实时脑电信号可视化模块，位于"蓝牙监测"页面的下方区域（占页面约 2/3 高度）。它将来自蓝牙 EEG 头戴设备的多通道电生理信号（EP 数据，单位微伏 μV）以滚动折线图的形式实时渲染，供操作人员在认知评估任务进行期间监控信号质量。

主要能力：

| 功能 | 说明 |
|------|------|
| 多通道切换 | 通过下拉菜单选择任意已连接设备的任意通道 |
| 可配置时间窗口 | 2 s / 5 s / 10 s / 30 s / 60 s |
| 可配置幅值范围 | ±10 μV 至 ±10 mV，共 8 档 |
| 暂停 / 恢复 | 冻结当前帧，恢复后继续滚动 |
| RMS 实时计算 | 左下角实时显示当前窗口信号 RMS（μV） |
| Mock 模式 | 无硬件时用正弦波+噪声模拟 5 通道脑电 |

---

## 2. 相关文件一览

```
lib/
├── main.dart                        # 应用入口：SDK 流订阅、Mock 流订阅
├── Pages/
│   └── bluetooth_page.dart          # 示波器全部 UI 逻辑（BluetoothPage、_OscilloscopeChart、_GridPainter）
├── States/
│   └── global_state.dart            # 全局状态：波形缓冲、设备列表、Mock 设备生成
└── Widget/
    └── device_manager.dart          # 蓝牙扫描 / 连接 UI（示波器上方卡片区）
```

---

## 3. SDK 集成：EPStudio

示波器的硬件数据来源是 **`epstudio_sdk_flutter`** 包（通过 `pubspec.yaml` 引入为 Git 依赖）。

### 3.1 SDK 核心对象

| 对象 | 类型 | 说明 |
|------|------|------|
| `EPStudioSdkFlutter.instance` | 单例 | SDK 入口，管理 BLE 扫描、连接、采集 |
| `EPStudioSdkFlutter.instance.dataStream` | `Stream` | EP 数据帧流（含 EEG 采样点） |
| `EPStudioSdkFlutter.instance.msgStream` | `Stream` | 设备状态流（连接/断开/通道元数据） |
| `EPData` | 数据模型 | 单次 EP 数据包，含多通道采样数组 |
| `DeviceInfo` | 设备模型 | 设备元数据：名称、MAC、通道列表、采样率 |

### 3.2 EPData 结构

```dart
class EPData {
  final String deviceId;              // 设备 MAC（如 "AA:BB:CC:DD:EE:FF"）
  final int timestamp;                // 毫秒时间戳
  Map<int, List<double>> data;        // key=通道ID, value=本包该通道所有采样点（μV）
  final double? samplingRate;         // 采样率（Hz），通常 250
  final List<int>? times;             // 每个采样点的绝对时间戳（毫秒）
  // ... 其他字段
}
```

### 3.3 设备连接流程

```
EPStudioSdkFlutter.instance.startScan(timeout: 3)
    ↓ 发现设备后 msgStream 推送 DeviceInfo 列表
EPStudioSdkFlutter.instance.connect([deviceId])
    ↓ 连接成功后 50ms 延迟
EPStudioSdkFlutter.instance.startCollect([deviceId])   // 开启脑电采集
EPStudioSdkFlutter.instance.startGyroscope(deviceId)   // 开启陀螺仪（若设备支持）
```

连接逻辑位于 `GlobalState.connect()`（`global_state.dart` 第 306 行）。

---

## 4. 数据流全链路

下图描述从硬件到像素的完整路径：

```
BLE 硬件设备
    │  (蓝牙 BLE 协议)
    ▼
EPStudioSdkFlutter.instance.dataStream
    │  Stream<EPStudioDataEvent>
    │  event.dataType == DataType.EP
    ▼
main.dart → _AppState._setupDataStreams()
    │  dataStream.listen(...)
    │  → globalState.updateDataList(List<EPData>)
    ▼
GlobalState._mergeDataList()            ← 缓冲合并 + 滑动窗口裁剪
    │  _dataList: List<EPData>           （按 samplingRate × samplingRateScale 点数限制）
    │  notifyListeners()
    ▼
_OscilloscopeChartState._pollTimer     ← Timer.periodic(16ms)
    │  读取 _gs.dataList[deviceId].data[channelId]
    │  字符串签名去重（避免无变化时重绘）
    │  _valueNotifier.value = newSig
    ▼
ValueListenableBuilder<String>
    │  _liveValues → FlSpot 列表
    ▼
fl_chart LineChart                      ← 折线渲染（青色，barWidth 1.2）
+ CustomPaint(_GridPainter)             ← 静态网格背景
```

### 4.1 双流并行订阅

`_setupDataStreams()` 同时订阅两个流：

```dart
// dataStream：接收 EP 数据帧
dataStream = EPStudioSdkFlutter.instance.dataStream.listen((event) {
  if (event.dataType == DataType.EP) {
    globalState.updateDataList(event.data as List<EPData>);
  }
});

// msgStream：接收设备状态更新（连接/断开/通道元数据）
msgStream = EPStudioSdkFlutter.instance.msgStream.listen((event) {
  if (event.type == MessageType.DEVICE) {
    globalState.updateDevicesList(event.msg as List<DeviceInfo>);
  } else if (event.type == MessageType.GLOBAL_INFO) {
    globalState.updateGlobalInfo = event.msg as GlobalInfo;
  }
});
```

当 Mock 模式开启时，以相同接口切换至 `globalState.mockDataStream` / `globalState.mockMsgStream`，UI 层无需感知。

---

## 5. GlobalState 缓冲机制

`GlobalState`（`lib/States/global_state.dart`）是系统唯一的状态中心，使用 `ChangeNotifier` 驱动 Provider。

### 5.1 波形缓冲字段

```dart
List<EPData> _dataList = [];          // 各设备最新窗口缓冲
double _samplingRateScale = 2.0;      // 时间窗口（秒），默认 2 s
```

**最大缓冲点数公式：**

```
maxLength = samplingRate(Hz) × samplingRateScale(s)
// 例：250 Hz × 2 s = 500 点
```

### 5.2 _mergeDataList 合并逻辑

每次收到新的 EP 包时调用，核心逻辑如下：

```dart
List<EPData> _mergeDataList(List<EPData> prev, List<EPData> next) {
  List<EPData> result = [...prev];
  for (EPData item in next) {
    int maxLength = (samplingRate * _samplingRateScale).toInt();
    int idx = result.indexWhere((e) => _eqDeviceId(e.deviceId, item.deviceId));
    
    if (idx == -1) {
      result.add(item);    // 新设备：直接加入
      continue;
    }
    
    // 已有设备：逐通道追加并裁剪尾部
    for (int ch in allChannels) {
      List<double> channelData = [...prev[ch], ...item[ch]];
      if (channelData.length > maxLength) {
        channelData = channelData.sublist(channelData.length - maxLength);
      }
      merged[ch] = channelData;
    }
  }
  return result;
}
```

效果是一个**滑动窗口环形缓冲**：始终保留最新 `maxLength` 个采样点，旧数据自动淘汰。

### 5.3 更新时间窗口

```dart
void updateSamplingRateScale(double value) {
  _samplingRateScale = value;
  _dataList.clear();    // 切换窗口时立即清空缓冲（避免旧数据混入）
  notifyListeners();
}
```

### 5.4 设备断开时的缓冲清理

`updateDevicesList()` 被调用时，会将 `_dataList` 中不属于「已连接且采集中」设备的条目过滤掉，防止离线设备的陈旧数据继续显示。

---

## 6. UI 层结构

`BluetoothPage`（`bluetooth_page.dart`）的 Widget 树：

```
BluetoothPage (StatefulWidget)
├── Column
│   ├── Container (顶部，color: AppColors.bg)
│   │   └── DeviceManager          ← 蓝牙扫描/连接卡片
│   ├── Divider
│   └── Expanded (底部，color: 0xFF1A1A2E，深色背景)
│       └── Column
│           ├── _buildOscilloscopeToolbar()   ← 控制栏
│           └── Expanded
│               └── _OscilloscopeChart        ← 波形图（有数据时）
│                   或 _buildWaitingOrNoChannelState()
│                   或 _buildEmptyState()
```

### 6.1 通道选项构建

`_buildChannelOptions()` 采用双来源合并策略，解决「连接成功但首包 EP 尚未到达」时通道列表为空的问题：

- **来源 1**：`dataList` 中已出现过的 `EPData` → 有真实采样数据的通道
- **来源 2**：`devicesList` 中已连接设备的 `DeviceInfo.channels` → SDK 预声明的通道元数据

通道 key 格式：`"${deviceId}--${channelId}"`（如 `"AA:BB:CC:DD:EE:FF--0"`）

### 6.2 图表数据参数

`_buildChartData()` 将当前选中的通道 key 解析为图表所需的参数 Map：

```dart
{
  'deviceId':    String,    // 设备 MAC
  'channelId':   int,       // 通道 ID
  'deviceName':  String,    // 设备显示名
  'channelName': String,    // 通道显示名（来自 DeviceInfo.channels）
  'dataLength':  double,    // 期望显示的总采样点数（= samplingRate × samplingRateScale）
  'timeYValue':  int,       // Y 轴半幅（μV），如 1000 表示 ±1 mV
}
```

---

## 7. 波形渲染实现

`_OscilloscopeChart`（`bluetooth_page.dart` 第 466 行起）是一个独立的 `StatefulWidget`，负责所有波形相关的状态与渲染。

### 7.1 轮询驱动刷新

采用 `Timer.periodic(16 ms)` 主动轮询（而非 Provider watch），原因是图表数据变化频率极高（≈60 fps），若直接用 Provider 重建整棵 Widget 树会造成不必要的 rebuild。

```dart
_pollTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
  if (widget.pause) return;

  final values = epData?.data[channelId] ?? [];
  final sig = values.join(',');         // 字符串签名：内容未变则跳过
  if (_valueNotifier.value != sig) {
    _valueNotifier.value = sig;
    _liveValues = values;
  }
});
```

`ValueNotifier<String>` 作为最小化重建触发器：只有当签名变化（即有新采样点）时才触发 `ValueListenableBuilder` 重建。

### 7.2 数据点转换

```dart
List<FlSpot> _toSpots(List<double> data) {
  return [for (int i = 0; i < data.length; i++) FlSpot(i.toDouble(), data[i])];
}
```

X 轴为采样点序号（0 到 `dataLength - 1`），Y 轴为幅值（μV）。

### 7.3 LineChart 配置

使用 `fl_chart` 包的 `LineChart`：

```dart
LineChart(
  LineChartData(
    minX: 0,
    maxX: dataLength - 1,
    minY: -timeYValue.toDouble(),    // 如 -1000（即 -1 mV）
    maxY:  timeYValue.toDouble(),    // 如  1000（即 +1 mV）
    titlesData: const FlTitlesData(show: false),   // 隐藏坐标轴标签
    gridData:   const FlGridData(show: false),     // 禁用内置网格（用自定义 _GridPainter）
    borderData: FlBorderData(show: false),
    clipData:   const FlClipData.all(),            // 超出范围的点裁剪
    lineBarsData: [
      LineChartBarData(
        spots: spots,
        isCurved: false,                           // 不做贝塞尔插值，保持真实波形
        color: const Color(0xFF00E5FF),            // 青色波形线
        barWidth: 1.2,
        dotData: const FlDotData(show: false),     // 不显示数据点圆点
      ),
    ],
  ),
  duration: Duration.zero,    // 禁用动画，确保零延迟实时更新
)
```

### 7.4 叠加信息层

波形图上方通过 `Stack` + `Positioned` 叠加了 4 个覆盖层：

| 位置 | 内容 | 示例 |
|------|------|------|
| 左上角 | 通道名称 | `"Fp1"` |
| 左下角 | RMS 值 | `"RMS: 85.3 μV"` |
| 右下角 | Y 轴范围 | `"±1 mV"` |
| 右上角 | 暂停标记（仅暂停时显示） | `"PAUSED"` |

**RMS 计算：**

```dart
final sumSq = renderValues.fold(0.0, (s, v) => s + v * v);
final rms = double.parse(sqrt(sumSq / renderValues.length).toStringAsFixed(1));
```

---

## 8. 背景网格实现

`_GridPainter`（第 688 行）是一个 `CustomPainter`，仅绘制静态参考网格，`shouldRepaint` 始终返回 `false`，无性能损耗。

```
竖线：4 条，均分 5 列（时间分隔）
横线：3 条，均分 4 行（幅值分隔：0%, 25%, 50%, 75%, 100%）
中线：单独绘制，稍亮（strokeWidth 1.0）

颜色：
  普通线  Color(0xFF0F3460) with opacity 0.6  strokeWidth 0.5
  中心线  Color(0xFF0F3460)                   strokeWidth 1.0
```

网格与波形图的层次关系（Stack 顺序）：

```
1. _GridPainter（CustomPaint，底层，Positioned.fill）
2. LineChart（波形，Padding 8dp）
3. 4 个 Positioned 文字标签（顶层）
```

---

## 9. 控制栏与配置项

控制栏由 `_buildOscilloscopeToolbar()` 构建，背景色 `0xFF16213E`，包含以下控件：

### 9.1 通道选择（CHANNEL）

- 下拉菜单，选项由 `_buildChannelOptions()` 动态生成
- 切换通道时，`_selectedKey` 更新并重置暂停状态

### 9.2 时间窗口（TIME WINDOW）

- 下拉菜单，选项来自 `GlobalState.viewVoltRage`：

  | 值（秒） | 显示 | 缓冲点数（250 Hz） |
  |---------|------|-------------------|
  | 2 | `2s` | 500 |
  | 5 | `5s` | 1250 |
  | 10 | `10s` | 2500 |
  | 30 | `30s` | 7500 |
  | 60 | `1m` | 15000 |

- 切换时调用 `GlobalState.updateSamplingRateScale()`，**会清空缓冲**并重置暂停

### 9.3 幅值范围（AMPLITUDE）

- 下拉菜单，选项来自 `GlobalState.timeYList`：

  | int（μV） | 显示标签 |
  |-----------|---------|
  | 10 | ±10 μV |
  | 50 | ±50 μV |
  | 100 | ±100 μV |
  | 500 | ±500 μV |
  | 1000 | ±1 mV |
  | 2000 | ±2 mV |
  | 5000 | ±5 mV |
  | 10000 | ±10 mV |

- 默认值 `_timeYValue = 1000`（±1 mV）

### 9.4 暂停 / 恢复按钮

圆角边框按钮，暂停时橙色高亮，图标切换 pause ↔ play。

---

## 10. 暂停 / 冻结机制

暂停功能涉及 `BluetoothPage` 的 `_pause` 标志和 `_OscilloscopeChart` 的 `_frozenValues`。

### 状态转换

```
_pause = false  →  _pause = true
  ↓
didUpdateWidget() 检测到 pause 变为 true
  ↓
从 _gs.dataList 取当前通道数据快照 → _frozenValues = List<double>.from(snap)

渲染时：renderValues = _frozenValues（而非 _liveValues）
轮询时：widget.pause == true → return（跳过，不更新 _liveValues）
```

```
_pause = true  →  _pause = false
  ↓
didUpdateWidget() 检测到 pause 变为 false
  ↓
_frozenValues = []（清空冻结帧）
轮询恢复，_liveValues 开始接收新数据
```

### 关键实现细节

`_OscilloscopeChart` 的 `Key` 是 `ValueKey(effectiveKey)`（通道 key），而**不包含** `pause` 状态。这是有意为之：若把 `pause` 放入 Key，切换暂停时 Flutter 会销毁并重建 State，导致 `_frozenValues` 丢失，暂停无效。

---

## 11. Mock 模式

当没有真实 BLE 设备时，可开启 Mock 模式进行开发调试。

### 11.1 开启方式

```dart
await globalState.toggleMockMode(true);
```

状态持久化至 `SharedPreferences`，重启应用后自动恢复。

### 11.2 Mock 数据生成

```dart
// 每 40ms 触发一次（模拟 250Hz，每包 10 个点）
_mockDataTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
  _generateMockData();
});
```

生成规则：5 个通道，各通道信号为不同频率的正弦波 + 随机噪声：

```dart
final freq = 10.0 + ch * 2;     // 通道 0~4 对应 10/12/14/16/18 Hz
final amplitude = 100.0;         // 100 μV 幅值
final noise = (Random().nextDouble() - 0.5) * 20;  // ±10 μV 随机噪声
final value = amplitude * sin(2 * pi * freq * time) + noise;
```

Mock 设备固定参数：

| 字段 | 值 |
|------|-----|
| deviceId | `"00:11:22:33:44:55"` |
| deviceName | `"Mock_EEG_Band"` |
| samplingRate | 250 Hz |
| channels | 5（通道 ID：0~4） |

### 11.3 Mock 与真实模式的切换

`main.dart` 的 `_setupDataStreams()` 根据 `globalState.isMockMode` 决定订阅哪条流，UI 层对此完全透明：

```dart
if (globalState.isMockMode) {
  dataStream = globalState.mockDataStream?.listen(...);
} else {
  dataStream = EPStudioSdkFlutter.instance.dataStream.listen(...);
}
```

---

## 12. 关键类与方法索引

| 类 / 方法 | 文件 | 行号（参考） | 说明 |
|-----------|------|-------------|------|
| `BluetoothPage` | `bluetooth_page.dart` | L23 | 示波器页面根组件 |
| `_buildChannelOptions()` | `bluetooth_page.dart` | L42 | 构建通道下拉选项（双来源合并） |
| `_buildChartData()` | `bluetooth_page.dart` | L115 | 将通道 key 解析为图表参数 Map |
| `_buildOscilloscopeToolbar()` | `bluetooth_page.dart` | L237 | 渲染控制栏（CHANNEL / TIME WINDOW / AMPLITUDE / PAUSE） |
| `_OscilloscopeChart` | `bluetooth_page.dart` | L468 | 波形图 StatefulWidget |
| `_OscilloscopeChartState.initState()` | `bluetooth_page.dart` | L491 | 启动 16ms 轮询定时器 |
| `_OscilloscopeChartState.didUpdateWidget()` | `bluetooth_page.dart` | L521 | 处理暂停/恢复时的冻结帧快照 |
| `_OscilloscopeChartState._toSpots()` | `bluetooth_page.dart` | L551 | `List<double>` → `List<FlSpot>` |
| `_GridPainter` | `bluetooth_page.dart` | L688 | 静态背景网格 CustomPainter |
| `GlobalState.updateDataList()` | `global_state.dart` | L238 | 接收新 EP 包并触发合并 |
| `GlobalState._mergeDataList()` | `global_state.dart` | L243 | 滑动窗口缓冲合并逻辑 |
| `GlobalState.updateSamplingRateScale()` | `global_state.dart` | L232 | 更新时间窗口并清空缓冲 |
| `GlobalState.timeYList` | `global_state.dart` | L221 | 幅值档位配置 Map |
| `GlobalState.viewVoltRage` | `global_state.dart` | L219 | 时间窗口可选值列表 |
| `GlobalState._generateMockData()` | `global_state.dart` | L126 | 生成正弦波 Mock 脑电数据 |
| `_AppState._setupDataStreams()` | `main.dart` | L201 | 订阅 SDK 或 Mock 数据流 |
| `_deviceIdsEqual()` | `bluetooth_page.dart` | L15 | MAC 地址大小写/分隔符容错比较 |

---

## 13. 设计要点与注意事项

### 性能：轮询而非 Provider Watch

波形以 16ms 间隔轮询，而非通过 `context.watch<GlobalState>()` 响应每次 `notifyListeners()`。原因：`GlobalState.updateDataList()` 在 250Hz 采样率下每秒最多触发 25+ 次（每 40ms 一批），若直接 watch 会导致整个 `BluetoothPage` 以相同频率重建。轮询 + `ValueNotifier` 将重建范围收窄至 `_OscilloscopeChart` 内部。

### 字符串签名去重

```dart
final sig = values.join(',');
if (_valueNotifier.value != sig) { ... }
```

当数据不变时（如设备暂停推送但采集未停止），此检查避免无意义的重绘。

### MAC 地址容错

SDK 返回的 `EPData.deviceId` 与 `DeviceInfo.address` 可能存在大小写差异（`AA:BB` vs `aa:bb`）或分隔符差异（`:`  vs `-`）。`_deviceIdsEqual()` 统一转大写并将 `-` 替换为 `:` 后再比较，防止通道匹配失败导致波形空白。

### 暂停时不使用 Key 包含 pause

`_OscilloscopeChart` 的 Key 只含通道 key，不含 `_pause`，确保切换暂停不销毁 State，冻结帧得以保留。

### 时间窗口切换会清空缓冲

`updateSamplingRateScale()` 调用 `_dataList.clear()`，短暂出现"等待数据…"空状态，属于预期行为。

### 设备断开时自动清理

`updateDevicesList()` 会过滤掉已停止采集的设备的缓冲数据，避免离线数据残留在示波器中显示。
