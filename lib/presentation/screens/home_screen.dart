import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/providers.dart';
import '../../domain/big_number.dart';
import '../../domain/economy.dart';
import '../format.dart';
import 'more_tab.dart';
import 'network_tab.dart';
import 'prestige_tab.dart';
import 'upgrades_tab.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();

    // "Enquanto você estava fora": na abertura (valor inicial) e a cada volta.
    ref.listenManual<OfflineReport?>(
      offlineReportProvider,
      (previous, next) {
        if (next != null) _afterFrame(() => _showOfflineDialog(next));
      },
      fireImmediately: true,
    );

    // Conquista nova -> SnackBar com o nome.
    ref.listenManual<Set<String>>(
      gameControllerProvider.select((s) => s.achievements),
      (previous, next) {
        if (previous == null) return;
        final catalog = ref.read(catalogProvider);
        for (final a in catalog.achievements) {
          if (next.contains(a.id) && !previous.contains(a.id)) {
            _snack('Conquista: ${a.name}', icon: Icons.emoji_events);
          }
        }
      },
    );

    final notice = ref.read(initialSaveNoticeProvider);
    if (notice != SaveNotice.none) {
      _afterFrame(() => _snack(
            notice == SaveNotice.recoveredFromBackup
                ? 'O save estava danificado. Restauramos a cópia de segurança.'
                : 'Não foi possível ler o save. Um novo jogo foi iniciado.',
            icon: Icons.warning_amber,
          ));
    }
  }

  void _afterFrame(VoidCallback action) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) action();
    });
  }

  void _snack(String text, {required IconData icon}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Row(children: [
        Icon(icon, color: Colors.amber),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ]),
    ));
  }

  Future<void> _showOfflineDialog(OfflineReport report) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.nights_stay, size: 40),
        title: const Text('Enquanto você estava fora'),
        content: Text(
          'Sua rede trabalhou por ${formatDuration(report.elapsed)} e faturou '
          '${MoneyFormatter.currency(report.gained)}.'
          '${report.elapsed >= const Duration(hours: 8) ? '\n\n(Limite de 8 h atingido.)' : ''}',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Coletar'),
          ),
        ],
      ),
    );
    if (mounted) ref.read(offlineReportProvider.notifier).dismiss();
  }

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(rulesProvider);
    final upgradesReady = ref.watch(gameControllerProvider.select(
        (s) => rules.availableUpgrades(s).where((u) => s.money >= u.cost).length));
    final canSell =
        ref.watch(gameControllerProvider.select((s) => sharesToGain(s) > 0));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        // IndexedStack mantém o estado (scroll, animações) ao trocar de aba.
        child: IndexedStack(
          index: _tab,
          children: const [NetworkTab(), UpgradesTab(), PrestigeTab(), MoreTab()],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.cell_tower), label: 'Rede'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: upgradesReady > 0,
              label: Text('$upgradesReady'),
              child: const Icon(Icons.upgrade),
            ),
            label: 'Upgrades',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: canSell,
              smallSize: 8,
              child: const Icon(Icons.handshake),
            ),
            label: 'Fusão',
          ),
          const NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Mais'),
        ],
      ),
    );
  }
}
