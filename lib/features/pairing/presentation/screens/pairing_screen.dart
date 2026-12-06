import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../protocols/remote_protocol.dart';
import '../../../devices/domain/device_models.dart';
import '../../domain/pairing_state.dart';

/// Device details and pairing screen with conditional PIN entry.
class PairingScreen extends ConsumerStatefulWidget {
  const PairingScreen({
    super.key,
    required this.device,
  });

  final DeviceDescriptor device;

  @override
  ConsumerState<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends ConsumerState<PairingScreen> {
  final _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pairingState = ref.watch(pairingControllerProvider(widget.device));
    final controller =
        ref.read(pairingControllerProvider(widget.device).notifier);

    ref.listen<PairingState>(
      pairingControllerProvider(widget.device),
      (_, next) {
        if (next is PairingCompleted && context.mounted) {
          context.pushReplacement('/remote', extra: next.device);
        }
      },
    );

    final isBusy = pairingState is PairingInProgress;
    final needsPin = pairingState is PairingAwaitingInput &&
        pairingState.requirement == PairingRequirement.pinDisplayedOnTv;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pair TV'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(CupertinoIcons.tv, size: 32),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.device.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.device.host,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                needsPin
                    ? 'Enter the pairing code displayed on your TV screen.'
                    : 'Start pairing to connect Remora to this TV. A confirmation code may appear on your TV.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              if (needsPin) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _pinController,
                  enabled: !isBusy,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.done,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        letterSpacing: 8,
                        fontWeight: FontWeight.w600,
                      ),
                  decoration: InputDecoration(
                    labelText: 'Pairing code',
                    hintText: 'e.g. A1B2C3',
                    hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          letterSpacing: 2,
                          color: AppColors.textSecondary,
                        ),
                    helperText: 'Enter the 6-character code shown on your TV',
                  ),
                  onSubmitted: (_) {
                    final pin = _pinController.text.trim();
                    if (pin.length > 3) {
                      controller.startPairing(pin: pin);
                    }
                  },
                ),
              ],
              if (pairingState is PairingFailed) ...[
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          CupertinoIcons.exclamationmark_circle,
                          color: AppColors.warning,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pairingState.failure.userMessage,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Tap Try again to request a new code on your TV.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (pairingState is PairingCancelled) ...[
                const SizedBox(height: 16),
                const Text(
                  'Pairing cancelled.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
              const Spacer(),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        if (isBusy) {
                          controller.cancel();
                        } else {
                          context.pop();
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _pinController,
                      builder: (context, value, _) {
                        final canSubmitPin =
                            !needsPin || value.text.trim().length > 3;
                        return FilledButton(
                          onPressed: isBusy ||
                                  (pairingState is! PairingFailed &&
                                      !canSubmitPin)
                              ? null
                              : () {
                                  if (pairingState is PairingFailed) {
                                    _pinController.clear();
                                    controller.startPairing();
                                  } else {
                                    controller.startPairing(
                                      pin: needsPin ? value.text.trim() : null,
                                    );
                                  }
                                },
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(54),
                          ),
                          child: isBusy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  pairingState is PairingFailed
                                      ? 'Try again'
                                      : (needsPin ? 'Submit code' : 'Pair'),
                                ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
