# 认知范式建立指南（规划 → 脚手架 → 实现）

> **报告接线**：结束页综合报告见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)；参数金标准见 [参考资料.md](参考资料.md)。

> **目标**：用一份文档 + 一条命令，把「经典范式进系统」拆成可重复步骤。  
> **金标准代码**：`SST`（多 Block + 离散试次）、`MOT`（丰富配置 + 多阶段时间戳）、`FearImage`（连续刺激）。  
> **勾选清单**：[PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md)

---

## 1. 五分钟规划（动手前填表）

### 1.1 范式名片

| 项 | 填写 |
|----|------|
| 英文 ID（snake_case） | 如 `nback` |
| 中文名 | 如 `N-back 工作记忆` |
| 类型 | 离散试次 / 连续刺激 / 混合 |
| Block 数 | `1` = 整段一次录制；`≥2` = Block 间停录休息（见 §3） |
| 参考实现 | SST / MOT / FearImage |

### 1.2 范式基础模板（必守）：Block × 难度阶梯

**所有新范式默认采用同一骨架**（`MOT` / `Stroop` 已落地；脚手架自 v2 起生成）：

```
练习（可选，独立参数，不计 Block）
  ↓
for block = 1 .. totalBlocks:
      在本 Block 内完整跑一遍「难度阶梯」（或固定难度）
      Block 结束 → recordBlockEnd → safeStopRecord → 休息 → safeStartRecord
```

| 概念 | 含义 | 离散范式示例 | 连续流范式示例（RVP） |
|------|------|--------------|------------------------|
| **难度阶梯** | 同一 Block 内从易到难（或自定义列表） | 2→3→4 色；2→4 目标 MOT | SOA 1200→1000 ms；目标率 10%→3.3% |
| **固定难度** | 每 Block 仅单一水平 | 固定 4 色 × 72 试 | 固定 SOA 1000 ms × 7 min |
| **Block** | EEG 录制分段；**每 Block 重复同一套阶梯** | Block1/2 各跑 2→4 色 | Block1/2 各 7 min 标准流 |

**禁止**把正式试次「平均切进 Block」却不重复阶梯（旧占位 `totalTrials/totalBlocks` 仅作兼容，新范式勿用）。

实现约定（`{id}_task_config.dart`）：

| API | 职责 |
|-----|------|
| `{Pascal}DifficultyScheduleMode` | `gradient` / `single` / `customList` |
| `resolveDifficultyLevels()` | 返回本范式「难度」水平列表（int 或 double） |
| `trialsPerBlockLadder` | 单 Block 内阶梯总试次（或总时长秒） |
| `formalTrialCount`（或 `formalDurationSec`） | `trialsPerBlockLadder × totalBlocks` |
| **`buildFullSchedule()`** | 练习 + 每 Block 重复阶梯 → `List<TrialSpec>` |

参考：`mot_task_config.dart`、`stroop_task_config.dart`。

### 1.3 时间戳表（先列表，再写 UI）

每个试次要在 JSON 里写清的 **onset（epoch ms）**。调试期列 3–6 个即可。

**示例 MOT：**

| 阶段 | JSON 字段 | 备注 |
|------|-----------|------|
| 注视 | `fixationOnset` | 可选 |
| 主刺激 | `cueOnset` / `stimulusOnset` | ERP 常用对齐点 |
| 阶段结束 | `cueOffset` | 可选 |
| 反应 | `firstClickOnset`, `confirmOnset` | RT = confirm − motionOnset |
| 试次结束 | `trialEnd` | 必有 |

**示例 SST：** `stimulusOnset`, `stopSignalOnset`, `responseTime` → 导出 `startTime`/`triggerTime`/`rt`。

**记录方式（统一）：**

```dart
setState(() { /* 显示刺激 */ });
WidgetsBinding.instance.addPostFrameCallback((_) {
  _xxxOnset = DateTime.now();
});
// 写入 JSON：onsetMs = _xxxOnset!.millisecondsSinceEpoch + _frameCompensationMs.round()
```

不要用范式层 `eventAdd` / `event.edf` 做 trial ERP（见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)）。

---

## 2. 一条命令生成骨架

在项目根目录：

```bash
dart run tool/new_paradigm.dart --id nback --title "N-back 工作记忆"
```

可选参数：

| 参数 | 默认 | 说明 |
|------|------|------|
| `--blocks` | `1` | Block 总数（1 = 单次录制行为，仍走统一 Block API） |
| `--trials` | `40` | 正式试次总数（占位，可在 config 里改） |
| `--params-key` | `<id>_params` | SharedPreferences |

**生成文件：**

```
lib/Pages/{id}_task_config.dart      # 配置 + Block + 试次序列占位
lib/Pages/{id}_game.dart             # Config / Tutorial / GameEngine（含 Block 外壳）
lib/Controller/{id}_behavior_controller.dart
docs/{ID}_TRIAL_README.md            # 技术文档模板（请补状态机与时间戳表）
```

终端会打印 `router.dart`、`main.dart` 需粘贴片段。

---

## 3. 通用多 Block 外壳（所有范式同一套）

```
测评开始
  └─ ParadigmEegSessionTracker.startSession(sessionId, totalBlocks)
  └─ safeStartRecord()                    ← Block 1 开始

  for block = 1 .. totalBlocks:
        运行本 Block 试次（内层状态机）
        recordBlockEndAndWriteManifest(block)
        safeStopRecord()
        if block < totalBlocks:
            休息对话框 → safeStartRecord()   ← 下一 Block

  writeSessionManifestTo(最后录制目录)
  saveToLocal / saveToRecordingFolder / uploadToCloud
  Tracker.clear()
```

| totalBlocks | 行为 |
|-------------|------|
| `1` | 只录一个文件夹，结束时写 1 次 block manifest（与 MOT 现网单次录制等价） |
| `≥2` | 多个 `record/<folder>/`，`info.txt` 含 `PARADIGM_EEG_BLOCK_JSON` |

**内层试次逻辑**（梯度、随机、动画）与 Block **解耦**：只在外壳边界调 Tracker + 停录。

参考：`lib/Pages/sst_game.dart` `_showBlockRest`；脚手架 `GameEngine` 已含占位。

---

## 4. 实现顺序（复制 checklist 时用）

| 步 | 做什么 | 参考文件 |
|----|--------|----------|
| 1 | 补全 `docs/{ID}_TRIAL_README.md` 状态机 + §1.3 时间戳表 | `MOT_TRIAL_README.md` |
| 2 | 改 `{id}_task_config.dart`：参数、序列生成 | `mot_task_config.dart` |
| 3 | Config 页：滑条/开关，存 `{id}_params` | `mot_game.dart` MOTConfigView |
| 4 | Tutorial：设备检查 → `safeStartRecord` → 进 GameEngine | SST / MOT Tutorial |
| 5 | GameEngine：试次循环 + postFrameCallback 时间戳 | `sst_game.dart` / `mot_game.dart` |
| 6 | Controller：Trial 模型、三路保存 | `mot_behavior_controller.dart` |
| 7 | 粘贴路由 + `main.dart` taskItems | 脚手架终端输出 |
| 8 | Mock + 真机：JSON 与 CSV 抽样对齐 | checklist §6 |

**暂不做（全范式完成后再统一）**：报告页精修、设置页 UI、医生操作指南（`CLINICIAN_GUIDE`）。

---

## 5. 经典范式 → 参考谁

| 范式类型 | 主抄 | 辅抄 | Block 建议 |
|----------|------|------|------------|
| Go/NoGo、Stop-Signal | **SST** | MOT 配置拆分 | 2（已有） |
| 多目标追踪、负荷梯度 | **MOT** | SST Block 外壳 | 1 或 2（长任务拆 Block） |
| 图片/视频连续呈现 | **FearImage** | Block 外壳可套 | 通常 1 |
| N-back、Stroop、Flanker | 脚手架 + **Block×阶梯模板** | SST 试次循环 | 1，疲劳大可 2 |
| RVP / 持续注意 | **RVP task_config**（阶梯=SOA 段） | FearImage 连续流 | 1–2（CANTAB 7 min 可拆 2×3.5 min） |
| 问卷/自评（无 trial ERP） | FearImage 录制 | — | 1 |

---

## 6. 文件职责（固定约定）

| 文件 | 职责 |
|------|------|
| `{id}_task_config.dart` | 参数、`toJson`/`fromJson`、试次序列、`totalBlocks` |
| `{id}_game.dart` | UI 流程 only；私有 `_TrialSpec` 可放本文件 |
| `{id}_behavior_controller.dart` | 数据结构、本地/录制目录/云端 |
| `paradigm_eeg_session_tracker.dart` | 多 Block 清单（勿改，只调用） |
| `docs/{ID}_TRIAL_README.md` | 实现者与离线分析的唯一契约 |

---

## 7. 数据契约（所有范式相同）

| 输出 | 路径/表 |
|------|---------|
| 本地行为学 | `Documents/{id}_behavioral_records/<id>.json` |
| 录制目录 | `{Paradigm}_<姓名>.json` + `paradigm_eeg_block.json` |
| 云端 | `t_behavioral_records`，`trialsData.meta.eegBlockManifests` |
| EEG 对齐 | JSON epoch ms + CSV `timestamp_ms` |

详见 [DATA_STORAGE_README.md](DATA_STORAGE_README.md)。

---

## 8. 与 MOT 的关系（后续可只做外壳升级）

MOT 当前：Tutorial 一次 `safeStartRecord`，**未**接 Block 循环。  
要上多 Block：保留 `MOTGameEngine` 试次逻辑，外加 §3 循环；`totalBlocks=1` 时行为不变。

---

## 9. 相关文档

| 文档 | 用途 |
|------|------|
| [PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md) | 实现时逐项勾选 |
| [tool/README.md](../tool/README.md) | 脚手架命令 |
| [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) | 对齐与 Block 文件夹 |
| [MOT_TRIAL_README.md](MOT_TRIAL_README.md) | 多阶段时间戳范例 |
| [SST_TRIAL_README.md](SST_TRIAL_README.md) | Block + Go/Stop 范例 |

---

*版本 1.1 · 基础模板：Block 内重复难度阶梯（见 §1.2）*
