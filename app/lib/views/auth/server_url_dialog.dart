import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../services/settings_service.dart';

/// Lets the user point the app at their API (emulator vs. physical phone).
Future<void> showServerUrlDialog(BuildContext context) async {
  final settings = context.read<SettingsService>();
  final controller = TextEditingController(text: settings.baseUrl);
  final formKey = GlobalKey<FormState>();
  final saved = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('API server'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'Base URL', prefixIcon: Icon(Icons.dns_rounded)),
              validator: Validators.url,
            ),
            const SizedBox(height: 10),
            const Text(
              'Android emulator: http://10.0.2.2:3000/api\n'
              'Real phone: http://<your PC\'s Wi-Fi IP>:3000/api',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
          onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (saved == true) {
    await settings.setBaseUrl(controller.text);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Server set to ${settings.baseUrl}')));
    }
  }
}
