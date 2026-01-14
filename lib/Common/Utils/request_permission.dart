import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:permission_handler/permission_handler.dart';

class RequestPermission {
  final BuildContext context;
  // 权限名称
  String? name;
  // 通用权限
  Permission? commonPermission;
  // 通用权限(同时需要多个权限)
  List<Permission>? commonPermissionGroup;
  // 安卓权限
  Permission? androidPermission;
  // 安卓权限(同时需要多个权限)
  List<Permission>? androidPermissionGroup;
  // IOS权限
  Permission? iosPermission;
  // IOS权限(同时需要多个权限)
  List<Permission>? iosPermissionGroup;

  RequestPermission(this.context, Map<String, dynamic> params) {
    name = params['name'];
    commonPermission = params['commonPermission'];
    commonPermissionGroup = params['commonPermissionGroup'];
    androidPermission = params['androidPermission'];
    androidPermissionGroup = params['androidPermissionGroup'];
    iosPermission = params['iosPermission'];
    iosPermissionGroup = params['iosPermissionGroup'];
  }

  Future<bool> request() async {
    List<PermissionStatus> commonStatus = [];
    List<PermissionStatus> androidStatus = [];
    List<PermissionStatus> iosStatus = [];

    if ([
      commonPermission,
      commonPermissionGroup,
      androidPermission,
      androidPermissionGroup,
      iosPermission,
      iosPermissionGroup
    ].every((item) => item == null)) return false;

    // 读取系统权限的弹框

    if (commonPermissionGroup is List<Permission>) {
      for (var item in commonPermissionGroup!) {
        PermissionStatus status = await item.request();
        commonStatus.add(status);
      }
    } else if (commonPermission is Permission) {
      commonStatus = [await commonPermission!.request()];
    }

    if (Platform.isAndroid) {
      if (androidPermissionGroup is List<Permission>) {
        for (var item in androidPermissionGroup!) {
          PermissionStatus status = await item.request();
          androidStatus.add(status);
        }
      } else if (androidPermission is Permission) {
        androidStatus = [await androidPermission!.request()];
      }
    }

    if (Platform.isIOS) {
      if (iosPermissionGroup is List<Permission>) {
        for (var item in iosPermissionGroup!) {
          PermissionStatus status = await item.request();
          iosStatus.add(status);
        }
      } else if (iosPermission is Permission) {
        iosStatus = [await iosPermission!.request()];
      }
    }

    // 选择"拒绝，不要再询问"后，下次点击不会在出现系统权限的弹框（系统权限的弹框只会出现一次），
    // 创建自定义弹框，打开app权限的设置页面
    List<PermissionStatus> requestStatusList = [...commonStatus, ...androidStatus, ...iosStatus];
    if (requestStatusList.isEmpty || requestStatusList.any((item) => item != PermissionStatus.granted)) {
      showCupertinoDialog(
          context: context,
          builder: (context) {
            return CupertinoAlertDialog(
              title: Text('您需要授予$name权限'),
              content: const Text('请转到您的手机设置打开相应的权限'),
              actions: <Widget>[
                CupertinoDialogAction(
                  child: const Text('取消'),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
                CupertinoDialogAction(
                  child: const Text('确定'),
                  onPressed: () {
                    Navigator.pop(context);
                    // 打开手机上该app权限的页面
                    openAppSettings();
                  },
                ),
              ],
            );
          });
    } else {
      return true;
    }

    return false;
  }
}
