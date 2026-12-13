import 'package:due_kasir/utils/secure_storage_helper.dart';
import 'package:flutter/material.dart';

/// Owner PIN gate shared by salaries, report delete and report sync.
///
/// If no owner PIN exists yet (first run), the owner is asked to create
/// one (entered twice, minimum 4 characters) and access is granted.
/// Otherwise the entered PIN is verified against the stored salted hash.
/// Returns true only when access is granted.
Future<bool> showAdminPinDialog(
  BuildContext context, {
  String title = 'Owner PIN',
}) async {
  final hasPin = await SecureStorageHelper.hasAdminPassword();
  if (!context.mounted) return false;
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => _AdminPinDialog(
      title: hasPin ? title : 'Set Owner PIN',
      isSetup: !hasPin,
    ),
  );
  return result ?? false;
}

class _AdminPinDialog extends StatefulWidget {
  const _AdminPinDialog({required this.title, required this.isSetup});

  final String title;
  final bool isSetup;

  @override
  State<_AdminPinDialog> createState() => _AdminPinDialogState();
}

class _AdminPinDialogState extends State<_AdminPinDialog> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pin = _pinController.text.trim();
    if (widget.isSetup) {
      if (pin.length < 4) {
        setState(() => _error = 'PIN must be at least 4 characters.');
        return;
      }
      if (pin != _confirmController.text.trim()) {
        setState(() => _error = 'PINs do not match. Try again.');
        return;
      }
      setState(() => _busy = true);
      await SecureStorageHelper.setAdminPassword(pin);
      if (mounted) Navigator.of(context).pop(true);
      return;
    }
    setState(() => _busy = true);
    final ok = await SecureStorageHelper.verifyAdminPassword(pin);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = 'Incorrect PIN.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.isSetup
                ? 'Create an owner PIN. It protects salaries, report '
                    'deletion and sync actions. There is no default PIN, '
                    'so keep it somewhere safe.'
                : 'Enter the owner PIN to continue.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _pinController,
            obscureText: true,
            autofocus: true,
            decoration: InputDecoration(
              labelText: widget.isSetup ? 'New PIN' : 'PIN',
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (widget.isSetup) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _confirmController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm PIN'),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(widget.isSetup ? 'Set PIN' : 'Unlock'),
        ),
      ],
    );
  }
}
