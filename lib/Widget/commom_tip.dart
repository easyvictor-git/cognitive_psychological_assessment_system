import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../Routers/router.dart';

void showCommonDialog({
  required BuildContext context,
  VoidCallback? onHomePressed,
}) {
  // 创建按钮列表
  final List<Widget> actions = [];

  // 返回首页按钮
  actions.add(
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: SizedBox(
        width: double.infinity,
        child: CupertinoDialogAction(
          isDefaultAction: true,
          child: const Text(
            '返回首页',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: CupertinoColors.activeBlue,
            ),
          ),
          onPressed: () {
            Navigator.of(context).pop();
            if (onHomePressed != null) onHomePressed();
          },
        ),
      ),
    ),
  );

  // 显示弹窗
  showCupertinoDialog(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: const Text(
        '任务结束',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: actions,
    ),
  );
}