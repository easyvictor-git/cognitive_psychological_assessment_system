# nocloud 分支说明

本地离线版：不依赖云端登录即可建被试、跑范式、保存行为学与脑电。

## 已实现

### 多蓝牙设备同时采集（不改 pubspec 依赖）
- 蓝牙监测页支持**多选连接**多台设备
- 每台可独立开关 **采集（EP：脑电/心电等）** 与 **陀螺仪**
- 范式 `startRecord` 一次会话写入所有已开启采集/陀螺仪的设备（与六院版 SDK 行为一致）
- 偏好键仍为 `common_params_deviceId`，新增 `deviceIds` / `gyroDeviceIds`

### 离线被试与本地存储
- `AppOfflineMode.enabled = true`（本分支恒开）
- 启动跳过云端登录，加载 `Documents/local_subjects/subjects.json`
- 「添加患者」写入本地并注入 `GlobalStates.guineaPig`
- 选择被试不再调用需联网的 `setCurrentGuineaPigCache`
- `assets/resource/server.json` → `isSyncToRemote: false`（抑制 SDK 远端同步）
- 各 `*_behavior_controller.uploadToCloud` 在离线模式直接跳过

## 使用注意
- 脑电/行为学落盘路径与在线版相同（应用 Documents + 录制目录）
- 多设备同时 BLE 可能不稳定，界面有提示
- 切回 `beh-test` 等云端分支前勿把本分支的 `server.json` / `AppOfflineMode` 混用发布
