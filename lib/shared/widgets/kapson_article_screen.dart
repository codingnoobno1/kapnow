import 'package:flutter/material.dart';

/// Mobile editorial shell shared across onboarding, delivery, and help screens.
class KapsonArticleScreen extends StatelessWidget {
  const KapsonArticleScreen({
    super.key,
    required this.title,
    this.kicker,
    required this.body,
    this.children = const [],
    this.actions = const [],
  });

  final String title;
  final String? kicker;
  final String body;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (kicker != null) ...[
              Text(kicker!.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 6),
            ],
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            Text(body, style: Theme.of(context).textTheme.bodyMedium),
            ...children,
          ],
        ),
      ),
      bottomNavigationBar: actions.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: actions
                      .map(
                        (child) => Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: child,
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
    );
  }
}

class KapsonBulletList extends StatelessWidget {
  const KapsonBulletList({super.key, required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('· ', style: Theme.of(context).textTheme.titleMedium),
                  Expanded(child: Text(item, style: Theme.of(context).textTheme.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}