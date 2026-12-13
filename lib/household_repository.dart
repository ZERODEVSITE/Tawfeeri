import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/models.dart';

class HouseholdRepository {
  HouseholdRepository(this._db);
  final AppDatabase _db;

  Future<List<HouseholdMember>> getMembers() async {
    final rows = await _db.db.query('household_members', orderBy: 'id ASC');
    return rows.map(HouseholdMember.fromMap).toList();
  }

  Future<int> saveMember(HouseholdMember m) async {
    if (m.id == null) {
      return _db.db.insert('household_members', m.toMap());
    }
    return _db.db.update('household_members', m.toMap(), where: 'id = ?', whereArgs: [m.id]);
  }

  Future<void> deleteMember(int id) async {
    await _db.db.delete('household_members', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<FoodPreference>> getPreferences({int? memberId}) async {
    final rows = memberId == null
        ? await _db.db.query('food_preferences', orderBy: 'id DESC')
        : await _db.db.query('food_preferences', where: 'member_id = ?', whereArgs: [memberId]);
    return rows.map(FoodPreference.fromMap).toList();
  }

  Future<int> addPreference(FoodPreference p) async {
    return _db.db.insert('food_preferences', p.toMap());
  }

  Future<void> deletePreference(int id) async {
    await _db.db.delete('food_preferences', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> effectiveServings() async {
    final members = await getMembers();
    if (members.isEmpty) return 4;
    final total = members.fold<double>(0, (sum, m) => sum + m.portionFactor);
    return total.ceil().clamp(1, 20);
  }
}
