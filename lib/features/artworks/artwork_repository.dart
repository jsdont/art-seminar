import 'artwork.dart';

typedef SearchResult = ({
  List<Artwork> items,
  bool stale,
  String query,
  bool publicOnly,
});

abstract interface class ArtworkRepository {
  Future<SearchResult> search(String query, {bool publicOnly = false});
  Future<Artwork> getById(int id);
  Future<List<Artwork>> getByIds(List<int> ids);
}
