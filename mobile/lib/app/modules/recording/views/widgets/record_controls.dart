import 'package:flutter/material.dart';

import '../../../../core/styles/app_text_style.dart';
import '../../../../core/styles/colors.dart';

/// The recording transport: a small RESET ghost circle and a large coral STOP
/// button that gently pulses while capturing. Shown during the recording phase.
/// See DESIGN.md → Recording controls.
class RecordControls extends StatefulWidget {
  const RecordControls({
    super.key,
    required this.onReset,
    required this.onStop,
    required this.elapsedLabel,
  });

  final VoidCallback onReset;
  final VoidCallback onStop;
  final String elapsedLabel;

  @override
  State<RecordControls> createState() => _RecordControlsState();
}

class _RecordControlsState extends State<RecordControls>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _LabelledButton(
          label: 'RESET',
          child: GestureDetector(
            onTap: widget.onReset,
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.ink.withValues(alpha: 0.14)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.refresh_rounded,
                  size: 24, color: AppColors.ink),
            ),
          ),
        ),
        const SizedBox(width: 30),
        _LabelledButton(
          label: 'STOP · ${widget.elapsedLabel}',
          child: GestureDetector(
            onTap: widget.onStop,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) {
                final t = _pulse.value;
                return Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary
                            .withValues(alpha: 0.42 * (1 - t)),
                        blurRadius: 8,
                        spreadRadius: 12 * t,
                      ),
                    ],
                  ),
                  child: child,
                );
              },
              child: Center(
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LabelledButton extends StatelessWidget {
  const _LabelledButton({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(height: 7),
        Text(
          label,
          style: AppTextStyle.meta.copyWith(
            letterSpacing: 1,
            color: AppColors.inkMuted,
          ),
        ),
      ],
    );
  }
}
