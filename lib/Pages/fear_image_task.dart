import 'dart:math';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/record_manager.dart';
import '../Controller/fear_image_controller.dart';
import '../States/global_state.dart';

// =============================================================================
// 1. 常量配置
// =============================================================================

class FearImageConstants {
  static const int defaultStimulusDurationMs  = 2000;
  static const int defaultInterStimulusMs     = 500;
  static const int defaultCountPerCategory    = 20;
  static const int maxCountPerCategory        = 20;

  static const String baseDir        = 'assets/images/踝膝恐惧';
  static const String ankleSprainDir = '$baseDir/ankle sprain';
  static const String kneeSprainDir  = '$baseDir/knee sprain';
  static const String generalFearDir = '$baseDir/一般恐惧';
  static const String neutralDir     = '$baseDir/一般照片';
}

// =============================================================================
// 2. 枚举与数据模型
// =============================================================================

enum JointMode { ankle, knee }

enum ImageCategory { jointFear, generalFear, neutral }

/// 任务配置（可通过设置页调整并持久化）
class FearImageConfig {
  int stimulusDurationMs;
  int interStimulusMs;
  int countJointFear;
  int countGeneralFear;
  int countNeutral;

  FearImageConfig({
    this.stimulusDurationMs = FearImageConstants.defaultStimulusDurationMs,
    this.interStimulusMs    = FearImageConstants.defaultInterStimulusMs,
    this.countJointFear     = FearImageConstants.defaultCountPerCategory,
    this.countGeneralFear   = FearImageConstants.defaultCountPerCategory,
    this.countNeutral       = FearImageConstants.defaultCountPerCategory,
  });

  int get totalCount => countJointFear + countGeneralFear + countNeutral;
}

/// 运行时单试次（含原始时间戳，写 JSON 前补偿）
class _TrialItem {
  final int index;
  final JointMode jointMode;
  final ImageCategory category;
  final String imagePath;
  DateTime? fixationOnsetRaw;
  DateTime? stimulusOnsetRaw;

  _TrialItem({
    required this.index,
    required this.jointMode,
    required this.category,
    required this.imagePath,
  });
}

// =============================================================================
// 3. 入口页面
// =============================================================================

class FearImagePage extends StatelessWidget {
  const FearImagePage({super.key});

  @override
  Widget build(BuildContext context) => const FearImageConfigView();
}

// =============================================================================
// 4. 设置页（仅配置时间与图数，不选关节类型）
// =============================================================================

class FearImageConfigView extends StatefulWidget {
  const FearImageConfigView({super.key});

  @override
  State<FearImageConfigView> createState() => _FearImageConfigViewState();
}

class _FearImageConfigViewState extends State<FearImageConfigView> {
  final FearImageConfig _config = FearImageConfig();
  static const String _paramsKey = 'fear_image_params';

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final defaults = {
      'stimulusDurationMs': FearImageConstants.defaultStimulusDurationMs,
      'interStimulusMs':    FearImageConstants.defaultInterStimulusMs,
      'countJointFear':     FearImageConstants.defaultCountPerCategory,
      'countGeneralFear':   FearImageConstants.defaultCountPerCategory,
      'countNeutral':       FearImageConstants.defaultCountPerCategory,
    };
    final params = await GlobalState.getInstance().loadGameParams(_paramsKey, defaults);
    if (!mounted) return;
    setState(() {
      _config.stimulusDurationMs = (params['stimulusDurationMs'] as num?)?.toInt() ?? FearImageConstants.defaultStimulusDurationMs;
      _config.interStimulusMs    = (params['interStimulusMs']    as num?)?.toInt() ?? FearImageConstants.defaultInterStimulusMs;
      _config.countJointFear     = (params['countJointFear']     as num?)?.toInt() ?? FearImageConstants.defaultCountPerCategory;
      _config.countGeneralFear   = (params['countGeneralFear']   as num?)?.toInt() ?? FearImageConstants.defaultCountPerCategory;
      _config.countNeutral       = (params['countNeutral']       as num?)?.toInt() ?? FearImageConstants.defaultCountPerCategory;
    });
  }

  void _saveParams() {
    GlobalState.getInstance().saveGameParams(_paramsKey, {
      'stimulusDurationMs': _config.stimulusDurationMs,
      'interStimulusMs':    _config.interStimulusMs,
      'countJointFear':     _config.countJointFear,
      'countGeneralFear':   _config.countGeneralFear,
      'countNeutral':       _config.countNeutral,
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool fromSetting = context.watch<GlobalState>().fromSetting;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 信息卡片
            Container(
              padding: const EdgeInsets.all(24),
              decoration: AppStyle.cardDecoration,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.teal[50],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.image_outlined, color: Colors.teal, size: 32),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "关节恐惧图片任务",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "按固定顺序被动浏览踝/膝关节恐惧图片，无需作答。\n"
                          "图片分三类依次呈现：关节恐惧 → 一般恐惧 → 一般照片。",
                          style: TextStyle(
                            color: AppStyle.textSub,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 参数配置
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppStyle.cardDecoration,
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "展示参数",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _buildSlider(
                    label:     "图片显示时长",
                    valueText: "${_config.stimulusDurationMs} ms",
                    value:     _config.stimulusDurationMs.toDouble(),
                    min: 200, max: 5000, divisions: 48,
                    onChanged: (v) {
                      setState(() => _config.stimulusDurationMs = (v ~/ 100) * 100);
                      _saveParams();
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildSlider(
                    label:     "注视点间隔时长",
                    valueText: "${_config.interStimulusMs} ms",
                    value:     _config.interStimulusMs.toDouble(),
                    min: 200, max: 3000, divisions: 28,
                    onChanged: (v) {
                      setState(() => _config.interStimulusMs = (v ~/ 100) * 100);
                      _saveParams();
                    },
                  ),
                  const Divider(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "各类别显示数量",
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        "共 ${_config.totalCount} 张",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.teal[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildSlider(
                    label:     "关节恐惧图数",
                    valueText: "${_config.countJointFear} 张",
                    value:     _config.countJointFear.toDouble(),
                    min: 1, max: FearImageConstants.maxCountPerCategory.toDouble(),
                    divisions: FearImageConstants.maxCountPerCategory - 1,
                    onChanged: (v) {
                      setState(() => _config.countJointFear = v.round());
                      _saveParams();
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildSlider(
                    label:     "一般恐惧图数",
                    valueText: "${_config.countGeneralFear} 张",
                    value:     _config.countGeneralFear.toDouble(),
                    min: 1, max: FearImageConstants.maxCountPerCategory.toDouble(),
                    divisions: FearImageConstants.maxCountPerCategory - 1,
                    onChanged: (v) {
                      setState(() => _config.countGeneralFear = v.round());
                      _saveParams();
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildSlider(
                    label:     "一般照片图数",
                    valueText: "${_config.countNeutral} 张",
                    value:     _config.countNeutral.toDouble(),
                    min: 1, max: FearImageConstants.maxCountPerCategory.toDouble(),
                    divisions: FearImageConstants.maxCountPerCategory - 1,
                    onChanged: (v) {
                      setState(() => _config.countNeutral = v.round());
                      _saveParams();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 180,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (fromSetting) {
                      _saveParams();
                      EasyLoading.showToast("参数已保存");
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FearImageSelectionView(config: _config),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  child: Text(
                    fromSetting ? "保存" : "下一步",
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSlider({
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            Text(
              valueText,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.teal[700]),
            ),
          ],
        ),
        Slider(
          value:      value.clamp(min, max),
          min:        min,
          max:        max,
          divisions:  divisions,
          activeColor: Colors.teal,
          onChanged:  onChanged,
        ),
      ],
    );
  }
}

// =============================================================================
// 5. 关节类型选择页（进入游戏前确认）
// =============================================================================

class FearImageSelectionView extends StatefulWidget {
  final FearImageConfig config;
  const FearImageSelectionView({super.key, required this.config});

  @override
  State<FearImageSelectionView> createState() => _FearImageSelectionViewState();
}

class _FearImageSelectionViewState extends State<FearImageSelectionView> {
  JointMode? _selectedMode;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("选择评估关节")),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 说明文字
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.teal[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  "请选择本次评估的关节类型。\n"
                  "图片将按顺序全屏依次显示，请保持注意力集中，无需作答。",
                  style: TextStyle(fontSize: 14, height: 1.5),
                ),
              ),
              const SizedBox(height: 32),

              // 选择卡片
              const Text("关节类型", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _buildJointCard(JointMode.ankle, "踝关节", Icons.directions_run)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildJointCard(JointMode.knee,  "膝关节", Icons.directions_walk)),
                ],
              ),
              const SizedBox(height: 28),

              // 摘要（选中后显示）
              if (_selectedMode != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "本次将展示 ${widget.config.totalCount} 张图片",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 8),
                      _summaryRow("关节恐惧图", "${widget.config.countJointFear} 张"),
                      _summaryRow("一般恐惧图", "${widget.config.countGeneralFear} 张"),
                      _summaryRow("一般照片",   "${widget.config.countNeutral} 张"),
                      const Divider(height: 16),
                      _summaryRow("图片时长",   "${widget.config.stimulusDurationMs} ms"),
                      _summaryRow("间隔时长",   "${widget.config.interStimulusMs} ms"),
                    ],
                  ),
                ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _selectedMode == null ? null : _startGame,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey[300],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  child: Text(
                    _selectedMode == null ? "请先选择关节类型" : "开始测评",
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJointCard(JointMode mode, String label, IconData icon) {
    final isSelected = _selectedMode == mode;
    return GestureDetector(
      onTap: () => setState(() => _selectedMode = mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.teal : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? Colors.teal : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isSelected ? 0.10 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, size: 40, color: isSelected ? Colors.white : Colors.grey[600]),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : AppStyle.textMain,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppStyle.textSub)),
          Text(value,  style: const TextStyle(fontSize: 13, color: AppStyle.textSub, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Future<void> _startGame() async {
    if (_selectedMode == null) return;

    final deviceId = await _getDeviceId();
    if (deviceId.isEmpty) {
      EasyLoading.showToast("请添加设备");
      return;
    }
    if (!GlobalState.getInstance().isDeviceConnected(deviceId)) {
      EasyLoading.showToast("请连接设备");
      return;
    }

    final success = await RecordManager.instance.safeStartRecord();
    if (!success) {
      EasyLoading.showToast("录制启动失败");
      return;
    }

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => FearImageGameEngine(
            config:    widget.config,
            jointMode: _selectedMode!,
          ),
        ),
      );
    }
  }

  Future<String> _getDeviceId() async {
    final params = await GlobalState.getInstance().loadGameParams(
      'common_params_deviceId',
      {'deviceId': ''},
    );
    return params['deviceId'] as String? ?? '';
  }
}

// =============================================================================
// 6. 游戏引擎
// =============================================================================

enum _GamePhase { loading, fixation, stimulus }

class FearImageGameEngine extends StatefulWidget {
  final FearImageConfig config;
  final JointMode jointMode;

  const FearImageGameEngine({
    super.key,
    required this.config,
    required this.jointMode,
  });

  @override
  State<FearImageGameEngine> createState() => _FearImageGameEngineState();
}

class _FearImageGameEngineState extends State<FearImageGameEngine> {
  bool         _isRunning         = true;
  _GamePhase   _phase             = _GamePhase.loading;
  String?      _loadError;
  String?      _currentImagePath;

  List<_TrialItem>          _trialSequence   = [];
  final List<FearImageTrialData> _completedTrials = [];

  double    _frameCompensationMs = 16.67;
  DateTime? _sessionStartTime;

  final FearImageController _controller = FearImageController();

  @override
  void initState() {
    super.initState();
    _sessionStartTime = DateTime.now();
    _detectRefreshRate();
    // 首帧渲染后再加载图片，确保 context 完整
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadImages());
  }

  @override
  void dispose() {
    _isRunning = false;
    super.dispose();
  }

  // ── 刷新率检测 ────────────────────────────────────────────
  void _detectRefreshRate() {
    try {
      final displays = WidgetsBinding.instance.platformDispatcher.displays;
      if (displays.isNotEmpty) {
        final hz = displays.first.refreshRate;
        if (hz > 0) {
          _frameCompensationMs = 1000.0 / hz;
          print('[FearImage] 刷新率: ${hz.toStringAsFixed(1)}Hz，单帧补偿: ${_frameCompensationMs.toStringAsFixed(2)}ms');
        }
      }
    } catch (e) {
      print('[FearImage] 刷新率检测失败，使用默认60Hz: $e');
    }
  }

  // ── 图片资源加载 ──────────────────────────────────────────
  Future<void> _loadImages() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final allKeys  = manifest.listAssets();

      List<String> _imagesIn(String dir) {
        return allKeys.where((k) {
          if (!k.startsWith('$dir/')) return false;
          final l = k.toLowerCase();
          return l.endsWith('.png') || l.endsWith('.bmp') ||
                 l.endsWith('.jpg') || l.endsWith('.jpeg');
        }).toList()
          ..sort();
      }

      final jointDir = widget.jointMode == JointMode.ankle
          ? FearImageConstants.ankleSprainDir
          : FearImageConstants.kneeSprainDir;

      final jointFearPaths   = _imagesIn(jointDir).take(widget.config.countJointFear).toList();
      final generalFearPaths = _imagesIn(FearImageConstants.generalFearDir).take(widget.config.countGeneralFear).toList();
      final neutralPaths     = _imagesIn(FearImageConstants.neutralDir).take(widget.config.countNeutral).toList();

      if (jointFearPaths.isEmpty) {
        setState(() => _loadError = '未找到关节恐惧图片，请检查 assets/images/踝膝恐惧/ 目录');
        return;
      }
      if (generalFearPaths.isEmpty) {
        setState(() => _loadError = '未找到一般恐惧图片，请检查 assets/images/踝膝恐惧/一般恐惧/');
        return;
      }
      if (neutralPaths.isEmpty) {
        setState(() => _loadError = '未找到一般照片，请检查 assets/images/踝膝恐惧/一般照片/');
        return;
      }

      // 伪随机均匀交织序列
      // 种子由三类图片数量决定：相同配置 → 相同顺序（可复现）
      final int seed = widget.config.countJointFear * 10000 +
                       widget.config.countGeneralFear * 100 +
                       widget.config.countNeutral;
      final rng = Random(seed);

      // 各类别内部随机打乱（种子固定，顺序可复现）
      final shuffledJoint   = List<String>.from(jointFearPaths)..shuffle(rng);
      final shuffledGeneral = List<String>.from(generalFearPaths)..shuffle(rng);
      final shuffledNeutral = List<String>.from(neutralPaths)..shuffle(rng);

      // 生成交织的类别顺序（同类不连续）
      final categorySeq = _buildInterleavedSequence(
        widget.config.countJointFear,
        widget.config.countGeneralFear,
        widget.config.countNeutral,
        rng,
      );

      // 按类别顺序依次取图片
      final catIdx = {
        ImageCategory.jointFear:   0,
        ImageCategory.generalFear: 0,
        ImageCategory.neutral:     0,
      };
      final seq = <_TrialItem>[];
      for (final cat in categorySeq) {
        final String path;
        switch (cat) {
          case ImageCategory.jointFear:   path = shuffledJoint[catIdx[cat]!];
          case ImageCategory.generalFear: path = shuffledGeneral[catIdx[cat]!];
          case ImageCategory.neutral:     path = shuffledNeutral[catIdx[cat]!];
        }
        catIdx[cat] = catIdx[cat]! + 1;
        seq.add(_TrialItem(
          index:     seq.length,
          jointMode: widget.jointMode,
          category:  cat,
          imagePath: path,
        ));
      }
      _trialSequence = seq;

      // 预缓存所有图片，避免播放时卡顿
      for (final item in _trialSequence) {
        if (!mounted || !_isRunning) return;
        await precacheImage(AssetImage(item.imagePath), context);
      }

      if (!mounted || !_isRunning) return;
      _runTrial(0);
    } catch (e) {
      if (mounted) setState(() => _loadError = '图片加载失败: $e');
    }
  }

  // ── 单试次循环 ────────────────────────────────────────────
  Future<void> _runTrial(int idx) async {
    if (!_isRunning || !mounted) return;

    final item = _trialSequence[idx];

    // ── Fixation（注视点 "+"）────────────────────────────
    setState(() { _phase = _GamePhase.fixation; });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isRunning) {
        item.fixationOnsetRaw = DateTime.now();
        _sendMarker(90); // fixation onset
      }
    });

    await Future.delayed(Duration(milliseconds: widget.config.interStimulusMs));
    if (!_isRunning || !mounted) return;

    // ── Stimulus（图片）──────────────────────────────────
    _currentImagePath = item.imagePath;
    setState(() { _phase = _GamePhase.stimulus; });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isRunning) {
        item.stimulusOnsetRaw = DateTime.now();
        _sendMarker(_markerCode(item));
      }
    });

    await Future.delayed(Duration(milliseconds: widget.config.stimulusDurationMs));
    if (!_isRunning || !mounted) return;

    // ── 记录本试次数据 ────────────────────────────────────
    _completedTrials.add(_buildTrialData(item));

    // ── 下一试次或结束 ────────────────────────────────────
    final nextIdx = idx + 1;
    if (nextIdx < _trialSequence.length) {
      _runTrial(nextIdx);
    } else {
      _finishGame("完成所有试次");
    }
  }

  /// 生成均匀交织的类别序列（同类图片不连续出现）。
  ///
  /// 算法：维护一个待选池，每步随机选取一个与上次类别不同的项。
  /// 若所有剩余项均与上次相同（仅在某类数量超过总数一半时触发），
  /// 则退化为任意选取（保证不死循环）。
  List<ImageCategory> _buildInterleavedSequence(
    int countJF, int countGF, int countN, Random rng) {
    final pool = <ImageCategory>[
      ...List.filled(countJF, ImageCategory.jointFear),
      ...List.filled(countGF, ImageCategory.generalFear),
      ...List.filled(countN, ImageCategory.neutral),
    ];

    final result = <ImageCategory>[];
    while (pool.isNotEmpty) {
      final last = result.isEmpty ? null : result.last;
      final validIdx = <int>[];
      for (int i = 0; i < pool.length; i++) {
        if (pool[i] != last) validIdx.add(i);
      }
      final candidates = validIdx.isEmpty
          ? List.generate(pool.length, (i) => i)
          : validIdx;
      final chosen = candidates[rng.nextInt(candidates.length)];
      result.add(pool[chosen]);
      pool.removeAt(chosen);
    }
    return result;
  }

  FearImageTrialData _buildTrialData(_TrialItem item) {
    final comp = _frameCompensationMs.round();
    return FearImageTrialData(
      trialIndex:         item.index + 1,
      jointMode:          item.jointMode.name,
      category:           item.category.name,
      imagePath:          item.imagePath,
      stimulusDurationMs: widget.config.stimulusDurationMs,
      interStimulusMs:    widget.config.interStimulusMs,
      fixationOnset:      (item.fixationOnsetRaw?.millisecondsSinceEpoch ?? 0) + comp,
      stimulusOnset:      (item.stimulusOnsetRaw?.millisecondsSinceEpoch ?? 0) + comp,
    );
  }

  int _markerCode(_TrialItem item) {
    final base = item.jointMode == JointMode.ankle ? 10 : 20;
    switch (item.category) {
      case ImageCategory.jointFear:   return base + 1; // 11 踝/21 膝
      case ImageCategory.generalFear: return base + 2; // 12/22
      case ImageCategory.neutral:     return base + 3; // 13/23
    }
  }

  /// EEG 打标接口
  /// TODO: 确认 SDK 方法名后取消注释
  void _sendMarker(int code) {
    // try {
    //   EPStudioSdkFlutter.instance.sendEvent(code);
    // } catch (_) {}
  }

  // ── 结束任务 ──────────────────────────────────────────────
  Future<void> _finishGame(String reason) async {
    if (!_isRunning) return;
    _isRunning = false;

    print('🛑 [FearImage] 任务结束: $reason（已完成 ${_completedTrials.length} 个试次）');

    final recordingFolderPath = GlobalStates.instance.currentRecord?.storagePath;
    final currentPatientName  = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;

    await RecordManager.instance.safeStopRecord();
    await Future.delayed(const Duration(seconds: 1));

    final reportData = _buildReportData();

    if (reportData.guineaPigId != null && reportData.guineaPigId!.isNotEmpty) {
      print('💾 [FearImage] 保存行为学数据（被试: ${reportData.guineaPigId}）...');
      final localId = await _controller.saveToLocal(reportData);

      if (recordingFolderPath != null && currentPatientName != null) {
        await _controller.saveToRecordingFolder(reportData, recordingFolderPath, currentPatientName);
      }

      final uploadOk = await _controller.uploadToCloud(localId);
      if (!uploadOk) print('⚠️ [FearImage] 上传失败，数据已保存到本地待同步');
    } else {
      print('⚠️ [FearImage] 未选择被试者，跳过行为学数据保存');
    }

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => FearImageReportView(
            reportData: reportData,
            endReason:  reason,
          ),
        ),
      );
    }
  }

  FearImageReportData _buildReportData() {
    final patientId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    final nowMs     = DateTime.now().millisecondsSinceEpoch;
    final startMs   = _sessionStartTime?.millisecondsSinceEpoch ?? nowMs;
    final endMs     = _completedTrials.isEmpty
        ? nowMs
        : _completedTrials.last.stimulusOnset + widget.config.stimulusDurationMs;

    return FearImageReportData(
      recordId:           nowMs.toString(),
      guineaPigId:        patientId,
      sessionId:          startMs.toString(),
      jointMode:          widget.jointMode.name,
      startTime:          startMs,
      endTime:            endMs,
      totalTrials:        _completedTrials.length,
      countJointFear:     widget.config.countJointFear,
      countGeneralFear:   widget.config.countGeneralFear,
      countNeutral:       widget.config.countNeutral,
      stimulusDurationMs: widget.config.stimulusDurationMs,
      interStimulusMs:    widget.config.interStimulusMs,
      trials:             _completedTrials,
    );
  }

  // ── UI ────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon:    const Icon(Icons.close),
            tooltip: "结束测评",
            onPressed: () => _finishGame("用户主动退出"),
          ),
          title: Text(
            "${widget.jointMode == JointMode.ankle ? '踝关节' : '膝关节'}  "
            "${_completedTrials.length}/${_trialSequence.isEmpty ? '—' : _trialSequence.length}",
            style: const TextStyle(fontSize: 14),
          ),
        ),
        body: Center(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    // 加载失败
    if (_loadError != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 48),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(_loadError!, style: const TextStyle(color: Colors.white70, fontSize: 13), textAlign: TextAlign.center),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => _finishGame("加载失败退出"),
            child: const Text("返回"),
          ),
        ],
      );
    }

    switch (_phase) {
      case _GamePhase.loading:
        return const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white54),
            SizedBox(height: 16),
            Text("正在加载图片资源...", style: TextStyle(color: Colors.white54, fontSize: 14)),
          ],
        );

      case _GamePhase.fixation:
        return const Text(
          '+',
          style: TextStyle(color: Colors.white, fontSize: 80, fontWeight: FontWeight.w100),
        );

      case _GamePhase.stimulus:
        return _currentImagePath != null
            ? Image.asset(
                _currentImagePath!,
                fit:    BoxFit.contain,
                width:  double.infinity,
                height: double.infinity,
              )
            : const SizedBox.shrink();
    }
  }
}

// =============================================================================
// 7. 报告页
// =============================================================================

class FearImageReportView extends StatelessWidget {
  final FearImageReportData reportData;
  final String endReason;

  const FearImageReportView({
    super.key,
    required this.reportData,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    final durationSec  = ((reportData.endTime - reportData.startTime) / 1000).round();
    final jointLabel   = reportData.jointMode == 'ankle' ? '踝关节' : '膝关节';

    return Scaffold(
      appBar: AppBar(title: const Text("恐惧图片任务 · 完成报告")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // 完成横幅
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Colors.teal.shade400, Colors.teal.shade700]),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: Colors.teal.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10)),
                ],
              ),
              child: Column(
                children: [
                  const Icon(Icons.check_circle_outline, color: Colors.white, size: 52),
                  const SizedBox(height: 12),
                  const Text("任务完成", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(endReason, style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 统计卡片
            Row(
              children: [
                _statCard("关节类型",   jointLabel,                      Icons.accessibility,    Colors.teal),
                const SizedBox(width: 16),
                _statCard("已展示",     "${reportData.totalTrials} 张", Icons.image_outlined,   Colors.blue),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _statCard("图片时长",   "${reportData.stimulusDurationMs} ms", Icons.timer_outlined,   Colors.orange),
                const SizedBox(width: 16),
                _statCard("总用时",     "$durationSec 秒",                     Icons.hourglass_bottom, Colors.purple),
              ],
            ),
            const SizedBox(height: 24),

            // 分类明细
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("展示明细", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  _detailRow("关节恐惧图", "${reportData.countJointFear} 张",   Colors.red.shade400),
                  _detailRow("一般恐惧图", "${reportData.countGeneralFear} 张", Colors.orange.shade400),
                  _detailRow("一般照片",   "${reportData.countNeutral} 张",     Colors.green.shade400),
                ],
              ),
            ),
            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                ),
                onPressed: () => context.go('/'),
                child: const Text("返回主页"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(fontSize: 14)),
            ],
          ),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}
