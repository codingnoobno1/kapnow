import 'package:flutter/material.dart';

import '../../../core/routing/kapson_nav.dart';
import '../../../core/routing/kapson_screen_id.dart';

class ScreenRegistryPage extends StatelessWidget {
  const ScreenRegistryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('All screens · ${KapsonScreenId.values.length}')),
      body: ListView(
        children: [
          for (final screen in KapsonScreenId.values)
            ListTile(
              dense: true,
              title: Text(screen.title),
              subtitle: Text(screen.name),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () => openKapsonScreen(context, screen),
            ),
        ],
      ),
    );
  }
}