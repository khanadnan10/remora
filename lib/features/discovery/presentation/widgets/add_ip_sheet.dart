import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/host_validator.dart';

/// Bottom sheet for manually adding a TV/box by local IPv4 or `.local` host.
class AddIpSheet extends ConsumerStatefulWidget {
  const AddIpSheet({super.key});

  @override
  ConsumerState<AddIpSheet> createState() => _AddIpSheetState();
}

class _AddIpSheetState extends ConsumerState<AddIpSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _isProbing = false;
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isProbing = true;
      _errorText = null;
    });

    try {
      final descriptor = await ref
          .read(discoveryControllerProvider.notifier)
          .probeManualHost(_controller.text);
      if (mounted) {
        Navigator.of(context).pop(descriptor);
      }
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() => _errorText = failure.userMessage);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _errorText = 'Could not reach that host.');
      }
    } finally {
      if (mounted) {
        setState(() => _isProbing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = math.max(
      MediaQuery.viewInsetsOf(context).bottom,
      MediaQuery.viewPaddingOf(context).bottom,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomPadding),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add TV by IP',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Enter a local IPv4 address or .local hostname on the same Wi-Fi network.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              enabled: !_isProbing,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Local IP or hostname',
                hintText: 'e.g. 192.168.1.50',
              ),
              validator: (value) {
                if (HostValidator.normalizeLocalHost(value ?? '') == null) {
                  return 'Enter a valid private IPv4 address or .local host';
                }
                return null;
              },
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        CupertinoIcons.exclamationmark_circle,
                        color: AppColors.warning,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorText!,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _isProbing ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: _isProbing ? null : _submit,
                  child: _isProbing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Connect'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
