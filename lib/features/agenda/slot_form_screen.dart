import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/error_message.dart';
import '../artworks/artwork.dart';
import 'agenda_model.dart';
import 'agenda_slot.dart';
import 'slot_format.dart';

part 'slot_form_state.dart';

class SlotFormScreen extends StatefulWidget {
  const SlotFormScreen({
    super.key,
    this.editing,
    this.artwork,
    required this.initialDate,
    required this.initialPosition,
  });

  final AgendaSlot? editing;
  final Artwork? artwork;
  final String initialDate;
  final int initialPosition;

  @override
  State<SlotFormScreen> createState() => _SlotFormState();
}
