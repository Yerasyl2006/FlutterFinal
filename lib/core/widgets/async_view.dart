import 'package:flutter/material.dart';
import '../api/api_exception.dart';
import '../api/error_message.dart';

class AsyncView extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.busy,
    required this.error,
    required this.empty,
    required this.retry,
    required this.child,
    this.emptyTitle = 'A little quiet here',
    this.emptyText = 'Try a different filter or discover something new.',
    this.emptyAction,
    this.emptyLabel = 'Explore events',
  });
  final bool busy, empty;
  final ApiException? error;
  final VoidCallback retry;
  final Widget child;
  final String emptyTitle, emptyText, emptyLabel;
  final VoidCallback? emptyAction;
  @override
  Widget build(BuildContext context) {
    if (busy && empty) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null) {
      return SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 44),
              const SizedBox(height: 16),
              Text(
                errorMessage(error ?? const NoConnectionException()),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: busy ? null : retry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (empty) {
      return SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.auto_awesome_outlined, size: 44),
              const SizedBox(height: 16),
              Text(
                emptyTitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(emptyText, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: emptyAction ?? retry,
                child: Text(emptyLabel),
              ),
            ],
          ),
        ),
      );
    }
    return child;
  }
}
