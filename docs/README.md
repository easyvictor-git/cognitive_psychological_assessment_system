# 项目文档索引

本目录收录所有技术说明文档，按主题分类如下。

---

## 文档列表

| 文件 | 内容简介 |
|---|---|
| [UI_STRUCTURE_README.md](UI_STRUCTURE_README.md) | UI 界面层级全览：五大主页面、所有范式子流程树形图、每个 UI 节点对应的功能代码耦合点、路由速查表 |
| [DATA_STORAGE_README.md](DATA_STORAGE_README.md) | 数据存储架构全览：本地文件、云端上传、EEG CSV 格式、行为学 JSON 格式、EEG-行为学时间戳对齐与重建方法（996Hz）|
| [SST_TRIAL_README.md](SST_TRIAL_README.md) | Stop-Signal Task (SST) 范式：Trial 数据结构、时间戳采集方式、帧补偿逻辑、EEG 打标事件码 |
| [architecture_overview.md](architecture_overview.md) | 系统整体架构：页面路由、状态管理、蓝牙 / EEG SDK 集成、各范式入口 |

---

## 快速导航

- **刚接手项目？** 先读 `architecture_overview.md` 了解整体结构，再读 `UI_STRUCTURE_README.md` 了解界面层级。
- **要修改某个界面的 UI？** 读 `UI_STRUCTURE_README.md` 找到对应节的"功能耦合点"，确保功能代码同步修改。
- **关注数据如何存储/上传？** 读 `DATA_STORAGE_README.md`。
- **关注 SST 范式的 Trial 时序与精度？** 读 `SST_TRIAL_README.md`。
- **EEG CSV 如何与行为数据对齐？** 见 `DATA_STORAGE_README.md` 第 11 节。
