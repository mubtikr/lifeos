/// The optional memory photo row (TASK-103B, D11/D18; Doc 01 §5-20.3).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lifeos_app/features/rituals/application/evening_ritual_controller.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Add / preview / remove the day's photo.
class MemoryPhotoRow extends ConsumerWidget {
  /// Creates the row.
  const MemoryPhotoRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(eveningRitualProvider).value;
    final bytes = state?.photoBytes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (bytes != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                LifeOSTokens.radiusCardIos,
              ),
              child: Image.memory(
                bytes,
                height: LifeOSTokens.spaceXl * 2,
                fit: BoxFit.cover,
              ),
            ),
          ),
        Row(
          children: [
            // The design-system text button fills its width, so a Row must
            // give it bounded constraints.
            Flexible(
              child: bytes == null
                  ? LifeOsTextButton(
                      label: l10n.eveningPhotoAdd,
                      onPressed: () => _pick(context, ref),
                    )
                  : LifeOsTextButton(
                      label: l10n.eveningPhotoRemove,
                      onPressed: () => ref
                          .read(eveningRitualProvider.notifier)
                          .removePhoto(),
                    ),
            ),
          ],
        ),
        if (state?.photoFailed ?? false)
          Text(
            l10n.eveningPhotoFailed,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
      ],
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 2048,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    await ref
        .read(eveningRitualProvider.notifier)
        .attachPhoto(bytes, _contentType(file.name));
  }

  String _contentType(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic')) return 'image/heic';
    return 'image/jpeg';
  }
}
