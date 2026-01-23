/**
 * 难度等级调整算法
 *
 * [maxLevels]: 每个等级的最大值列表，例如 [3,5,8]
 * [currentLevels]: 当前等级列表，例如 [2,2,6]
 * [operation]: 操作类型，'up' 表示升级，'down' 表示降级
 *
 * 返回调整后的等级列表
 */
List<int> adjustDifficulty(List<int> maxLevels, List<int> currentLevels, String operation) {
  List<int> result = List.from(currentLevels);
  int length = maxLevels.length;

  if (operation == 'up') {
    // 升级操作
    for (int i = length - 1; i >= 0; i--) {
      if (result[i] < maxLevels[i]) {
        // 当前位可以升级
        result[i]++;
        // 右边的位重置为1（最小值）
        for (int j = i + 1; j < length; j++) {
          result[j] = 1;
        }
        print("currentLevels : ${currentLevels} - ${operation}");
        print("result : ${result}");
        return result;
      }
    }
    // 所有位都达到最大值，保持不变
    print("currentLevels : ${currentLevels} - ${operation}");
    print("result : ${result}");
    return result;
  }
  else if (operation == 'down') {
    // 降级操作
    for (int i = length - 1; i >= 0; i--) {
      if (result[i] > 1) {
        // 当前位可以降级
        result[i]--;
        // 右边的位重置为最大值
        for (int j = i + 1; j < length; j++) {
          result[j] = maxLevels[j];
        }
        print("currentLevels : ${currentLevels} - ${operation}");
        print("result : ${result}");
        return result;
      }
    }
    // 所有位都达到最小值，保持不变
    print("currentLevels : ${currentLevels} - ${operation}");
    print("result : ${result}");
    return result;
  }
  print("currentLevels : ${currentLevels} - ${operation}");
  print("result : ${result}");
  return result;
}