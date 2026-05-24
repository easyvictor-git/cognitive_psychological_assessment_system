# 开发工具

## `new_paradigm.dart` — 认知范式脚手架

在项目根目录执行：

```bash
dart run tool/new_paradigm.dart --id mot --title "多目标追踪 (MOT)"
```

### 参数

| 参数 | 说明 |
|------|------|
| `--id` | 英文 ID（snake_case），如 `mot` |
| `--title` | 中文显示名 |
| `--params-key` | SharedPreferences key，默认 `<id>_params` |
| `--recording` | `single`（默认，单次录制）或 `multi`（多 Block + SessionTracker 占位）|

### 生成内容

- `lib/Pages/<id>_game.dart` — Config / Tutorial / GameEngine 骨架
- `lib/Controller/<id>_behavior_controller.dart` — 本地保存与云端上传骨架
- 终端打印 `router.dart`、`main.dart` 需粘贴的片段

### 生成后

按 [docs/PARADIGM_COPY_CHECKLIST.md](../docs/PARADIGM_COPY_CHECKLIST.md) 逐项勾选，并参考 `sst_game.dart` / `fear_image_task.dart` 补全试次逻辑。
