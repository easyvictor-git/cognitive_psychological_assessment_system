import 'dart:collection';

import 'package:flutter/material.dart';

/// 剑桥袜带 / 伦敦塔：三柱容量（左→右：1、2、3 球）。
const List<int> kSocPegCapacities = [1, 2, 3];

/// 标准目标：红(1) 在 1 球袋，绿(2) 在 2 球袋，蓝(3) 在 3 球袋。
const List<List<int>> kSocStandardTarget = [
  [1],
  [2],
  [3],
];

/// 球色：1=红 2=绿 3=蓝（列表底→顶，末元素为最上层）。
const Map<int, Color> kSocBallColors = {
  1: Color(0xFFE53935),
  2: Color(0xFF43A047),
  3: Color(0xFF1E88E5),
};

List<List<int>> socCloneStacks(List<List<int>> stacks) =>
    stacks.map((peg) => List<int>.from(peg)).toList();

bool socStacksEqual(List<List<int>> a, List<List<int>> b) {
  for (var i = 0; i < 3; i++) {
    if (a[i].length != b[i].length) return false;
    for (var j = 0; j < a[i].length; j++) {
      if (a[i][j] != b[i][j]) return false;
    }
  }
  return true;
}

int socTotalBalls(List<List<int>> stacks) =>
    stacks.fold<int>(0, (sum, peg) => sum + peg.length);

bool socCanMoveBall(
  List<List<int>> stacks,
  int from,
  int to, {
  bool enforceHanoiRules = false,
}) {
  if (from == to || from < 0 || from > 2 || to < 0 || to > 2) return false;
  if (stacks[from].isEmpty) return false;
  if (stacks[to].length >= kSocPegCapacities[to]) return false;
  if (enforceHanoiRules && stacks[to].isNotEmpty && stacks[to].last < stacks[from].last) {
    return false;
  }
  return true;
}

void socMoveBall(List<List<int>> stacks, int from, int to) {
  final ball = stacks[from].removeLast();
  stacks[to].add(ball);
}

Color socBallColor(int ballId) => kSocBallColors[ballId] ?? Colors.grey;

String _socStackKey(List<List<int>> stacks) =>
    stacks.map((peg) => peg.join(',')).join('|');

/// BFS 计算最少步数（仅容量限制，与游戏默认规则一致）。
int socComputeMinMoves(
  List<List<int>> start,
  List<List<int>> target, {
  bool enforceHanoiRules = false,
}) {
  final goalKey = _socStackKey(target);
  if (_socStackKey(start) == goalKey) return 0;

  final queue = Queue<(List<List<int>>, int)>();
  final seen = <String>{_socStackKey(start)};
  queue.add((socCloneStacks(start), 0));

  while (queue.isNotEmpty) {
    final (state, depth) = queue.removeFirst();
    for (var from = 0; from < 3; from++) {
      for (var to = 0; to < 3; to++) {
        if (!socCanMoveBall(state, from, to, enforceHanoiRules: enforceHanoiRules)) {
          continue;
        }
        final next = socCloneStacks(state);
        socMoveBall(next, from, to);
        final k = _socStackKey(next);
        if (k == goalKey) return depth + 1;
        if (seen.add(k)) queue.add((next, depth + 1));
      }
    }
  }
  return -1;
}

void socAssertProblemMinMoves(
  List<List<int>> start,
  List<List<int>> target,
  int declaredMinMoves, {
  bool enforceHanoiRules = false,
}) {
  assert(() {
    final computed = socComputeMinMoves(start, target, enforceHanoiRules: enforceHanoiRules);
    if (computed != declaredMinMoves) {
      debugPrint(
        'SOC problem minMoves mismatch: declared=$declaredMinMoves computed=$computed '
        'start=$start target=$target',
      );
    }
    return computed == declaredMinMoves;
  }());
}

/// 由旧版「每柱球数」生成堆叠（仅用于兼容导入；新题表请用显式 startStacks）。
List<List<int>> socStacksFromPegCounts(List<int> counts) {
  final stacks = [<int>[], <int>[], <int>[]];
  var size = counts.fold<int>(0, (a, b) => a + b);
  for (var p = 0; p < 3; p++) {
    for (var i = 0; i < counts[p]; i++) {
      stacks[p].insert(0, size);
      size--;
    }
  }
  return stacks;
}
