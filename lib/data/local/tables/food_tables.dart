import 'package:ascendfit/domain/models/food_models.dart';
import 'package:drift/drift.dart';

@DataClassName('FoodLogRow')
class FoodLogEntries extends Table {
  TextColumn get id => text()();

  /// Midnight (local time) of the day the food was eaten.
  DateTimeColumn get loggedOn => dateTime()();
  TextColumn get meal => textEnum<MealType>()();
  TextColumn get foodId => text().nullable()();
  TextColumn get name => text()();
  RealColumn get grams => real()();
  RealColumn get kcal => real()();
  RealColumn get proteinG => real()();
  RealColumn get carbsG => real()();
  RealColumn get fatG => real()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncState => text().withDefault(const Constant('pending'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
