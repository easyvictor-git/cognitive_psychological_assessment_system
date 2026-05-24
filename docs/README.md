# 项目文档索引

本目录收录所有技术说明文档，按主题分类如下。

---

## 文档列表

| 文件 | 内容简介 |
|---|---|
| **[PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md)** | **新范式复制一页清单（优先读）** |
| [UI_STRUCTURE_README.md](UI_STRUCTURE_README.md) | UI 界面层级全览：五大主页面、所有范式子流程树形图、每个 UI 节点对应的功能代码耦合点、路由速查表 |
| [DATA_STORAGE_README.md](DATA_STORAGE_README.md) | 数据存储架构全览：本地文件、云端上传、EEG CSV 格式、行为学 JSON 格式、EEG-行为学时间戳对齐（996Hz）|
| [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) | Trial 级对齐：JSON+CSV 方案、**为何不依赖 event.edf**、误差补偿边界 |
| [SST_TRIAL_README.md](SST_TRIAL_README.md) | Stop-Signal Task (SST)：Trial 数据、帧补偿、**JSON+CSV Trial 对齐**（非 event.edf）|
| [MOT_TRIAL_README.md](MOT_TRIAL_README.md) | Multiple Object Tracking (MOT)：试次时序、**阶段打标时间戳**、录制/上传规范 |
| [MOT_CLINICIAN_GUIDE.md](MOT_CLINICIAN_GUIDE.md) | **MOT 临床/研究操作指南**：ERP vs 行为学预设、流程、参数说明 |
| [MOT_PRESETS.csv](MOT_PRESETS.csv) | MOT 推荐预设参数表（Excel 可打开） |
| [architecture_overview.md](architecture_overview.md) | 系统整体架构：页面路由、状态管理、蓝牙 / EEG SDK 集成、各范式入口 |

---

## 快速导航

- **新建认知范式？** 读 [PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md)，并运行 `dart run tool/new_paradigm.dart`（见 [tool/README.md](../tool/README.md)）。
- **刚接手项目？** 先读 `architecture_overview.md` 了解整体结构，再读 `UI_STRUCTURE_README.md` 了解界面层级。
- **要修改某个界面的 UI？** 读 `UI_STRUCTURE_README.md` 找到对应节的"功能耦合点"，确保功能代码同步修改。
- **关注数据如何存储/上传？** 读 `DATA_STORAGE_README.md`。
- **关注 SST / MOT 范式的 Trial 时序与打标？** 读 `SST_TRIAL_README.md` 或 `MOT_TRIAL_README.md`。
- **医生做 MOT 该怎么配参数、走什么流程？** 读 [MOT_CLINICIAN_GUIDE.md](MOT_CLINICIAN_GUIDE.md)，预设表见 [MOT_PRESETS.csv](MOT_PRESETS.csv)。
- **EEG CSV 如何与行为数据对齐？** 见 `DATA_STORAGE_README.md` §12；为何不用 `event.edf` 见 `SST_TRIAL_README.md` §8。
