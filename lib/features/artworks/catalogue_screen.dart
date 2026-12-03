import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes.dart';
import '../../core/widgets/empty_view.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import 'artwork.dart';
import 'artwork_card.dart';
import 'artworks_model.dart';
import 'detail_screen.dart';
import 'stale_banner.dart';
import 'result_count.dart';

part 'catalogue_state.dart';

class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({super.key, required this.defaultFilter, this.onAdd});
  final String defaultFilter;
  final void Function(BuildContext, Artwork)? onAdd;

  @override
  State<CatalogueScreen> createState() => _CatalogueState();
}
