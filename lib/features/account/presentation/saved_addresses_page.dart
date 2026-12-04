import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/widgets/kapson_ui.dart';
import '../../../theme/kapson_theme.dart';
import '../../local/phone_vault_cubit.dart';

class SavedAddressesPage extends StatelessWidget {
  const SavedAddressesPage({super.key});

  Future<void> _add(BuildContext context) async {
    final address = await showKapsonSheet<SavedAddress>(context, (_) => const _AddressSheet());
    if (address != null && context.mounted) context.read<PhoneVaultCubit>().addAddress(address);
  }

  @override
  Widget build(BuildContext context) {
    final vault = context.watch<PhoneVaultCubit>().state;
    final palette = context.kapson;
    return Scaffold(
      appBar: AppBar(title: const Text('Addresses')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('addresses-add'),
        backgroundColor: palette.ink,
        foregroundColor: palette.onInk,
        onPressed: () => _add(context),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add address'),
      ),
      body: vault.addresses.isEmpty
          ? const Center(child: EmptyState(icon: Icons.home_outlined, title: 'No saved addresses', body: 'Addresses stay on this phone and appear at checkout.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                for (var i = 0; i < vault.addresses.length; i++)
                  NavCard(
                    icon: vault.addresses[i].label == 'Work' ? Icons.work_outline : Icons.home_outlined,
                    title: vault.addresses[i].label,
                    subtitle: vault.addresses[i].summary,
                    trailing: IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => context.read<PhoneVaultCubit>().removeAddress(i),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _AddressSheet extends StatefulWidget {
  const _AddressSheet();

  @override
  State<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends State<_AddressSheet> {
  final _line = TextEditingController();
  final _city = TextEditingController();
  final _pin = TextEditingController();
  String _label = 'Home';
  String? _error;

  @override
  void dispose() {
    _line.dispose();
    _city.dispose();
    _pin.dispose();
    super.dispose();
  }

  void _save() {
    if (_line.text.trim().length < 5 || _city.text.trim().length < 2 || !RegExp(r'^\d{6}$').hasMatch(_pin.text.trim())) {
      setState(() => _error = 'Enter the street, city, and a 6-digit pincode.');
      return;
    }
    Navigator.of(context).pop(SavedAddress(label: _label, line1: _line.text.trim(), city: _city.text.trim(), pincode: _pin.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHeader(title: 'New address'),
          Wrap(spacing: 8, children: [for (final label in const ['Home', 'Work', 'Other']) KapsonChip(label: label, selected: _label == label, onTap: () => setState(() => _label = label))]),
          TextField(controller: _line, decoration: const InputDecoration(labelText: 'House, street, landmark')),
          TextField(controller: _city, decoration: const InputDecoration(labelText: 'City')),
          TextField(controller: _pin, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(labelText: 'Pincode', counterText: '')),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Save address')),
        ],
      ),
    );
  }
}
