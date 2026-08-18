# 数据管理（本地会话浏览与导出）

> **更新**：2026-08-16  
> **入口**：系统设置 → DATA EXPORT → **数据管理**（路由 `/session_data_manager`）

## 解决什么问题

原先行为学写到 Documents、EEG 写到 SDK 录制目录、云端各写各的，缺少「谁、何时、做了哪个范式、文件在哪」的统一视图。本页提供：

1. **会话列表**：被试 · 范式 · 时间 · 同步状态 · 是否有本地 EEG  
2. **详情**：行为 JSON 路径、EEG `storagePath` / 云端 `record/<folder>`  
3. **打开目录**（桌面）或 **复制路径**（移动端）  
4. **导出数据包**：复制行为 JSON + 仍存在的 EEG 文件夹到 `Documents/session_exports/...`

## 数据来源

| 来源 | 路径 |
|------|------|
| 行为学 | `Documents/<paradigm>_behavioral_records/<id>.json` |
| EEG 索引（新） | `Documents/eeg_session_index/<sessionId>.json`（由 `ParadigmEegSessionTracker` 写入） |
| 导出产物 | `Documents/session_exports/<时间戳_范式_被试_id>/` |

通过 `session_id` 关联行为记录与 EEG 索引。

## 代码

| 文件 | 职责 |
|------|------|
| `lib/Pages/session_data_manager_page.dart` | UI |
| `lib/Common/Utils/session_data_catalog.dart` | 扫描 / 导出 / 打开路径 |
| `lib/Common/Utils/paradigm_eeg_session_tracker.dart` | 额外写 `eeg_session_index` |

## 限制（已知）

- **历史数据**：若测评发生在本功能之前，且本地 JSON / 索引未保存 `storagePath`，详情里可能只有行为学，EEG 显示「无索引」或「本地缺失」。  
- **云端列表**：本页以本地为主；云端是否成功以上传时写入的 `sync_status` 为准。完整云端浏览器可后续接 `t_behavioral_records` 查询。  
- **Export to CSV / Share Report**：系统设置里仍为占位，未实现。

## 相关

- [DATA_STORAGE_README.md](DATA_STORAGE_README.md)  
- [参考资料.md](参考资料.md)
