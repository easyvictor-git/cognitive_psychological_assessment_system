// ignore_for_file: avoid_print
import 'dart:collection';

const _caps = [1, 2, 3];

bool _canMove(List<List<int>> s, int from, int to) {
  if (from == to || s[from].isEmpty) return false;
  if (s[to].length >= _caps[to]) return false;
  return true;
}

void _move(List<List<int>> s, int from, int to) {
  s[to].add(s[from].removeLast());
}

List<List<int>> _clone(List<List<int>> s) => s.map((p) => List<int>.from(p)).toList();

String _key(List<List<int>> s) => s.map((p) => p.join(',')).join('|');

int bfs(List<List<int>> start, List<List<int>> goal) {
  final gk = _key(goal);
  if (_key(start) == gk) return 0;
  final q = Queue<(List<List<int>>, int)>();
  final seen = <String>{_key(start)};
  q.add((_clone(start), 0));
  while (q.isNotEmpty) {
    final (st, d) = q.removeFirst();
    for (var f = 0; f < 3; f++) {
      for (var t = 0; t < 3; t++) {
        if (!_canMove(st, f, t)) continue;
        final nxt = _clone(st);
        _move(nxt, f, t);
        final k = _key(nxt);
        if (k == gk) return d + 1;
        if (seen.add(k)) q.add((nxt, d + 1));
      }
    }
  }
  return -1;
}

void main() {
  const goal = <List<int>>[[1], [2], [3]];
  final problems = <(int, List<List<int>>, int)>[
    (1, [[], [1], [3, 2]], 2),
    (2, [[], [1, 2], [3]], 3),
    (3, [[3], [2], [1]], 3),
    (4, [[], [], [3, 2, 1]], 2),
    (5, [[3], [1], [2]], 5),
    (6, [[], [3], [1, 2]], 5),
    (7, [[2], [], [1, 3]], 4),
    (8, [[3], [], [1, 2]], 4),
    (9, [[], [], [1, 3, 2]], 4),
    (10, [[2], [1, 3], []], 4),
    (11, [[], [], [1, 2, 3]], 5),
    (12, [[2], [3], [1]], 5),
  ];
  for (final p in problems) {
    final computed = bfs(p.$2, goal);
    final flag = computed == p.$3 ? 'OK' : 'MISMATCH';
    print('P${p.$1}: declared=${p.$3} computed=$computed $flag');
  }
}
