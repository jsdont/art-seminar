import 'package:flutter/material.dart';

import 'artwork.dart';

class ArtworkImage extends StatelessWidget {
  const ArtworkImage({
    super.key,
    required this.artwork,
    this.fit = BoxFit.cover,
    this.offline = false,
  });
  final Artwork artwork;
  final BoxFit fit;
  final bool offline;

  static const _local = {16568, 28560, 27992, 14655, 16571};

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final missing = ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: colors.onSurfaceVariant,
          semanticLabel: 'Изображение недоступно',
        ),
      ),
    );
    final id = artwork.imageId;
    if (!artwork.isPublicDomain || id == null) return missing;
    if (_local.contains(artwork.id)) {
      return Image.asset(
        'assets/art/${artwork.id}.jpg',
        fit: fit,
        errorBuilder: (_, _, _) => missing,
      );
    }
    if (offline) return missing;
    final uri = Uri.https(
      'www.artic.edu',
      '/iiif/2/$id/full/843,/0/default.jpg',
    );
    return Image.network(
      uri.toString(),
      fit: fit,
      errorBuilder: (_, _, _) => missing,
    );
  }
}
