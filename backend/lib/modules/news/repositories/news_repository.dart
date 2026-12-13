import 'package:fitman_backend/config/database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

abstract class NewsRepository {
  Future<List<LoginNews>> getAll({bool publishedOnly = false});

  Future<LoginNews> create(LoginNews news);

  Future<LoginNews?> update(String id, LoginNews news);

  Future<bool> delete(String id);
}

class NewsRepositoryImpl implements NewsRepository {
  NewsRepositoryImpl(this._db);

  final Database _db;

  static const _select = '''
    SELECT id, title, body, is_published, published_at, created_at, updated_at
      FROM login_news
  ''';

  @override
  Future<List<LoginNews>> getAll({bool publishedOnly = false}) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        $_select
        WHERE (NOT @publishedOnly OR is_published)
        ORDER BY COALESCE(published_at, created_at) DESC
      '''),
      parameters: {'publishedOnly': publishedOnly},
    );
    return [for (final row in result) _fromRow(row.toColumnMap())];
  }

  @override
  Future<LoginNews> create(LoginNews news) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO login_news (title, body, is_published, published_at)
        VALUES (
          @title, @body, @isPublished,
          CASE WHEN @isPublished THEN NOW() ELSE NULL END
        )
        RETURNING id, title, body, is_published, published_at,
                  created_at, updated_at
      '''),
      parameters: {
        'title': news.title,
        'body': news.body,
        'isPublished': news.isPublished,
      },
    );
    return _fromRow(result.first.toColumnMap());
  }

  @override
  Future<LoginNews?> update(String id, LoginNews news) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        UPDATE login_news
           SET title = @title,
               body = @body,
               is_published = @isPublished,
               published_at = CASE
                 WHEN @isPublished AND published_at IS NULL THEN NOW()
                 ELSE published_at
               END,
               updated_at = NOW()
         WHERE id = CAST(@id AS uuid)
        RETURNING id, title, body, is_published, published_at,
                  created_at, updated_at
      '''),
      parameters: {
        'id': id,
        'title': news.title,
        'body': news.body,
        'isPublished': news.isPublished,
      },
    );
    if (result.isEmpty) return null;
    return _fromRow(result.first.toColumnMap());
  }

  @override
  Future<bool> delete(String id) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('DELETE FROM login_news WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': id},
    );
    return result.affectedRows > 0;
  }

  LoginNews _fromRow(Map<String, dynamic> row) {
    return LoginNews(
      id: row['id'].toString(),
      title: row['title'] as String? ?? '',
      body: row['body'] as String? ?? '',
      isPublished: row['is_published'] as bool? ?? false,
      publishedAt: row['published_at'] as DateTime?,
      createdAt: row['created_at'] as DateTime?,
      updatedAt: row['updated_at'] as DateTime?,
    );
  }
}
