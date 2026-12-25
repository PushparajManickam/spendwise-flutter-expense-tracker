import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/constants/limits.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/services/photo_store.dart';
import 'package:spendwise/core/theme/app_sizes.dart';

/// The photos of an entry, and the buttons to add one.
class const PhotosField({
  required final List<String> names,
  required final ValueChanged<PhotoSource> onAdd,
  required final ValueChanged<String> onRemove,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSizes.small,
      children: [
        Text(
          texts.photosOf(names.length, Limits.photosPerEntry),
          style: context.textStyles.titleSmall,
        ),
        Wrap(
          spacing: AppSizes.small,
          runSpacing: AppSizes.small,
          children: [
            for (final (index, name) in names.indexed)
              Semantics(
                button: true,
                label: texts.openPhoto(index + 1),
                child: InkWell(
                  onTap: () => unawaited(_open(context, name)),
                  child: SizedBox.square(
                    dimension: 88,
                    child: PhotoView(name, isSmall: true),
                  ),
                ),
              ),
            if (names.length < Limits.photosPerEntry) ...[
              OutlinedButton.icon(
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(texts.takePhoto),
                onPressed: () => onAdd(PhotoSource.camera),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(texts.choosePhoto),
                onPressed: () => onAdd(PhotoSource.gallery),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Future<void> _open(BuildContext context, String name) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            leading: const CloseButton(),
            actions: [
              IconButton(
                tooltip: context.texts.removePhoto,
                icon: const Icon(Icons.delete_outline),
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
          body: SizedBox.expand(
            child: InteractiveViewer(maxScale: 5, child: PhotoView(name)),
          ),
        ),
      ),
    );
    if (remove ?? false) onRemove(name);
  }
}

/// A photo, or a placeholder when its file is missing.
class const PhotoView(
  final String _name, {
  final bool isSmall = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Image.file(
    context.read<PhotoStore>().fileOf(_name),
    fit: isSmall ? BoxFit.cover : BoxFit.contain,
    // A small picture does not need all pixels in memory.
    cacheWidth: isSmall ? 264 : null,
    errorBuilder: (context, _, _) => ColoredBox(
      color: context.scheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          semanticLabel: context.texts.photoMissing,
        ),
      ),
    ),
  );
}
