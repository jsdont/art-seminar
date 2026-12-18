import '../artworks/artwork.dart';
import 'agenda_slot.dart';

class AgendaEntry {
  const AgendaEntry({required this.slot, this.artwork});

  final AgendaSlot slot;
  final Artwork? artwork;

  bool get artworkMissing => artwork == null;
}

class AgendaTiming {
  const AgendaTiming(this.totalMinutes);

  static const limitMinutes = 45;

  final int totalMinutes;

  int get remainingMinutes =>
      totalMinutes <= limitMinutes ? limitMinutes - totalMinutes : 0;

  int get overtimeMinutes =>
      totalMinutes > limitMinutes ? totalMinutes - limitMinutes : 0;

  bool get isOvertime => overtimeMinutes > 0;
}
