import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/providers.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

class FibraTycoonApp extends StatelessWidget {
  const FibraTycoonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fibra Tycoon',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const _LifecycleGate(child: HomeScreen()),
    );
  }
}

/// Liga o ciclo de vida do app ao controller: `paused` salva e para o loop,
/// `resumed` credita o offline e retoma.
class _LifecycleGate extends ConsumerStatefulWidget {
  const _LifecycleGate({required this.child});
  final Widget child;

  @override
  ConsumerState<_LifecycleGate> createState() => _LifecycleGateState();
}

class _LifecycleGateState extends ConsumerState<_LifecycleGate> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onPause: () => unawaited(ref.read(gameControllerProvider.notifier).onPaused()),
      onResume: () => ref.read(gameControllerProvider.notifier).onResumed(),
    );
  }

  @override
  void dispose() {
    // Sem isto o listener continuaria registrado no binding (vazamento).
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
