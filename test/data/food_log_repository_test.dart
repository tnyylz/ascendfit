import 'package:ascendfit/data/local/app_database.dart';
import 'package:ascendfit/data/repositories/food_log_repository_impl.dart';
import 'package:ascendfit/domain/models/food_models.dart';
import 'package:ascendfit/domain/nutrition/food_catalog.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late FoodLogRepositoryImpl repo;
  late DateTime clock;

  DateTime tick() {
    clock = clock.add(const Duration(seconds: 1));
    return clock;
  }

  FoodItem food(String id) => FoodCatalog.all.firstWhere((f) => f.id == id);
  final day = DateTime(2026, 12, 14);

  FoodLogEntry entry(String id, MealType meal, double grams, [DateTime? on]) {
    return FoodLogEntry.fromFood(
      food(id),
      loggedOn: on ?? day,
      meal: meal,
      grams: grams,
    );
  }

  setUp(() {
    clock = DateTime(2026, 12, 14, 9);
    db = AppDatabase(NativeDatabase.memory());
    repo = FoodLogRepositoryImpl(db, now: tick);
  });

  tearDown(() async {
    await db.close();
  });

  test('an empty day returns nothing', () async {
    expect(await repo.getForDay(day), isEmpty);
  });

  test('saves an entry and reads it back', () async {
    await repo.add(entry('banana', MealType.breakfast, 120));

    final list = await repo.getForDay(day);
    expect(list.length, 1);
    expect(list.first.id, isNotNull);
    expect(list.first.name, food('banana').name);
    expect(list.first.meal, MealType.breakfast);
    expect(list.first.kcal, closeTo(106.8, 0.01));
  });

  test('entries are kept per day', () async {
    await repo.add(entry('banana', MealType.breakfast, 120));
    await repo.add(entry('apple', MealType.snack, 180, DateTime(2026, 12, 15)));

    expect((await repo.getForDay(day)).length, 1);
    expect((await repo.getForDay(DateTime(2026, 12, 15))).length, 1);
    expect(await repo.getForDay(DateTime(2026, 12, 16)), isEmpty);
  });

  test('a time of day does not move the entry to another day', () async {
    await repo.add(
      entry('banana', MealType.snack, 100, DateTime(2026, 12, 14, 23, 45)),
    );
    expect((await repo.getForDay(day)).length, 1);
  });

  test('deleted entries disappear and the others stay', () async {
    await repo.add(entry('banana', MealType.breakfast, 120));
    await repo.add(entry('oats', MealType.breakfast, 40));

    final first = (await repo.getForDay(day)).first;
    await repo.delete(first.id!);

    final left = await repo.getForDay(day);
    expect(left.length, 1);
    expect(left.first.foodId, 'oats');
  });

  test('entries come back oldest first', () async {
    await repo.add(entry('oats', MealType.breakfast, 40));
    await repo.add(entry('banana', MealType.breakfast, 120));
    await repo.add(entry('apple', MealType.snack, 180));

    final ids = (await repo.getForDay(day)).map((e) => e.foodId).toList();
    expect(ids, ['oats', 'banana', 'apple']);
  });
}
