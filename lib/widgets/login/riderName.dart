import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class NamePage extends StatelessWidget {
  const NamePage({
    required this.controller,
    required this.error,
    required this.busy,
    required this.onChanged,
    required this.onSubmit,
  });
  final TextEditingController controller;
  final String? error;
  final bool busy;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.local_shipping, size: 72),
              const SizedBox(height: 16),
              Text('Kerbwise Courier',
                  textAlign: TextAlign.center,
                  style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('What should we call you?',
                  textAlign: TextAlign.center, style: t.bodyLarge),
              const SizedBox(height: 24),
              TextField(
                key: const Key('name-field'),
                controller: controller,
                enabled: !busy,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.name],
                style: const TextStyle(fontSize: 20),
                decoration: InputDecoration(
                  labelText: 'Your name',
                  errorText: error,
                  errorMaxLines: 2,
                  border: const OutlineInputBorder(),
                ),
                onChanged: onChanged,
                onSubmitted: (_) => onSubmit(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}