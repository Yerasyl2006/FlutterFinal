import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../favorites/presentation/favorites_notifier.dart';

class SavedCount extends StatelessWidget {
  const SavedCount({super.key});
  @override
  Widget build(BuildContext context) {
    // Only saved-count changes rebuild this badge; likes and loading do not.
    final count = context.select<FavoritesNotifier, int>(
      (vm) => vm.saved.length,
    );
    return Column(
      children: [
        Text(
          '$count',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const Text(
          'Saved',
          style: TextStyle(fontSize: 11, color: Color(0xFF7B8AA0)),
        ),
      ],
    );
  }
}
