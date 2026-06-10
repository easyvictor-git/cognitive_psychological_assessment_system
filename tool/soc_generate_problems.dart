// ignore_for_file: avoid_print
import 'dart:collection';
import 'dart:math';

const caps = [1, 2, 3];
const goal = <List<int>>[[1], [2], [3]];

bool canMove(List<List<int>> s, int from, int to) {
  if (from == to || s[from].isEmpty) return false;
  if (s[to].length >= caps[to]) return false;
  return true;
}

void moveBall(List<List<int>> s, int from, int to) {
  s[to].add(s[from].removeLast());
}

List<List<int>> clone(List<List<int>> s) => s.map((p) => List<int>.from(p)).toList();

String key(List<List<int>> s) => s.map((p) => p.join(',')).join('|');

int bfsMin(List<List<int>> start) {
  final gk = key(goal);
  if (key(start) == gk) return 0;
  final q = Queue<(List<List<int>>, int)>();
  final seen = <String>{key(start)};
  q.add((clone(start), 0));
  while (q.isNotEmpty) {
    final (st, d) = q.removeFirst();
    for (var f = 0; f < 3; f++) {
      for (var t = 0; t < 3; t++) {
        if (!canMove(st, f, t)) continue;
        final nxt = clone(st);
        moveBall(nxt, f, t);
        final k = key(nxt);
        if (k == gk) return d + 1;
        if (seen.add(k)) q.add((nxt, d + 1));
      }
    }
  }
  return -1;
}

List<List<int>> randomState(Random rng, {int? seedDepth}) {
  var st = clone(goal);
  final depth = seedDepth ?? rng.nextInt(8) + 1;
  for (var i = 0; i < depth; i++) {
    final moves = <(int, int)>[];
    for (var f = 0; f < 3; f++) {
      for (var t = 0; t < 3; t++) {
        if (canMove(st, f, t)) moves.add((f, t));
      }
    }
    if (moves.isEmpty) break;
    final (f, t) = moves[rng.nextInt(moves.length)];
    moveBall(st, f, t);
  }
  return st;
}

void main() {
  final rng = Random(42);
  final need = <int, int>{2: 2, 3: 2, 4: 4, 5: 4};
  final found = <int, List<List<int>>>{};
  final seenStarts = <String>{};

  var attempts = 0;
  while (found.length < 12 && attempts < 50000) {
    attempts++;
    final st = randomState(rng);
    final k = key(st);
    if (seenStarts.contains(k)) continue;
    final m = bfsMin(st);
    if (m < 2 || m > 5) continue;
    final needCount = need[m] ?? 0;
    if (needCount <= 0) continue;
    if (found.values.any((v) => key(v) == k)) continue;
    seenStarts.add(k);
    final idx = found.length + 1;
    found[idx] = st;
    need[m] = needCount - 1;
    print('Found P$idx min=$m start=$st');
  }

  print('\n--- Dart const ---');
  for (var i = 1; i <= 12; i++) {
    final st = found[i]!;
    final m = bfsMin(st);
    final stacks = st.map((p) => '[${p.join(', ')}]').join(', ');
    print(
      "  SocProblemSpec(problemIndex: $i, minMoves: $m, startStacks: [$stacks], targetStacks: [[1], [2], [3]]),",
    );
  }
  print('Remaining need: $need');
}
