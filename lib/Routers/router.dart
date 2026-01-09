import 'package:cognitive_psychological_assessment_system/Pages/card.dart';
import 'package:cognitive_psychological_assessment_system/Pages/dotprobe.dart';
import 'package:cognitive_psychological_assessment_system/Pages/fert.dart';
import 'package:cognitive_psychological_assessment_system/Pages/gonogo.dart';
import 'package:cognitive_psychological_assessment_system/Pages/igt.dart';
import 'package:cognitive_psychological_assessment_system/Pages/nback.dart';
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
    // Igt
    GoRoute(
      path: '/igt',
      builder: (BuildContext context, GoRouterState state) => const IgtPage(),
    ),
    // Gonogo
    GoRoute(
      path: '/gonogo',
      builder: (BuildContext context, GoRouterState state) => const GonogoPage(),
    ),
    // Nback
    GoRoute(
      path: '/nback',
      builder: (BuildContext context, GoRouterState state) => const NBackPage(),
    ),
    // Fert
    GoRoute(
      path: '/fert',
      builder: (BuildContext context, GoRouterState state) => const FertPage(),
    ),
  ],
);
