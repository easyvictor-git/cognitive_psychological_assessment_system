import 'dart:async';
import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/controller/operation_controller.dart';
import 'package:flutter/material.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';

class RestingCollection extends StatefulWidget {
  RestingCollection({
    super.key,
    required this.path,
    this.onCollectOver,
  });

  String path;
  Function? onCollectOver;

  @override
  State<RestingCollection> createState() => _RestingCollectionState();
}

class _RestingCollectionState extends State<RestingCollection> {
  int number = 10;
  Timer? timer;

  bool inited = false;
  bool buttonDisabled = false;

  @override
  void initState() {
    super.initState();
    init();
  }

  void init() async {
    // try {
    //   print("组合评估（静息阶段）开始录制...");
    //   await OperationCtl.instance.startRecord(
    //     ApplicationScene.WORKSTATION,
    //     guineaPig: globalState.currentPatient?.id,
    //   );
    //   print("组合评估录制已开始");
    // } catch (e) {
    //   print("组合评估开始录制失败: $e");
    // }
    setState(() {
      timer = Timer.periodic(const Duration(milliseconds: 1000), (timer) async {
        number--;
        setState(() {});

        if (number == 0) {
          onEnd();
        }
      });
      inited = true;
    });
  }

  void onEnd() async {
    if (buttonDisabled) return;

    buttonDisabled = true;

    timer?.cancel();

    // await EPStudioSdkFlutter.instance.stopRecord();

    if (widget.onCollectOver != null) {
      widget.onCollectOver!();
      return;
    }

    buttonDisabled = false;
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 极简灰度背景 – 纯白底色
        Container(
          color: Colors.white,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 倒计时数字
                Opacity(
                  opacity: inited ? 1 : 0,
                  child: Text(
                    '$number',
                    style: const TextStyle(
                      fontSize: 80,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
                // 数字与提示的间距
                const SizedBox(height: 32),
                // 提示文字
                const Text(
                  '请保持静息状态',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSub,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  '在测试过程中请勿交流',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSub,
                  ),
                ),
              ],
            ),
          ),
        ),
        // 跳过按钮已注释，保持原样
      ],
    );
  }
}
