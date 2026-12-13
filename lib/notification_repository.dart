import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/models.dart';

class NotificationRepository {
  NotificationRepository(this._db);
  final AppDatabase _db;

  Future<List<AppNotification>> getAll() async {
    final rows = await _db.db.query('notifications', orderBy: 'id DESC');
    return rows.map(AppNotification.fromMap).toList();
  }

  Future<int> add({required String type, required String title, required String body}) async {
    return _db.db.insert('notifications', {
      'type': type,
      'title': title,
      'body': body,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'is_read': 0,
    });
  }

  Future<void> markAllRead() async {
    await _db.db.update('notifications', {'is_read': 1});
  }

  Future<void> markRead(int id) async {
    await _db.db.update('notifications', {'is_read': 1}, where: 'id = ?', whereArgs: [id]);
  }
}
