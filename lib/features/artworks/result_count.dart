import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'artworks_model.dart';

class ResultCount extends StatelessWidget {
  const ResultCount({super.key});

  @override
  Widget build(BuildContext context) {
    // Only rebuild this counter if the number of displayed cards changes.
    final count = context.select(
      (ArtworksModel model) => model.loading ? 0 : model.items.length,
    );
    if (count == 0) return const SizedBox.shrink();
    return Text(
      'Показано $count',
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}
