# 云端下载 → App 同款 PDF（电脑批量）

## 正确跑法（截图版 = App 同款版式）

Windows 桌面入口会截取 `PrintReportPage1/2` 再合成 PDF：

```bash
flutter run -d windows -t tool/batch_cloud_app_reports_main.dart
```

默认扫描：`F:\denoise\data_for_all\date_cloud_cog`  
已验证：**20/20 成功**（单份约 500–600 KB，综合册约 2.8 MB）。

## 输出位置

| 产物 | 路径 |
|------|------|
| 单范式 PDF | `…/<PARADIGM>/<session>/App报告_<PARADIGM>_<被试>.pdf` |
| 组合综合册 | `…/combo_*/App报告_<被试>_综合.pdf` |

## 备注

- 曾临时用过 headless 文本 PDF（很丑）；已被截图版覆盖。
- Windows 编不过时：给 `epstudio_base/da_flutter` 加了 `e_p_studio_*` 头文件 shim。
