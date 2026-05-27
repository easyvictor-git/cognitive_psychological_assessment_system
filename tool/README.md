# 开发工具

## `new_paradigm.dart` — 认知范式脚手架

**先读**：[docs/PARADIGM_BUILD_GUIDE.md](../docs/PARADIGM_BUILD_GUIDE.md)（规划 + 实现全流程）  
**实现时勾选**：[docs/PARADIGM_COPY_CHECKLIST.md](../docs/PARADIGM_COPY_CHECKLIST.md)

在项目根目录执行：

```bash
dart run tool/new_paradigm.dart --id nback --title "N-back 工作记忆"
```

### 参数

| 参数 | 默认 | 说明 |
|------|------|------|
| `--id` | （必填） | snake_case，如 `nback` |
| `--title` | （必填） | 中文显示名 |
| `--params-key` | `<id>_params` | SharedPreferences |
| `--blocks` | `1` | Block 数；`1` = 单次录制（仍走统一 Block API） |
| `--trials` | `40` | 试次总数占位 |

### 生成内容

| 文件 | 说明 |
|------|------|
| `lib/Pages/<id>_task_config.dart` | **Block×难度阶梯**：`buildFullSchedule()`、`DifficultyScheduleMode` |
| `lib/Pages/<id>_game.dart` | Config / Tutorial / GameEngine（**内置多 Block 外壳**） |
| `lib/Controller/<id>_behavior_controller.dart` | 本地 + 录制目录 + 云端 |
| `docs/<ID>_TRIAL_README.md` | 技术文档模板 |

终端打印 `router.dart`、`main.dart` 片段（需手动粘贴）。

### 生成后

1. 补全 `docs/<ID>_TRIAL_README.md` 状态机与时间戳表  
2. 实现 `buildTrialSequence` 与 GameEngine 试次逻辑（参考 `mot_*` / `sst_game.dart`）  
3. 粘贴路由与 `taskItems`  
4. Mock + 真机自测（checklist §6）

### 金标准参考

| 需求 | 文件 |
|------|------|
| 多 Block 停录 | `sst_game.dart` |
| 配置 + 梯度 | `mot_task_config.dart` |
| 连续刺激 | `fear_image_task.dart` |
