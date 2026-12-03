import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../enum/sumbitStatus.dart';
import '../../models/delivery.dart';
import '../../services/controller.dart';
import '../../services/money.dart';

class DeliveredSheet extends StatefulWidget {
  const DeliveredSheet({super.key, required this.delivery});
  final Delivery delivery;

  @override
  State<DeliveredSheet> createState() => DeliveredSheetState();
}

class DeliveredSheetState extends State<DeliveredSheet> {
  final _cash = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _cash.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_busy) return; // second tap while sending does nothing
    setState(() {
      _busy = true;
      _error = null;
    });
    final SubmitResult r;
    try {
      r = await context
          .read<CourierController>()
          .submitDelivered(widget.delivery, _cash.text);
    } catch (_) {
      // Never leave the button stuck on "Sending...".
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Something went wrong. Check the list before trying again.';
      });
      return;
    }
    if (!mounted) return;
    if (r.accepted || r.status == SubmitStatus.duplicate) {
      Navigator.of(context).pop(r);
    } else {
      setState(() {
        _busy = false;
        _error = r.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.delivery;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Mark ${d.customerName} as delivered',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            if (d.isCash)
              TextField(
                controller: _cash,
                autofocus: true,
                enabled: !_busy,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                style: const TextStyle(fontSize: 24),
                decoration: InputDecoration(
                  labelText: 'Cash collected',
                  prefixText: '£ ',
                  helperText: 'This order needs ${formatPence(d.cashDuePence)}',
                  errorText: _error,
                  errorMaxLines: 3,
                ),
                onSubmitted: (_) => _confirm(),
              )
            else ...[
              const Text('Paid online. No cash to collect.'),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _confirm,
              child: Text(_busy ? 'Sending...' : 'Confirm delivered'),
            ),
          ],
        ),
      ),
    );
  }
}