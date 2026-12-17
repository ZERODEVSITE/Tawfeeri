import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tawfeeri/allergy.dart';
import 'package:tawfeeri/app_database.dart';
import 'package:tawfeeri/inventory_repository.dart';
import 'package:tawfeeri/models.dart';
import 'package:tawfeeri/money.dart';
import 'package:tawfeeri/notification_planner.dart';
import 'package:tawfeeri/shopping_repository.dart';
import 'package:tawfeeri/store_product_repository.dart';
import 'package:tawfeeri/undo.dart';
import 'package:tawfeeri/units.dart';

void main() {
  sqfliteFfiInit();

  Future<AppDatabase> open() async {
    final raw = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    return AppDatabase.forTesting(raw);
  }

  test('allergy words are matched whole, with Arabic prefixes', () {
    final c = AllergyChecker([(member: 'سارة', text: 'اللبن وبيض')]);
    expect(c.check(['رز بلبن']), isNotEmpty);
    expect(c.check(['البيض']), isNotEmpty);
    expect(c.check(['فلفل ابيض']), isEmpty);
    expect(c.check(['لبن جوز الهند']), isEmpty);
    final favism = AllergyChecker([(member: '', text: 'انيميا الفول')]);
    expect(favism.check(['طعمية بيتي']), isNotEmpty);
    expect(favism.check(['فول سوداني']), isEmpty);
    expect(AllergyChecker([(member: '', text: 'لا يوجد')]).isEmpty, isTrue);
  });

  test('price estimate converts units', () async {
    final db = await open();
    final repo = StoreProductRepository(db);
    final id = await repo.saveProduct(const Product(
        nameAr: 'لحمة', nameEn: 'Meat', unit: Unit.kg, defaultPrice: Money(40000), createdAt: '2026-01-01'));
    expect((await repo.estimate(id, 500, Unit.g)).price, const Money(20000));
    expect((await repo.estimate(id, 1, Unit.piece)).price, Money.zero);
    await db.db.close();
  });

  test('regenerating keeps typed items, checkout moves them to inventory once', () async {
    final db = await open();
    final repo = ShoppingRepository(db);
    final first = await repo.createListWithItems(title: 't', items: const []);
    await repo.addManualItem(listId: first, name: 'شاي', quantity: 1, unit: Unit.pack, estPrice: const Money(5000));
    final second = await repo.createListWithItems(title: 't', items: const []);
    final item = (await repo.getItems(second)).single;
    await repo.toggleBought(item.id!, true);

    expect(await repo.checkout(listId: second, paid: const Money(5000), note: 'n'), 1);
    expect(await repo.checkout(listId: second, paid: const Money(5000), note: 'n'), 0);
    expect((await InventoryRepository(db).getAll()).single.quantity, 1);
    expect((await db.db.query('expenses')).length, 1);
    await db.db.close();
  });

  test('undo restores a deleted row with its links', () async {
    final db = await open();
    final repo = StoreProductRepository(db);
    final store = await repo.saveStore(const Store(name: 's', type: 'grocery', createdAt: '2026-01-01'));
    final product = await repo.saveProduct(const Product(nameAr: 'أ', nameEn: 'a', unit: Unit.kg, createdAt: '2026-01-01'));
    await repo.recordStorePrice(storeId: store, productId: product, price: const Money(100), unit: Unit.kg);

    final restore = await deleteRow(db.db, 'stores', store);
    expect(await db.db.query('store_products'), isEmpty);
    await restore!();
    expect((await db.db.query('stores')).length, 1);
    expect((await db.db.query('store_products')).length, 1);
    await db.db.close();
  });

  test('reminders: only future times, stable ids, switches respected', () {
    List<PlannedNotification> plan({required bool shopping}) => planNotifications(
          now: DateTime(2026, 12, 17, 19),
          lang: 'ar',
          mealPlan: false,
          expiry: false,
          lowStock: false,
          budget: false,
          shopping: shopping,
          unboughtCount: 2,
        );
    expect(plan(shopping: false), isEmpty);
    final planned = plan(shopping: true);
    expect(planned, isNotEmpty);
    expect(planned.every((n) => n.at.isAfter(DateTime(2026, 12, 17, 19))), isTrue);
    expect(planned.map((n) => n.id).toSet().length, planned.length);
  });
}
