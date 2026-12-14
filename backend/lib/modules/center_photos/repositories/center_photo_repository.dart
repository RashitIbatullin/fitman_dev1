import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Фотографии публичной страницы «О центре».
abstract class CenterPhotoRepository {
  Future<List<CenterPhoto>> getActive();

  Future<int> count();

  Future<CenterPhoto> create({
    required String photoUrl,
    required String caption,
    required String actorId,
  });

  Future<CenterPhoto?> getById(String id);

  Future<void> delete(String id);
}

class CenterPhotoRepositoryImpl implements CenterPhotoRepository {
  CenterPhotoRepositoryImpl(this._db);

  final Database _db;

  @override
  Future<List<CenterPhoto>> getActive() async {
    final conn = await _db.connection;
    final result = await conn.execute('''
      SELECT id, photo_url, caption
        FROM center_photos
       WHERE is_active = TRUE
       ORDER BY sort_order, created_at
    ''');
    return [for (final row in result) _fromRow(row.toColumnMap())];
  }

  @override
  Future<int> count() async {
    final conn = await _db.connection;
    final result = await conn.execute(
      'SELECT COUNT(*)::int FROM center_photos WHERE is_active = TRUE',
    );
    return (result.first[0] as num).toInt();
  }

  @override
  Future<CenterPhoto> create({
    required String photoUrl,
    required String caption,
    required String actorId,
  }) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO center_photos (photo_url, caption, sort_order, created_by)
        SELECT CAST(@photoUrl AS text), @caption,
               COALESCE(MAX(sort_order), -1) + 1,
               CAST(@actorId AS uuid)
          FROM center_photos
        RETURNING id, photo_url, caption
      '''),
      parameters: {
        'photoUrl': photoUrl,
        'caption': caption,
        'actorId': actorId,
      },
    );
    return _fromRow(result.first.toColumnMap());
  }

  @override
  Future<CenterPhoto?> getById(String id) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, photo_url, caption
          FROM center_photos
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    return _fromRow(result.first.toColumnMap());
  }

  @override
  Future<void> delete(String id) async {
    final conn = await _db.connection;
    await conn.execute(
      Sql.named('DELETE FROM center_photos WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': id},
    );
  }

  CenterPhoto _fromRow(Map<String, dynamic> row) {
    return CenterPhoto(
      id: row['id'].toString(),
      url: row['photo_url']?.toString() ?? '',
      caption: row['caption']?.toString() ?? '',
    );
  }
}
