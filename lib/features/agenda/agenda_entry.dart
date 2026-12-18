import '../artworks/artwork.dart';
import 'agenda_slot.dart';

export 'agenda_timing.dart';

class AgendaEntry {
  const AgendaEntry({required this.slot, this.artwork});

  final AgendaSlot slot;
  final Artwork? artwork;

  bool get artworkMissing => artwork == null;
}
