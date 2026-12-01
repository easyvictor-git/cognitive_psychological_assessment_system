# 数据管理（本地会话浏览与导出）

> **更新**：2026-11-03  
> **入口**：系统设置 → DATA EXPORT → **数据管理**（路由 `/session_data_manager`）  
> **云端拉取脚本**：见 [CLOUD_DATA_DOWNLOAD.md](CLOUD_DATA_DOWNLOAD.md)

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
| RXWK 量表 | `Documents/phq9_behavioral_records/<reportId>.json`、`Documents/gad7_behavioral_records/<reportId>.json` |
| EEG 索引 | `Documents/eeg_session_index/<sessionId>.json`（`ParadigmEegSessionTracker`） |
| 导出产物（App 内） | `<导出根>/session_exports/yyyyMMdd_n/...` |
| 导出根（Android） | 内部存储 `Documents/认知心理评估/`（失败时回退应用私有 Documents） |

通过 `session_id` 关联行为记录与 EEG 索引。

## RXWK 量表与整套导出

PHQ9/GAD7 与认知范式在同一列表中显示，可单独导出数据或 PDF。量表数据包含完整答案 JSON、报告 JSON 和可阅读的 TXT；“多选导出报告”生成专用 1 页 PDF，不计算范式正确率、反应时或 ERP。

选择 RXWK 的“综合评估总清单”，点击“导出 RXWK 整套（含量表）”，会自动纳入同 `comboSessionId` 的量表、范式、静息、校准及阻抗记录，统一进入本次 `session_exports/<日期_批次>/`。默认按范式/被试分类；选择“被试优先”时沿用被试/范式布局。

用该总清单“导出报告”时，自动生成 PHQ9/GAD7 与 RT、Dot-Probe、N-back 的报告；静息、校准、LeadOff 和总清单作为原始记录随数据包导出。

旧 RXWK 总清单中的量表答案会在扫描时只读恢复成 PHQ9/GAD7 条目；已有独立量表 JSON 时优先使用它，不重复导出。旧记录的未知时间与同步状态保留为空。范围仅为 RXWK，六院等其它组合的导出行为保持原状。

## 代码

| 文件 | 职责 |
|------|------|
| `lib/Pages/session_data_manager_page.dart` | UI |
| `lib/Common/Utils/session_data_catalog.dart` | 扫描 / 导出 / 打开路径 |
| `lib/Common/Utils/paradigm_eeg_session_tracker.dart` | 额外写 `eeg_session_index` |

## 限制（已知）

- **历史数据**：若测评发生在本功能之前，且本地 JSON / 索引未保存 `storagePath`，详情里可能只有行为学，EEG 显示「无索引」或「本地缺失」。  
- **云端列表**：本页以本地为主；`sync_status=1` 表示行为学已写入 `t_behavioral_records`。批量从云端拉取请用 [CLOUD_DATA_DOWNLOAD.md](CLOUD_DATA_DOWNLOAD.md)，不要假设 Storage 内有 `STROOP_*.json` 等行为副本。  
- **Export to CSV / Share Report**：系统设置里仍为占位，未实现。

## 相关

- [DATA_STORAGE_README.md](DATA_STORAGE_README.md)  
- [参考资料.md](参考资料.md)
