// ==========================================
// 综合评估管理页面
// ==========================================
import 'package:cognitive_psychological_assessment_system/Common/ComboConfigManager/combo_config_manager.dart';
import 'package:cognitive_psychological_assessment_system/Enums/Game/game.dart';
import 'package:cognitive_psychological_assessment_system/Enums/Scale/scale.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../Components/IconColorPickerDialog/icon_color_picker_dialog.dart';
import '../../Model/combo_config_model.dart';

// ==========================================
// 综合评估配置列表
// ==========================================

class ComboAssessmentConfigPage extends StatefulWidget {
  const ComboAssessmentConfigPage({super.key});

  @override
  State<ComboAssessmentConfigPage> createState() =>
      _ComboAssessmentConfigPageState();
}

class _ComboAssessmentConfigPageState extends State<ComboAssessmentConfigPage> {
  String _searchQuery = "";
  List<ComboSetupData> _comboTests = [];

  @override
  void initState() {
    super.initState();
    _initConfigs();
  }

  Future<void> _initConfigs() async {
    _comboTests = await ComboConfigManager.instance.getAllCombos();

    if (mounted) setState(() {});
    debugPrint('所有配置初始化完成');
  }

  // 删除配置
  Future<void> _deleteConfig(ComboSetupData combo) async {
    _comboTests = await ComboConfigManager.instance.deleteCombo(combo.id);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _comboTests
        .where((item) =>
            item.title.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: TextField(
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(
                          Icons.search,
                          color: Colors.grey,
                          size: 24,
                        ),
                        hintText: "搜索评估方案...",
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                ),
                const SizedBox(
                  width: 12,
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    // 新增评估方案
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ComboAssessmentEditPage(
                          comboData: null, // null 表示新增
                        ),
                      ),
                    );
                    if (result == true) {
                      _initConfigs();
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text("新增方案"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF007AFF),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(
            height: 20,
          ),
          Expanded(
            child: filteredList.isEmpty
                ? const Center(
                    child: Text(
                      "没有找到匹配的评估方案",
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(0),
                    itemCount: filteredList.length,
                    separatorBuilder: (c, i) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = filteredList[index];
                      return Dismissible(
                        key: Key(item.id),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (d) async {
                          // 检查是否为默认方案，默认不可删除
                          if (item.isPreset) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('默认方案不可删除')),
                            );
                            return false;
                          }
                          return await _showDeleteDialog(
                            context,
                            "评估方案",
                            item.title,
                          );
                        },
                        onDismissed: (d) {
                          _deleteConfig(item);
                        },
                        background: _buildDismissBackground(),
                        child: _buildAssessmentItem(item, context),
                      );
                    },
                  ),
          )
        ],
      ),
    );
  }

  Widget _buildAssessmentItem(ComboSetupData item, BuildContext context) {
    // 计算已选中的量表数量
    int scaleCount = item.items.where((e) => e is Scale).length;
    int gameCount = item.items.where((e) => e is Game).length;

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ComboAssessmentEditPage(
              comboData: item.copy(),
            ),
          ),
        );
        if (result == true) {
          _initConfigs();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            // 图标
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: item.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(item.icon, size: 24, color: item.color),
            ),
            const SizedBox(width: 16),
            // 名称和描述
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      // if (item.isDefault) ...[
                      //   const SizedBox(width: 8),
                      //   Container(
                      //     padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      //     decoration: BoxDecoration(
                      //       color: Colors.blue.withOpacity(0.1),
                      //       borderRadius: BorderRadius.circular(4),
                      //     ),
                      //     child: const Text(
                      //       "默认",
                      //       style: TextStyle(
                      //         fontSize: 10,
                      //         color: Colors.blue,
                      //         fontWeight: FontWeight.w600,
                      //       ),
                      //     ),
                      //   ),
                      // ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.subtitle,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            // 统计信息
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  _buildTag("量表 $scaleCount"),
                  const SizedBox(width: 8),
                  _buildTag("游戏 $gameCount"),
                ],
              ),
            ),
            // 开关状态
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Icon(
                    item.enableLeadOff
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 16,
                    color: item.enableLeadOff ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 4),
                  const Text("阻抗",
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(width: 12),
                  Icon(
                    item.enablePersonalEegCalibration
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 16,
                    color: item.enablePersonalEegCalibration
                        ? Colors.green
                        : Colors.grey,
                  ),
                  const SizedBox(width: 4),
                  const Text("校准",
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(width: 12),
                  Icon(
                    item.enableVideoRecording
                        ? Icons.videocam
                        : Icons.videocam_off_outlined,
                    size: 16,
                    color:
                        item.enableVideoRecording ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 4),
                  const Text("视频",
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(width: 12),
                  Icon(
                    item.enableRestingCollection
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 16,
                    color: item.enableRestingCollection
                        ? Colors.green
                        : Colors.grey,
                  ),
                  const SizedBox(width: 4),
                  const Text("静息",
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(width: 12),
                  Icon(
                    item.autoGenerateReport
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 16,
                    color: item.autoGenerateReport ? Colors.green : Colors.grey,
                  ),
                  const SizedBox(width: 4),
                  const Text("报告",
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            // 箭头
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F7),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 11, color: Colors.grey),
      ),
    );
  }

  Widget _buildDismissBackground() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.red,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
    );
  }

  Future<bool?> _showDeleteDialog(
      BuildContext context, String type, String name) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("删除$type"),
        content: Text('确定要删除 "$name" 吗？此操作不可撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("取消"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("删除"),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 综合评估编辑页面
// ==========================================

class ComboAssessmentEditPage extends StatefulWidget {
  final ComboSetupData? comboData;

  const ComboAssessmentEditPage({super.key, this.comboData});

  @override
  State<ComboAssessmentEditPage> createState() =>
      _ComboAssessmentEditPageState();
}

class _ComboAssessmentEditPageState extends State<ComboAssessmentEditPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late ComboSetupData _comboData;
  List<dynamic> _selectedItems = [];

  // 所有可选项（合并量表和游戏）
  List<dynamic> get _allAvailableItems => [...Scale.values, ...Game.values];

  @override
  void initState() {
    super.initState();

    _init();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _init() {
    if (widget.comboData != null) {
      _comboData = widget.comboData!;
      _nameController = TextEditingController(text: _comboData.title);
      _descController = TextEditingController(text: _comboData.subtitle);
      _selectedItems = List.from(_comboData.items);
    } else {
      _comboData = ComboSetupData(
        id: 'combo_${DateTime.now().millisecondsSinceEpoch}',
        title: "新评估方案",
        subtitle: "请配置评估内容",
        icon: Icons.assessment,
        color: Colors.blue,
        items: [],
      );
      _nameController = TextEditingController(text: _comboData.title);
      _descController = TextEditingController(text: _comboData.subtitle);
      _selectedItems = [];
    }
  }

  // 保存
  Future<void> _saveAssessment() async {
    final String name = _nameController.text.trim();
    final String desc = _descController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入评估方案名称')),
      );
      return;
    }

    if (_selectedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请至少选择一个评估项目')),
      );
      return;
    }

    _comboData.title = name;
    _comboData.subtitle = desc;
    _comboData.items = List.from(_selectedItems);

    if (widget.comboData != null) {
      await ComboConfigManager.instance.updateCombo(_comboData);
    } else {
      await ComboConfigManager.instance.addCombo(_comboData);
    }

    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  // 获取项目的显示信息
  String getItemTitle(dynamic item) {
    if (item is Scale) return item.title;
    if (item is Game) return item.title;
    return '';
  }

  // 获取项目的显示信息
  String getItemSubTitle(dynamic item) {
    if (item is Scale) return item.subTitle;
    if (item is Game) return item.subTitle;
    return '';
  }

  // 获取项目的时长
  int getItemDuration(dynamic item) {
    if (item is Scale) return item.duration;
    if (item is Game) return item.duration;
    return 1;
  }

  IconData getItemIcon(dynamic item) {
    if (item is Scale) return item.icon;
    if (item is Game) return item.icon;
    return Icons.help;
  }

  Color getItemColor(dynamic item) {
    if (item is Scale) return item.color;
    if (item is Game) return item.color;
    return Colors.grey;
  }

  bool getIsScale(dynamic item) => item is Scale;
  bool getIsGame(dynamic item) => item is Game;

  // 添加项目
  void _addItems(List<dynamic> selected) {
    setState(() {
      for (var item in selected) {
        if (!_selectedItems.contains(item)) {
          _selectedItems.add(item);
        }
      }
    });
  }

  // 移除项目
  void _removeItem(int index) {
    setState(() {
      _selectedItems.removeAt(index);
    });
  }

  // 拖拽排序
  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      if (oldIndex < newIndex) {
        newIndex -= 1;
      }
      final item = _selectedItems.removeAt(oldIndex);
      _selectedItems.insert(newIndex, item);
    });
  }

  void _showAddDialog() {
    Set<dynamic> selectedIds = _selectedItems.toSet();
    List<dynamic> available = _allAvailableItems
        .where((item) => !selectedIds.contains(item))
        .toList();

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('所有评估项目已添加')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => _AddItemDialog(
        availableItems: available,
        onConfirm: _addItems,
      ),
    );
  }

  // 显示图标、颜色选择器
  void _showIconColorPicker() {
    showDialog(
      context: context,
      builder: (ctx) => IconColorPickerDialog(
        currentIcon: _comboData.icon,
        currentColor: _comboData.color,
        onConfirm: (IconData icon, Color color) {
          setState(() {
            _comboData.icon = icon;
            _comboData.color = color;
          });
        },
      ),
    );
  }

  // 计算总时长
  int get _totalDuration {
    if (_comboData.skipParameterConfig &&
        _comboData.estimatedMinutes != null &&
        _comboData.estimatedMinutes! > 0) {
      return _comboData.displayDurationMinutes;
    }
    int total = 0;
    for (var item in _selectedItems) {
      if (item is Scale) {
        total += item.duration;
      } else if (item is Game) {
        total += item.duration;
      }
    }
    return total + (_comboData.enablePersonalEegCalibration ? 3 : 0);
  }

  @override
  Widget build(BuildContext context) {
    int scaleCount = _selectedItems.whereType<Scale>().length;
    int gameCount = _selectedItems.whereType<Game>().length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF2F2F7),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.comboData == null
              ? "新增评估方案"
              : (_comboData.isPreset ? "评估方案运行设置" : "编辑评估方案"),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: TextButton(
              onPressed: _saveAssessment,
              child: Text(
                widget.comboData == null
                    ? "新增保存"
                    : (_comboData.isPreset ? "保存运行设置" : "编辑保存"),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 左侧基本信息
            Container(
              width: 320,
              height: double.infinity,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                    )
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: _comboData.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: IconButton(
                          icon: Icon(_comboData.icon,
                              size: 40, color: _comboData.color),
                          onPressed:
                              _comboData.isPreset ? null : _showIconColorPicker,
                          padding: EdgeInsets.zero,
                          tooltip: '点击更换图标与颜色',
                          splashRadius: 40,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        readOnly: _comboData.isPreset,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                        decoration: const InputDecoration(
                          fillColor: Colors.transparent,
                          border: InputBorder.none,
                          hintText: "输入评估方案名称",
                        ),
                      ),
                      Text("ID: ${_comboData.id}",
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 20),

                      // 统计面板
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F2F7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildStatItem("$scaleCount", "量表"),
                            Container(
                                width: 1,
                                height: 24,
                                color: Colors.grey.shade300),
                            _buildStatItem("$gameCount", "游戏"),
                            Container(
                                width: 1,
                                height: 24,
                                color: Colors.grey.shade300),
                            _buildStatItem("约 $_totalDuration min", "总时长"),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // 开关配置
                      _buildSwitchItem(
                          "开始说明时首检阻抗（必检门槛）", _comboData.enableLeadOff, (v) {
                        setState(() => _comboData.enableLeadOff = v);
                      }),
                      const SizedBox(height: 12),
                      _buildSwitchItem("180秒个体化脑电校准",
                          _comboData.enablePersonalEegCalibration, (v) {
                        setState(
                            () => _comboData.enablePersonalEegCalibration = v);
                      }),
                      const SizedBox(height: 12),
                      _buildSwitchItem(
                          "同步前置摄像头视频（仅本地）", _comboData.enableVideoRecording,
                          (v) {
                        setState(() => _comboData.enableVideoRecording = v);
                      }),
                      const SizedBox(height: 12),
                      _buildSwitchItem(
                          "说明页起跑、贯穿教学视频复测阻抗",
                          _comboData.enableInterleavedLeadOff,
                          (v) {
                        setState(() => _comboData.enableInterleavedLeadOff = v);
                      }),
                      const SizedBox(height: 12),
                      _buildSwitchItem(
                          "全部任务后单独复测阻抗（额外占时）", _comboData.enablePostLeadOff,
                          (v) {
                        setState(() => _comboData.enablePostLeadOff = v);
                      }),
                      const SizedBox(height: 12),
                      _buildSwitchItem(
                          "静息采集", _comboData.enableRestingCollection, (v) {
                        setState(() => _comboData.enableRestingCollection = v);
                      }),
                      const SizedBox(height: 12),
                      _buildSwitchItem("自动生成报告", _comboData.autoGenerateReport,
                          (v) {
                        setState(() => _comboData.autoGenerateReport = v);
                      }),
                      const SizedBox(height: 24),

                      Align(
                        alignment: Alignment.centerLeft,
                        child: _buildLabel("方案描述"),
                      ),
                      TextField(
                        controller: _descController,
                        readOnly: _comboData.isPreset,
                        maxLines: 4,
                        style: const TextStyle(fontSize: 13, height: 1.4),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 24),

            // 右侧列表
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("评估内容序列",
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          Text(
                            _comboData.isPreset
                                ? "预设方案的项目和顺序固定；运行前置项可在左侧调整"
                                : "长按拖拽调整顺序，点击删除移除项目",
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: _comboData.isPreset ? null : _showAddDialog,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text("添加评估项目"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007AFF),
                          foregroundColor: Colors.white,
                          elevation: 0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _selectedItems.isEmpty
                        ? _buildEmptyState()
                        : ReorderableListView.builder(
                            buildDefaultDragHandles: false,
                            padding: const EdgeInsets.only(bottom: 24),
                            onReorder:
                                _comboData.isPreset ? (_, __) {} : _onReorder,
                            itemCount: _selectedItems.length,
                            itemBuilder: (context, index) {
                              final item = _selectedItems[index];
                              return Container(
                                key: ValueKey(item.toString()),
                                margin: const EdgeInsets.only(bottom: 12),
                                child: _buildItemCard(item, index),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 卡片
  // ==========================================
  Widget _buildItemCard(dynamic item, int index) {
    final color = getItemColor(item);
    final icon = getItemIcon(item);
    final title = getItemTitle(item);
    final subTitle = getItemSubTitle(item);
    final duration = getItemDuration(item);
    final isScale = getIsScale(item);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: index,
            enabled: !_comboData.isPreset,
            child: Container(
              width: 44,
              height: 80,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border(right: BorderSide(color: Colors.grey.shade100)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("0${index + 1}",
                      style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Icon(
                    _comboData.isPreset
                        ? Icons.lock_outline
                        : Icons.drag_indicator,
                    color: Colors.grey,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 24, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(subTitle,
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isScale
                  ? Colors.blue.withOpacity(0.1)
                  : Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              "约 $duration min",
              style: TextStyle(
                fontSize: 10,
                color: isScale ? Colors.blue : Colors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isScale
                  ? Colors.blue.withOpacity(0.1)
                  : Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              isScale ? "量表" : "游戏",
              style: TextStyle(
                fontSize: 10,
                color: isScale ? Colors.blue : Colors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            icon: const Icon(Icons.delete_outline,
                color: Colors.redAccent, size: 20),
            onPressed: _comboData.isPreset ? null : () => _removeItem(index),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  // ==========================================
  // Helper 方法
  // ==========================================

  Widget _buildStatItem(String val, String label) {
    return Column(
      children: [
        Text(
          val,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          color: Colors.grey,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSwitchItem(
    String label,
    bool value,
    Function(bool) onChanged,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        CupertinoSwitch(
          value: value,
          activeColor: const Color(0xFF34C759),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.playlist_add,
            size: 60,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 10),
          const Text(
            "列表为空，请添加评估项目",
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 添加项目弹窗
// ==========================================

class _AddItemDialog extends StatefulWidget {
  final List<dynamic> availableItems;
  final Function(List<dynamic>) onConfirm;

  const _AddItemDialog({required this.availableItems, required this.onConfirm});

  @override
  State<_AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<_AddItemDialog> {
  List<dynamic> _selected = [];
  String _searchQuery = "";
  String? _filterType; // null: 全部, 'scale': 量表, 'game': 游戏

  List<dynamic> get _filteredItems {
    var items = widget.availableItems;

    if (_filterType == 'scale') {
      items = items.whereType<Scale>().toList();
    } else if (_filterType == 'game') {
      items = items.whereType<Game>().toList();
    }

    if (_searchQuery.isNotEmpty) {
      items = items.where((item) {
        final title =
            item is Scale ? item.title : (item is Game ? item.title : '');
        return title.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Text("添加评估项目"),
          const Spacer(),
          _buildFilterChip("全部", null),
          const SizedBox(width: 8),
          _buildFilterChip("量表", 'scale'),
          const SizedBox(width: 8),
          _buildFilterChip("游戏", 'game'),
        ],
      ),
      content: SizedBox(
        width: 550,
        height: 450,
        child: Column(
          children: [
            Container(
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF2F2F7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search, color: Colors.grey, size: 20),
                  hintText: "搜索评估项目...",
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.only(bottom: 8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _filteredItems.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off,
                              size: 48, color: Colors.grey.shade300),
                          const SizedBox(height: 8),
                          Text(
                            _searchQuery.isNotEmpty ? "没有找到匹配的项目" : "所有项目已添加",
                            style: TextStyle(
                                color: Colors.grey.shade400, fontSize: 14),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filteredItems.length,
                      itemBuilder: (ctx, idx) {
                        final item = _filteredItems[idx];
                        final isScale = item is Scale;
                        final title =
                            isScale ? item.title : (item as Game).title;
                        final subTitle =
                            isScale ? item.subTitle : (item as Game).subTitle;
                        final icon = isScale ? item.icon : item.icon;
                        final color = isScale ? item.color : item.color;
                        final duration =
                            isScale ? item.duration : (item as Game).duration;
                        final isSelected = _selected.contains(item);

                        return CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: isSelected,
                          activeColor: isScale
                              ? const Color(0xFF007AFF)
                              : const Color(0xFF34C759),
                          title: Text(title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 15)),
                          subtitle: Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Text(subTitle),
                              const SizedBox(
                                width: 20,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  "约 ${duration}min",
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                  ),
                                ),
                              )
                            ],
                          ),
                          secondary: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(icon, size: 18, color: color),
                          ),
                          onChanged: (v) => setState(
                            () => v == true
                                ? _selected.add(item)
                                : _selected.remove(item),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("取消", style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _selected.isEmpty
              ? null
              : () {
                  widget.onConfirm(_selected);
                  Navigator.pop(context);
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF007AFF),
            foregroundColor: Colors.white,
          ),
          child: Text("确认添加 (${_selected.length})"),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String? type) {
    bool isSelected = _filterType == type;
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) =>
          setState(() => _filterType = selected ? type : null),
      selectedColor: type == 'scale'
          ? Colors.blue.withOpacity(0.15)
          : type == 'game'
              ? Colors.green.withOpacity(0.15)
              : Colors.grey.withOpacity(0.15),
      backgroundColor: const Color(0xFFF2F2F7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isSelected
            ? BorderSide(
                color: type == 'scale'
                    ? Colors.blue
                    : type == 'game'
                        ? Colors.green
                        : Colors.grey,
                width: 1.5,
              )
            : BorderSide.none,
      ),
    );
  }
}
