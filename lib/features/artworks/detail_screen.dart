import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_exception.dart';
import '../../core/widgets/loading_view.dart';
import '../../core/widgets/error_view.dart';
import 'artwork.dart';
import 'artwork_image.dart';
import 'stale_banner.dart';

part 'detail_state.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({
    super.key,
    required this.artwork,
    required this.load,
    this.stale = false,
    this.onAdd,
  });
  final Artwork artwork;
  final Future<Artwork> Function(int) load;
  final bool stale;
  final void Function(BuildContext, Artwork)? onAdd;

  @override
  State<DetailScreen> createState() => _DetailState();
}
