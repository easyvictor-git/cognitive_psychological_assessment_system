import 'dart:async';

import 'package:cognitive_psychological_assessment_system/main.dart' hide globalState;
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../Components/Input/input.dart';
import '../../../Routers/router.dart';
import '../../../States/global_state.dart';

// 科技风格文字样式
TextStyle deviceTextStyle = const TextStyle(
  fontSize: 18,
  fontWeight: FontWeight.w600,
  color: Color.fromRGBO(30, 30, 30, 1),
);

TextStyle leadOffValueTextStyle = const TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w500,
  color: Color.fromRGBO(30, 30, 30, 1),
);

TextStyle channelTextStyle = const TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.w400,
  color: Color.fromRGBO(120, 120, 120, 1),
);

TextStyle labelTextStyle = const TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.w500,
  color: Color.fromRGBO(80, 80, 80, 1),
);

TextStyle buttonTextStyle = const TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w500,
  color: Color.fromRGBO(255, 255, 255, 1),
);

class LeadOff extends StatefulWidget {
  const LeadOff({
    super.key,
    this.onSuccess,
  });

  final Function? onSuccess;

  @override
  State<LeadOff> createState() => _LeadOffState();
}

class _LeadOffState extends State<LeadOff> {
  final ScrollController _controller = ScrollController();
  bool isAll = false;
  bool isCheck = false;
  late final SharedPreferences prefShare;

  String limitEnterNumber = "[0123456789.]";
  String limitTimeEnterNumber = "[0123456789]";
  final TextEditingController maxController = TextEditingController();
  final TextEditingController minController = TextEditingController();
  final TextEditingController delayTimeController = TextEditingController();
  FocusNode maxFocusNode = FocusNode();
  FocusNode minFocusNode = FocusNode();
  FocusNode delayTimeFocusNode = FocusNode();

  double min = 2;
  double max = 2000;
  double limitMin = 2;
  double limitMax = 2000;
  int delayTime = 0;

  Map resistanceItem = {
    'id': 50,
    'name': '50kΩ',
  };

  Timer? leadOffStatusListener;

  void initSharedPreferences() async {
    final Future<SharedPreferences> _prefs = SharedPreferences.getInstance();
    final SharedPreferences prefs = await _prefs;
    prefShare = prefs;

    setState(() {
      if (prefShare.getDouble("leadOffMin") != null) {
        min = prefShare.getDouble("leadOffMin")!;
      }
      if (prefShare.getDouble("leadOffMax") != null) {
        max = prefShare.getDouble("leadOffMax")!;
      }
      if (prefShare.getInt("LeadOffDelayTime") != null) {
        delayTime = prefShare.getInt("LeadOffDelayTime")!;
      }
    });

    maxController.text = "$max";
    minController.text = "$min";
    delayTimeController.text = "$delayTime";
  }

  void startLeadOffDetect(List<String> deviceIDs) {
    EPStudioSdkFlutter.instance.startLeadOffDetect(StartLeadOffDetectRequest(
      deviceIDs,
      threshold: max,
      thresholdLow: min,
      delayTime: delayTime,
    ));
    listenLeadOffStatus();
  }

  @override
  void initState() {
    super.initState();
    initSharedPreferences();

    minFocusNode.addListener(() {
      if (!minFocusNode.hasFocus) {
        if (minController.text.isNotEmpty) {
          if (double.parse(minController.text) < limitMin) {
            EasyLoading.showToast("低于自定义阻抗测量范围下限或设备测量下限");
            minController.text = "$min";
          } else {
            if (double.parse(minController.text) <= max) {
              min = double.parse(minController.text);
            } else {
              EasyLoading.showToast("输入阻抗最小值大于最大值");
              minController.text = "$min";
            }
          }
        } else {
          minController.text = "$min";
        }
        prefShare.setDouble("leadOffMin", double.parse(minController.text));
      }
    });

    maxFocusNode.addListener(() {
      if (!maxFocusNode.hasFocus) {
        if (maxController.text.isNotEmpty) {
          if (double.parse(maxController.text) > limitMax) {
            EasyLoading.showToast("高于自定义阻抗测量范围上限");
            maxController.text = "$max";
          } else {
            if (double.parse(maxController.text) >= min) {
              max = double.parse(maxController.text);
            } else {
              EasyLoading.showToast("输入阻抗最大值小于最小值");
              maxController.text = "$max";
            }
          }
        } else {
          maxController.text = "$max";
        }
        prefShare.setDouble("leadOffMax", double.parse(maxController.text));
      }
    });

    delayTimeFocusNode.addListener(() {
      if (!maxFocusNode.hasFocus) {
        if (delayTimeController.text.isNotEmpty) {
          if (int.parse(delayTimeController.text) > 30) {
            EasyLoading.showToast("高于延迟时间最大值30s");
            delayTimeController.text = "30";
            delayTime = 30;
          } else {
            if (int.parse(delayTimeController.text) >= 0) {
              delayTime = int.parse(delayTimeController.text);
            } else {
              EasyLoading.showToast("延迟时间最小值0s");
              delayTimeController.text = "0";
              delayTime = 0;
            }
          }
        } else {
          delayTimeController.text = "0";
          delayTime = 0;
        }
        prefShare.setInt("LeadOffDelayTime", int.parse(delayTimeController.text));
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
    leadOffStatusListener?.cancel();
  }

  void listenLeadOffStatus() {
    leadOffStatusListener?.cancel();
    leadOffStatusListener = Timer.periodic(const Duration(milliseconds: 100), (timer) async {
      setState(() {});
      bool allDeviceSuccess = true;
      bool allDeviceCompleted = true;

      for (var device in globalState.devicesList) {
        if (!device.isConnecting) continue;

        // 检查 success 条件
        bool channelsSuccess = device.channels?.every((channel) => channel.leadOffStatus == 2) ?? false;
        bool refSuccess = device.leadOffStatusNegative == 2;
        if (!(channelsSuccess && refSuccess)) {
          allDeviceSuccess = false;
        }

        // 检查 completed 条件
        bool channelsCompleted = device.channels?.every((channel) => channel.leadOffStatus != null && channel.leadOffStatus! > 1) ?? false;
        bool refCompleted = device.leadOffStatusNegative != null && device.leadOffStatusNegative! > 1;
        if (!(channelsCompleted && refCompleted)) {
          allDeviceCompleted = false;
        }

        // 提前退出：如果两个都已经为 false，不必继续遍历
        if (!allDeviceSuccess && !allDeviceCompleted) break;
      }

      if (allDeviceSuccess) {
        leadOffStatusListener?.cancel();
        EasyLoading.showSuccess('检测通过');
        await Future.delayed(EasyLoading.instance.displayDuration);
        await EasyLoading.dismiss();
        if (widget.onSuccess != null) widget.onSuccess!();
      } else if (allDeviceCompleted) {
        leadOffStatusListener?.cancel();
        await EasyLoading.showError('检测未通过');
      }

    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.shortestSide >= 600;

    final topSpacing = 16.0;
    final inputWidth = isTablet ? 180.0 : 160.0;
    final buttonHeight = 44.0;

    bool inputEnable = leadOffStatusListener?.isActive == false;

    return Scaffold(
      backgroundColor: AppColors.bg, // 浅灰底
      resizeToAvoidBottomInset: false,
      body: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // const Text(
            //   '阻抗检测',
            //   style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textMain, letterSpacing: -1),
            // ),
            Expanded(
              child: GestureDetector(
                onTap: () => FocusScope.of(context).requestFocus(FocusNode()),
                child: Column(
                  children: [
                    SizedBox(height: topSpacing),
                    // 白色卡片区域 - 参数设置
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CustomInput(
                                controller: minController,
                                focusNode: minFocusNode,
                                enable: inputEnable,
                                label: '阻抗阈值',
                                inputWidth: inputWidth,
                                hintText: '最小值',
                                unit: 'kΩ',
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(RegExp(limitEnterNumber)),
                                ],
                                onChanged: (value) {
                                  min = double.parse(value);
                                },
                              ),
                              const SizedBox(width: 12),
                              CustomInput(
                                controller: maxController,
                                focusNode: maxFocusNode,
                                enable: inputEnable,
                                label: '',
                                inputWidth: inputWidth,
                                hintText: '最大值',
                                unit: 'kΩ',
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(RegExp(limitEnterNumber)),
                                ],
                                onChanged: (value) {
                                  max = double.parse(value);
                                },
                              ),
                              const Spacer(),
                              if (leadOffStatusListener?.isActive != true) GestureDetector(
                                onTap: () {
                                  List<String> devices = [];
                                  for (var element in globalState.devicesList) {
                                    DeviceInfo device = element;
                                    if (device.isConnecting && !device.enableStimulate && device.supportLeadOff) {
                                      devices.add(device.address);
                                    }
                                  }
                                  startLeadOffDetect(devices);
                                },
                                child: Container(
                                  height: buttonHeight,
                                  padding: const EdgeInsets.symmetric(horizontal: 24),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryBlue,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '全部检测',
                                      style: buttonTextStyle,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              CustomInput(
                                controller: delayTimeController,
                                focusNode: delayTimeFocusNode,
                                enable: inputEnable,
                                label: '延迟时间',
                                inputWidth: isTablet ? 160 : 140,
                                hintText: '0',
                                unit: 's',
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(RegExp(limitTimeEnterNumber)),
                                  LengthLimitingTextInputFormatter(2),
                                ],
                                onChanged: (value) {
                                  delayTime = int.parse(value);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    // 白色卡片区域 - 设备列表
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          shrinkWrap: true,
                          controller: _controller,
                          children: _leadOffDevices(context,
                            itemSpacing: 12.0,
                            itemVerticalSpacing: 20.0,
                            channelItemHeight: 56.0,
                            channelImageSize: 28.0,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _leadOffDevices(BuildContext context, {
    required double itemSpacing,
    required double itemVerticalSpacing,
    required double channelItemHeight,
    required double channelImageSize,
  }) {
    GlobalState globalState = context.watch<GlobalState>();
    List<Widget> list = [];
    List leadOffDevices = [];
    for (var element in globalState.devicesList) {
      DeviceInfo device = element;
      if (device.isConnecting && !device.enableStimulate && device.supportLeadOff) {
        leadOffDevices.add(device);
      }
    }
    for (int i = 0; i < leadOffDevices.length; i++) {
      DeviceInfo device = leadOffDevices[i];
      list.add(Column(
        children: [
          Row(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8, right: 16, bottom: 8),
                alignment: Alignment.centerLeft,
                child: Text(
                  device.name,
                  style: deviceTextStyle,
                ),
              ),
              const Spacer(),
              if (leadOffStatusListener?.isActive != true) GestureDetector(
                onTap: () {
                  startLeadOffDetect([device.address]);
                },
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Center(
                    child: Text(
                      '检测',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: itemVerticalSpacing / 2),
          LeadOffItem(
            device: device,
            channels: device.channels!,
            resistanceItem: resistanceItem,
            itemSpacing: itemSpacing,
            channelItemHeight: channelItemHeight,
            channelImageSize: channelImageSize,
          ),
          SizedBox(height: itemVerticalSpacing),
          if (i < leadOffDevices.length - 1)
            Divider(
              color: const Color.fromRGBO(240, 240, 240, 1),
              thickness: 1,
              height: 0,
            ),
        ],
      ));
    }
    return list;
  }
}

class LeadOffItem extends StatefulWidget {
  const LeadOffItem({
    super.key,
    required this.device,
    required this.channels,
    required this.resistanceItem,
    required this.itemSpacing,
    required this.channelItemHeight,
    required this.channelImageSize,
  });

  final DeviceInfo device;
  final List channels;
  final Map resistanceItem;
  final double itemSpacing;
  final double channelItemHeight;
  final double channelImageSize;

  @override
  State<LeadOffItem> createState() => _LeadOffItemState();
}

class _LeadOffItemState extends State<LeadOffItem> {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final itemCount = widget.channels.length + (widget.device.leadOffStatusNegative != null ? 1 : 0);
        final itemsPerRow = itemCount < 4 ? itemCount : 4;
        final totalSpacing = 12.0 * (itemsPerRow - 1);
        final itemWidth = (constraints.maxWidth - totalSpacing) / itemsPerRow;

        return Wrap(
          spacing: 12.0,
          runSpacing: 16.0,
          children: _getChannelList(width: itemWidth.clamp(100.0, 300.0)),
        );
      },
    );
  }

  List<Widget> _getChannelList({required double width}) {
    List<Widget> list = [];
    for (var i = 0; i < widget.channels.length; i++) {
      list.add(Container(
        width: width,
        height: 56.0,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(8.0),
          border: Border.all(width: 0.5, color: const Color.fromRGBO(0, 0, 0, 0.06)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image(
              image: AssetImage(imageTitle(widget.channels[i].leadOffStatus ?? 0)),
              width: 28.0,
              height: 28.0,
            ),
            const SizedBox(width: 8.0),
            Text(
              leadOffText(
                status: widget.channels[i].leadOffStatus ?? 0,
                value: (widget.channels[i].leadOffValue != null ? ("${widget.channels[i].leadOffValue}" + "kΩ") : ""),
              ),
              style: leadOffValueTextStyle,
            ),
            const Spacer(),
            Text(
              widget.channels[i].name != widget.channels[i].id ? "${widget.channels[i].id}-${widget.channels[i].name}" : "通道${widget.channels[i].name}",
              style: channelTextStyle,
            ),
          ],
        ),
      ));
    }
    if (widget.device.leadOffStatusNegative != null) {
      list.add(
        Container(
          width: width,
          height: 56.0,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10.0),
          decoration: BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.circular(8.0),
            border: Border.all(width: 0.5, color: const Color.fromRGBO(0, 0, 0, 0.06)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image(
                image: AssetImage(imageTitle(widget.device.leadOffStatusNegative!)),
                width: 28.0,
                height: 28.0,
              ),
              const SizedBox(width: 8.0),
              Text(
                leadOffText(
                  status: widget.device.leadOffStatusNegative!,
                  value: (widget.device.leadOffValueNegative != null ? ("${widget.device.leadOffValueNegative}" + "kΩ") : ""),
                ),
                style: leadOffValueTextStyle,
              ),
              const Spacer(),
              Text(
                "通道REF",
                style: channelTextStyle,
              ),
            ],
          ),
        ),
      );
    }
    return list;
  }

  String imageTitle(int leadOffStatus){
    String title = "";
    if (leadOffStatus != null) {
      switch (leadOffStatus) {
        case -1:
          title = "assets/images/lead_off/lead_off_ready.png";
          break;
        case 0:
          title = "assets/images/lead_off/lead_off_ready.png";
          break;
        case 1:
          title = "assets/images/lead_off/lead_off_progress.png";
          break;
        case 2:
          title = "assets/images/lead_off/lead_off_pass.png";
          break;
        case 3:
          title = "assets/images/lead_off/lead_off_fail.png";
          break;
        case 4: //低于小阀值
          title = "assets/images/lead_off/lead_off_warn.png";
          break;
        case 5: //饱和
          title = "assets/images/lead_off/lead_off_ready.png";
          break;
        default:
      }
    } else {
      title = "assets/images/lead_off/lead_off_ready.png";
    }
    return title;
  }

  String leadOffText({
    required int status,
    required String value,
  }){
    String title = "";
    switch (status) {
      case -1:
      case 0:
        title = "待检测";
        break;
      case 1:
        title = "检测中...";
        break;
      case 2:
      case 3:
      case 4: //低于小阀值
        title = value;
        break;
      case 5: //饱和
        title = "饱和";
        break;
      default:
    }
    return title;
  }
}
