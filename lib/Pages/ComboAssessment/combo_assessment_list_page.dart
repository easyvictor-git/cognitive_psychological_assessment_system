import 'package:epstudio_ctl_flutter/controller/guinea_pig_controller.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../Common/Utils/app_offline_mode.dart';

import '../../Common/ComboConfigManager/combo_config_manager.dart';
import '../../Enums/Game/game.dart';
import '../../Enums/Scale/scale.dart';
import '../../Model/combo_config_model.dart';
import '../../States/global_state.dart';
import '../config.dart';
import 'combo_assessment_page.dart';

class ComboAssessmentListPage extends StatefulWidget {
  const ComboAssessmentListPage({super.key});

  @override
  State<ComboAssessmentListPage> createState() => _ComboSelectionScreenState();
}

class _ComboSelectionScreenState extends State<ComboAssessmentListPage> {
  // 假设 _comboTests 是从外部传入或从全局获取的
  List<ComboSetupData> _comboTests = [];

  @override
  void initState() {
    super.initState();
    // 初始化数据，从全局状态获取
    _loadData();
  }

  void _loadData() {
    // 获取组合列表
    _loadComboProtocols();

    setState(() {});
  }

  // 加载评估方案配置
  Future<void> _loadComboProtocols() async {
    // 创建带有默认值的评估方案
    List<ComboSetupData> list =
        await ComboConfigManager.instance.getAllCombos();

    if (mounted) {
      setState(() {
        _comboTests = list;
      });
    }
  }

  Widget _buildExerciseRow(dynamic data) {
    late String title;
    late String subTitle;
    late IconData icon;
    late Color color;
    late int duration;

    if (data is Scale) {
      title = data.title;
      subTitle = data.subTitle;
      icon = data.icon;
      color = data.color;
      duration = data.duration;
    } else if (data is Game) {
      title = data.title;
      subTitle = data.subTitle;
      icon = data.icon;
      color = data.color;
      duration = data.duration;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
          color: const Color(0xFFF9F9F9),
          borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87),
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text("$subTitle • $duration min",
                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProtocolCard(
    List<DeviceInfo> devicesList,
    ComboSetupData combo,
    VoidCallback onTap,
  ) {
    // 计算预估总时长
    int totalMinutes = combo.displayDurationMinutes;

    return Container(
      width: 300,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(4, 4),
          ),
        ],
        border: Border.all(
          color: Colors.grey.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 卡片头部 - 图标和标签
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: combo.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  combo.icon,
                  color: combo.color,
                  size: 24,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  "约 ${totalMinutes}min",
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 标题和副标题
          Text(
            combo.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            combo.subtitle,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.grey,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(0),
              itemCount: combo.items.length,
              separatorBuilder: (c, i) => const SizedBox(height: 10),
              itemBuilder: (ctx, idx) {
                final item = combo.items[idx];
                return _buildExerciseRow(item);
              },
            ),
          ),
          const SizedBox(height: 16),

          // 底部按钮 - 条件状态提示和操作
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: combo.color,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.play_arrow,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    combo.isSpeedTest ? '开始流程预览' : '开始评估',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 显示提示信息
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<DeviceInfo> devicesList =
        context.select((GlobalState globalState) => globalState.devicesList);
    // 获取屏幕尺寸，确保布局不随键盘变化
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Container(
        width: screenWidth,
        height: screenHeight,
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 组合列表 - 横向滚动
            Expanded(
              child: _comboTests.isEmpty
                  ? const Center(
                      child: Text(
                        "暂无评估组合",
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 16,
                        ),
                      ),
                    )
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: _comboTests.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 16),
                      itemBuilder: (context, index) {
                        final combo = _comboTests[index];

                        return _buildProtocolCard(
                          devicesList,
                          combo,
                          () {
                            // 计算是否有设备连接和档案选择
                            bool hasDevice = globalState.devicesList
                                .any((device) => device.isConnecting);
                            bool hasPatient;
                            if (AppOfflineMode.instance.useLocalSubjects) {
                              hasPatient =
                                  GlobalStates.instance.guineaPigId != null;
                            } else {
                              var patientRes =
                                  GuineaPigCtl.instance.getCurrentGuineaPig();
                              hasPatient = patientRes.data != null;
                            }
                            bool hasSelection = combo.items.isNotEmpty;
                            // 流程预览只检查说明与视频，不需要设备或受试者档案。
                            bool canEnter = hasSelection &&
                                (combo.isSpeedTest ||
                                    (hasDevice && hasPatient));

                            if (canEnter) {
                              // 导航到组合评估详细页面
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ComboAssessmentPage(
                                    comboData: combo,
                                  ),
                                ),
                              );
                            } else {
                              // 显示提示
                              String message = '';
                              if (!hasDevice) {
                                message = '请先连接设备';
                              } else if (!hasPatient) {
                                message = '请先选择档案';
                              } else if (!hasSelection) {
                                message = '请至少选择一个量表或游戏';
                              }
                              _showMessage(message);
                            }
                          },
                        );
                      },
                    ),
            ),

            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
