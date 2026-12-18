import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/error_message.dart';
import '../../core/routes.dart';
import '../../core/widgets/empty_view.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import 'agenda_entry.dart';
import 'agenda_entry_card.dart';
import 'agenda_model.dart';
import 'agenda_slot.dart';
import 'slot_form_screen.dart';
import 'timing_summary_card.dart';

part 'agenda_state.dart';

class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key, this.onPickArtwork});

  final VoidCallback? onPickArtwork;

  @override
  State<AgendaScreen> createState() => _AgendaState();
}
