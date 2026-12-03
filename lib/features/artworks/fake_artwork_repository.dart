import '../../core/api/api_exception.dart';
import 'artwork.dart';
import 'artwork_repository.dart';
import 'demo_artworks.dart';

class FakeArtworkRepository implements ArtworkRepository {
  FakeArtworkRepository({this.failure, this.delay = Duration.zero});

  ApiException? failure;
  final Duration delay;

  Future<void> _check() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final error = failure;
    if (error != null) throw error;
  }

  @override
  Future<SearchResult> search(String query, {bool publicOnly = false}) async {
    await _check();
    final key = query.toLowerCase().trim();
    final items = demoArtworks.where((item) {
      if (publicOnly && !item.isPublicDomain) return false;
      return '${item.title} ${item.author}'.toLowerCase().contains(key);
    });
    return (
      items: items.toList(),
      stale: false,
      query: query,
      publicOnly: publicOnly,
    );
  }

  @override
  Future<Artwork> getById(int id) async {
    await _check();
    return demoArtworks.firstWhere(
      (item) => item.id == id,
      orElse: () => throw const NotFoundException(),
    );
  }

  @override
  Future<List<Artwork>> getByIds(List<int> ids) async {
    await _check();
    return demoArtworks.where((item) => ids.contains(item.id)).toList();
  }
}
