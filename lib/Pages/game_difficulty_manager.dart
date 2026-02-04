// 修复版本：正确的游戏难度算法

/// 游戏难度管理器（基于连续难度值）
class GameDifficultyManager {
  final List<int> maxLevels;
  final List<double> weights;
  List<int> currentLevels;
  double _currentDifficulty; // 连续的归一化难度值 (0-1)
  
  /// 调整历史（可选，用于调试）
  final List<Map<String, dynamic>> _adjustmentHistory = [];

  GameDifficultyManager({
    required this.maxLevels,
    required this.weights,
    List<int>? initialLevels,
  }) : 
    currentLevels = initialLevels ?? List.filled(maxLevels.length, 1),
    _currentDifficulty = 0.0 { // 初始化为0，然后从初始级别计算
    
    // 验证权重总和接近1
    double sum = weights.reduce((a, b) => a + b);
    if ((sum - 1.0).abs() > 0.001) {
      throw ArgumentError('权重总和应为1，当前为$sum');
    }
    
    // 从初始级别计算连续难度值
    _currentDifficulty = _calculateNormalizedDifficulty(currentLevels);
    
    // 记录初始状态
    _recordAdjustment('INIT', 0.0, currentLevels, _currentDifficulty);
  }

  /// 计算级别的归一化难度
  double _calculateNormalizedDifficulty(List<int> levels) {
    double difficulty = 0;
    for (int i = 0; i < levels.length; i++) {
      difficulty += weights[i] * (levels[i] / maxLevels[i]);
    }
    return difficulty;
  }

  /// 从连续难度值计算最佳整数级别
  List<int> _calculateLevelsFromDifficulty(double targetDifficulty) {
    // 目标难度必须在0-1范围内
    targetDifficulty = targetDifficulty.clamp(0.0, 1.0);
    
    if (targetDifficulty < 0.001) {
      return List.filled(maxLevels.length, 1);
    }
    if (targetDifficulty > 0.999) {
      return List.from(maxLevels);
    }
    
    // 使用贪心算法：从最低难度开始，逐步升级直到接近目标难度
    List<int> levels = List.filled(maxLevels.length, 1);
    double currentDiff = _calculateNormalizedDifficulty(levels);
    double remaining = targetDifficulty - currentDiff;
    
    // 计算每个维度升级1级对难度的贡献
    List<double> upgradeImpacts = [];
    for (int i = 0; i < maxLevels.length; i++) {
      upgradeImpacts.add(weights[i] / maxLevels[i]);
    }
    
    // 继续升级直到无法再接近目标
    while (remaining > 0.001) {
      // 找出所有可以升级且升级后不超过目标难度的维度
      List<Map<String, dynamic>> candidates = [];
      
      for (int i = 0; i < maxLevels.length; i++) {
        if (levels[i] < maxLevels[i]) {
          double impact = upgradeImpacts[i];
          // 检查升级后是否会更接近目标（或略微超过）
          double newDiff = currentDiff + impact;
          double newRemaining = targetDifficulty - newDiff;
          
          // 如果升级后更接近目标，或者略超过但幅度不大
          if (newRemaining.abs() <= remaining.abs() + 0.001) {
            candidates.add({
              'index': i,
              'impact': impact,
              'newRemaining': newRemaining.abs(),
            });
          }
        }
      }
      
      if (candidates.isEmpty) break;
      
      // 选择使调整后剩余差值最小的维度
      candidates.sort((a, b) => a['newRemaining'].compareTo(b['newRemaining']));
      int bestIndex = candidates[0]['index'];
      
      // 升级该维度
      levels[bestIndex]++;
      currentDiff += upgradeImpacts[bestIndex];
      remaining = targetDifficulty - currentDiff;
    }
    
    return levels;
  }

  /// 记录调整历史
  void _recordAdjustment(String type, double adjustment, List<int> levels, double difficulty) {
    _adjustmentHistory.add({
      'timestamp': DateTime.now(),
      'type': type,
      'adjustment': adjustment,
      'levels': List.from(levels),
      'difficulty': difficulty,
      'levelsChanged': levels.toString() != currentLevels.toString(),
    });
  }

  /// 调整难度
  void adjustDifficulty(int direction, double adjustmentFactor) {
    print("调整难度 : adjustDifficulty");
    // 确保调整系数在0-1范围内
    adjustmentFactor = adjustmentFactor.clamp(0.0, 1.0);
    
    // 计算新的连续难度值
    double newDifficulty = _currentDifficulty + direction * adjustmentFactor;
    newDifficulty = newDifficulty.clamp(0.0, 1.0);
    
    // 计算新旧难度差值
    double difficultyChange = (newDifficulty - _currentDifficulty).abs();
    
    // 更新连续难度值（总是更新，无论级别是否改变）
    _currentDifficulty = newDifficulty;
    
    // 根据新的连续难度值计算整数级别
    List<int> potentialNewLevels = _calculateLevelsFromDifficulty(_currentDifficulty);
    
    // 检查级别是否实际发生变化
    bool levelsChanged = false;
    for (int i = 0; i < currentLevels.length; i++) {
      if (currentLevels[i] != potentialNewLevels[i]) {
        levelsChanged = true;
        break;
      }
    }
    
    // 只有在级别实际发生变化时才更新
    if (levelsChanged) {
      currentLevels = potentialNewLevels;
    }
    
    // 记录调整
    _recordAdjustment(
      levelsChanged ? 'ADJUST_WITH_CHANGE' : 'ADJUST_NO_CHANGE',
      direction * adjustmentFactor,
      currentLevels,
      _currentDifficulty,
    );
  }

  /// 获取当前连续难度值 (0-1)
  double getContinuousDifficulty() {
    return double.parse(_currentDifficulty.toStringAsFixed(4));
  }
  
  /// 获取基于当前级别的归一化难度
  double getLevelBasedDifficulty() {
    return double.parse(_calculateNormalizedDifficulty(currentLevels).toStringAsFixed(4));
  }
  
  /// 获取难度百分比 (0-100%)
  double getDifficultyPercentage() {
    return double.parse((_currentDifficulty * 100).toStringAsFixed(1));
  }
  
  /// 重置难度到最低级别
  void reset() {
    _currentDifficulty = 0.0;
    currentLevels = List.filled(maxLevels.length, 1);
    _recordAdjustment('RESET', 0.0, currentLevels, _currentDifficulty);
  }
  
  /// 设置到指定难度百分比
  void setDifficulty(double percentage) {
    double newDifficulty = (percentage / 100.0).clamp(0.0, 1.0);
    _currentDifficulty = newDifficulty;
    currentLevels = _calculateLevelsFromDifficulty(_currentDifficulty);
    _recordAdjustment('SET', percentage, currentLevels, _currentDifficulty);
  }
  
  /// 获取调整历史（可选）
  List<Map<String, dynamic>> getAdjustmentHistory() {
    return List.from(_adjustmentHistory);
  }
  
  /// 获取调试信息
  Map<String, dynamic> getDebugInfo() {
    return {
      'currentLevels': List.from(currentLevels),
      'continuousDifficulty': getContinuousDifficulty(),
      'levelBasedDifficulty': getLevelBasedDifficulty(),
      'difficultyPercentage': getDifficultyPercentage(),
      'adjustmentHistoryLength': _adjustmentHistory.length,
      'lastAdjustment': _adjustmentHistory.isNotEmpty 
          ? _adjustmentHistory.last 
          : null,
    };
  }
  
  /// 计算每个维度的贡献度
  List<double> getDimensionContributions() {
    List<double> contributions = [];
    for (int i = 0; i < currentLevels.length; i++) {
      double contribution = weights[i] * (currentLevels[i] / maxLevels[i]);
      contributions.add(double.parse(contribution.toStringAsFixed(3)));
    }
    return contributions;
  }
}

/// 测试函数
void testFixedAlgorithm() {
  print('=== 修复版本：正确的游戏难度算法 ===\n');
  
  // 测试你的例子
  print('测试1：你的例子（连续微小调整）');
  final manager = GameDifficultyManager(
    maxLevels: [2, 3, 5],
    weights: [0.5, 0.3, 0.2],
    initialLevels: [1, 3, 5],
  );

  print('初始状态:');
  print('  当前连续难度: ${manager.getContinuousDifficulty()}');
  print('  当前级别难度: ${manager.getLevelBasedDifficulty()}');
  print('  当前级别: ${manager.currentLevels}');
  print('  难度百分比: ${manager.getDifficultyPercentage()}%');
  print('  各维度贡献: ${manager.getDimensionContributions()}');
  
  // 验证初始状态是否正确
  print('  验证: 0.5*(1/2) + 0.3*(3/3) + 0.2*(5/5) = 0.25 + 0.3 + 0.2 = 0.75 ✓');
  
  // 第一次调整：增加5%
  print('\n第一次调整：增加5%难度');
  double before = manager.getContinuousDifficulty();
  manager.adjustDifficulty(1, 0.05);
  double after = manager.getContinuousDifficulty();
  print('  连续难度: ${manager.getContinuousDifficulty()} (目标: $before + 0.05 = ${before + 0.05})');
  print('  级别难度: ${manager.getLevelBasedDifficulty()}');
  print('  当前级别: ${manager.currentLevels}');
  print('  难度百分比: ${manager.getDifficultyPercentage()}%');
  
  // 验证：级别不应该变化，因为0.05的调整小于任何维度调整1级的最小影响
  // 维度0: 调整1级影响 = 0.5/2 = 0.25
  // 维度1: 调整1级影响 = 0.3/3 = 0.1 (已满)
  // 维度2: 调整1级影响 = 0.2/5 = 0.04 (已满)
  print('  验证: 维度0调整1级需要0.25难度，维度1已满，维度2已满');
  print('        +0.05 < 0.25，所以级别应该保持不变 ✓');
  
  if (manager.currentLevels[0] == 1 && manager.currentLevels[1] == 3 && manager.currentLevels[2] == 5) {
    print('  ✓ 级别正确保持不变: [1, 3, 5]');
  } else {
    print('  ✗ 级别错误变化: ${manager.currentLevels}');
  }
  
  // 第二次调整：再增加5%
  print('\n第二次调整：再增加5%难度');
  before = manager.getContinuousDifficulty();
  manager.adjustDifficulty(1, 0.05);
  after = manager.getContinuousDifficulty();
  print('  连续难度: ${manager.getContinuousDifficulty()} (目标: $before + 0.05 = ${before + 0.05})');
  print('  级别难度: ${manager.getLevelBasedDifficulty()}');
  print('  当前级别: ${manager.currentLevels}');
  print('  难度百分比: ${manager.getDifficultyPercentage()}%');
  
  // 第三次调整：再增加5% (总共增加15%)
  print('\n第三次调整：再增加5%难度 (总共+15%)');
  before = manager.getContinuousDifficulty();
  manager.adjustDifficulty(1, 0.05);
  after = manager.getContinuousDifficulty();
  print('  连续难度: ${manager.getContinuousDifficulty()} (目标: $before + 0.05 = ${before + 0.05})');
  print('  级别难度: ${manager.getLevelBasedDifficulty()}');
  print('  当前级别: ${manager.currentLevels}');
  print('  难度百分比: ${manager.getDifficultyPercentage()}%');
  
  // 现在连续难度应该是 0.75 + 0.15 = 0.90
  // 哪个维度应该升级？让我们计算：
  // 维度0: 从1升到2增加0.25难度
  // 当前连续难度0.90，级别难度0.75，差0.15
  // 0.15 < 0.25，所以维度0不应该升级
  print('  验证: 连续难度0.90 - 级别难度0.75 = 0.15');
  print('        维度0升级需要0.25 > 0.15，所以不应该升级');
  print('        维度1已满，维度2已满');
  print('        所以级别应该保持不变');
  
  // 第四次调整：再增加10% (总共增加25%)
  print('\n第四次调整：再增加10%难度 (总共+25%)');
  before = manager.getContinuousDifficulty();
  manager.adjustDifficulty(1, 0.10);
  after = manager.getContinuousDifficulty();
  print('  连续难度: ${manager.getContinuousDifficulty()} (目标: $before + 0.10 = ${before + 0.10})');
  print('  级别难度: ${manager.getLevelBasedDifficulty()}');
  print('  当前级别: ${manager.currentLevels}');
  print('  难度百分比: ${manager.getDifficultyPercentage()}%');
  
  // 现在连续难度应该是 0.90 + 0.10 = 1.0
  // 维度0升级需要0.25，当前差0.25，正好可以升级
  if (manager.currentLevels[0] == 2) {
    print('  ✓ 维度0从1升级到2，正确触发级别变化！');
    print('  验证: 连续难度1.0 - 级别难度0.75 = 0.25');
    print('        维度0升级正好需要0.25，应该升级 ✓');
  } else {
    print('  ✗ 维度0没有升级，当前: ${manager.currentLevels[0]}');
  }
  
  // 测试2：逐步增加难度
  print('\n\n测试2：从最低难度逐步增加');
  final manager2 = GameDifficultyManager(
    maxLevels: [5, 5, 5],
    weights: [0.5, 0.3, 0.2],
    initialLevels: [1, 1, 1],
  );
  
  print('初始状态: 连续难度${manager2.getContinuousDifficulty()}, 级别${manager2.currentLevels}');
  
  // 逐步增加难度
  for (int i = 1; i <= 20; i++) {
    manager2.adjustDifficulty(1, 0.05); // 每次增加5%
    
    // 只打印级别变化的时候
    List<int> prevLevels = i == 1 ? [1, 1, 1] : manager2.currentLevels;
    
    // 注意：我们需要检查级别是否真的变化了
    // 为了演示，我们每5次调整打印一次
    if (i == 1 || i % 5 == 0) {
      double percentage = manager2.getDifficultyPercentage();
      print('  第$i次调整(总共${(i*5)}%): 连续难度${manager2.getContinuousDifficulty().toStringAsFixed(3)}, ' +
            '级别${manager2.currentLevels}, ${percentage.toStringAsFixed(1)}%');
    }
  }
  
  // 测试3：显示调整历史
  print('\n\n测试3：显示调整历史');
  final history = manager.getAdjustmentHistory();
  print('调整历史 (共${history.length}次):');
  for (int i = 0; i < history.length; i++) {
    final entry = history[i];
    if (i == 0) continue; // 跳过INIT
    print('  ${i}. ${entry['type']}: 调整${entry['adjustment']}, ' +
          '难度${entry['difficulty'].toStringAsFixed(3)}, ' +
          '级别${entry['levels']}, ' +
          '级别变化: ${entry['levelsChanged']}');
  }
}

/// 辅助函数：计算每个维度升级1级的影响
void calculateUpgradeImpacts() {
  print('\n=== 升级影响计算 ===');
  
  List<int> maxLevels = [2, 3, 5];
  List<double> weights = [0.5, 0.3, 0.2];
  
  print('各维度升级1级的影响:');
  for (int i = 0; i < maxLevels.length; i++) {
    double impact = weights[i] / maxLevels[i];
    print('  维度$i: 权重${weights[i]}, 最大值${maxLevels[i]}, 升级1级影响: ${impact.toStringAsFixed(3)}');
  }
  
  print('\n从不同级别开始的升级影响:');
  
  // 从 [1, 3, 5] 开始
  List<int> startLevels = [1, 3, 5];
  print('  初始级别: $startLevels');
  for (int i = 0; i < maxLevels.length; i++) {
    if (startLevels[i] < maxLevels[i]) {
      double impact = weights[i] / maxLevels[i];
      print('    维度$i: 可以从${startLevels[i]}升级到${startLevels[i]+1}, 影响: ${impact.toStringAsFixed(3)}');
    } else {
      print('    维度$i: 已经达到最大值${maxLevels[i]}');
    }
  }
}

/// 主函数
void main() {
  // testFixedAlgorithm();
  // calculateUpgradeImpacts();
  GameDifficultyManager manager = GameDifficultyManager(
    maxLevels: [2, 3, 5],
    weights: [0.5, 0.3, 0.2],
    initialLevels: [1, 1, 1],
  );
  double d1 = manager.getDifficultyPercentage();
  double p = (100.0-d1)/4.0;
  print('p: $p');
  for (int i = 0; i < 5; i++) {
    manager.setDifficulty(d1+p*i);
    print('levle ${i+1}');
    print('${manager._currentDifficulty}');
    print('${manager.currentLevels}');
  }

}