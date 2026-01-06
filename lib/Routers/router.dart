import 'package:cognitive_psychological_assessment_system/Pages/card.dart';
import 'package:cognitive_psychological_assessment_system/Pages/dotprobe.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../Pages/stroop.dart';
import '../main.dart';

final GoRouter router = GoRouter(
  initialLocation: '/',
  routes: <RouteBase>[
    // 首页
    GoRoute(
      path: '/',
      pageBuilder: (context, state) {
        return CustomTransitionPage(
          key: state.pageKey,
          child: const MainDashboard(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return child;
          },
        );
      },
    ),
    // 色词干扰
    GoRoute(
      path: '/stroop',
      builder: (BuildContext context, GoRouterState state) => const StroopPage(),
    ),
    // 记忆翻牌
    GoRoute(
      path: '/card',
      builder: (BuildContext context, GoRouterState state) => const CardPage(),
    ),
    // Dot-Probe
    GoRoute(
      path: '/dot_probe',
      builder: (BuildContext context, GoRouterState state) => const DotProbePage(),
    ),
  ],
);
