# 认知范式复制 Checklist

> **完整流程与规划表** → [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md)  
> **生成骨架**：`dart run tool/new_paradigm.dart --id <id> --title "<中文名>"`

---

## 0. 规划（5 分钟）

- [ ] 填 BUILD_GUIDE §1.1 范式名片（ID、类型、Block 数、参考谁）
- [ ] 填 §1.3 **时间戳字段表**（先列表再写 GameEngine）
- [ ] 运行脚手架，生成 `task_config` / `game` / `controller` / `TRIAL_README` 模板

---

## 1. 注册与入口

- [ ] `lib/Routers/router.dart`：粘贴脚手架输出的 3 条路由 + import
- [ ] `lib/main.dart`：`taskItems` 增加一项
- [ ] `pubspec.yaml`：若有素材，注册 `assets/`

---

## 2. 配置与试次（Block × 难度阶梯）

- [ ] `{id}_task_config.dart`：`DifficultyScheduleMode`（gradient / single / customList）
- [ ] `resolveDifficultyLevels()` + `trialsPerBlockLadder`（连续范式用 `segmentDurationSec`）
- [ ] **`buildFullSchedule()`**：练习独立 → **每个 Block 内重复完整阶梯**（见 BUILD_GUIDE §1.2）
- [ ] Config 页：预设 Chip + 阶梯/Block 滑条（参考 `mot_game.dart` / `stroop_game.dart`）
- [ ] 读写 `{id}_params`；**勿**仅用 `totalTrials/totalBlocks` 平分试次

---

## 3. Block 外壳（所有范式同一套）

- [ ] `ParadigmEegSessionTracker.startSession`（GameEngine `initState`）
- [ ] Tutorial 或 Block1 开始前：`safeStartRecord()`
- [ ] 每个 Block 结束：`recordBlockEndAndWriteManifest` → `safeStopRecord`
- [ ] `totalBlocks > 1`：休息 UI → 下一 Block `safeStartRecord()`
- [ ] 全任务结束：`writeSessionManifestTo` + `uploadToCloud(..., eegSessionMeta: ...)`
- [ ] `totalBlocks == 1`：仅一次停录，无中间休息（行为同单次录制）

详见 BUILD_GUIDE §3、`SST` `_showBlockRest`。

---

## 4. 试次引擎与时间戳

- [ ] 试次状态机写在 `{id}_game.dart` GameEngine
- [ ] 每个关键阶段：`setState` + `addPostFrameCallback` 记 onset
- [ ] JSON 导出：`+frameCompensationMs`；RT 减补偿
- [ ] 每 trial 含 `blockIndex`、`trialIndex`
- [ ] **不用**范式层 `eventAdd` 做 trial ERP

---

## 5. 数据落盘

- [ ] `{id}_behavior_controller.dart`：`saveToLocal` / `saveToRecordingFolder` / `uploadToCloud`
- [ ] 补全 `docs/{ID}_TRIAL_README.md`（状态机、字段表、路径）
- [ ] `sessionMeta` 写入当时配置摘要（可选）

---

## 6. 自测

- [ ] Mock 跑通 Config → Tutorial → Game → 结束
- [ ] 真机：每 Block 一个录制文件夹（或 1 个）、含 CSV + `paradigm_eeg_block.json`
- [ ] 抽样 3 trial：JSON onset 与 CSV `timestamp_ms` 偏差可接受
- [ ] 云端 `t_behavioral_records` 可查（若环境可用）

---

## 7. 后置（全项目统一再做）

- [ ] 报告页 UI
- [ ] 设置页 / 评估中心 UI 统一
- [ ] `{ID}_CLINICIAN_GUIDE.md`（需要给医生时）

---

## 金标准速查

| 需求 | 打开 |
|------|------|
| 多 Block 停录 | `sst_game.dart` |
| Block×阶梯 + 配置 | `mot_task_config.dart`, `stroop_task_config.dart` |
| 配置 UI | `mot_game.dart`, `stroop_game.dart` |
| 连续刺激 | `fear_image_task.dart` |
| 对齐原理 | `EEG_TRIAL_ALIGNMENT_README.md` |
