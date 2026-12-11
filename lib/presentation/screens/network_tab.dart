import 'package:flutter/material.dart';

import '../widgets/generator_list.dart';
import '../widgets/pole_area.dart';

/// Aba principal: poste em cima, compra de geradores embaixo.
class NetworkTab extends StatelessWidget {
  const NetworkTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Expanded(flex: 5, child: PoleArea()),
        Padding(
          padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: SizedBox(width: double.infinity, child: BuyModeSelector()),
        ),
        Expanded(flex: 6, child: GeneratorList()),
      ],
    );
  }
}
