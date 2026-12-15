import 'package:ascendfit/domain/models/enums.dart';
import 'package:ascendfit/domain/models/training_enums.dart';
import 'package:drift/drift.dart';

@DataClassName('ProfileRow')
class Profiles extends Table {
  TextColumn get id => text()();
  IntColumn get birthYear => integer()();
  TextColumn get sex => textEnum<Sex>()();
  RealColumn get heightCm => real()();
  RealColumn get weightKg => real()();
  RealColumn get bodyFatPct => real().nullable()();
  TextColumn get activityLevel => textEnum<ActivityLevel>()();
  TextColumn get goal => textEnum<Goal>()();
  TextColumn get experience => textEnum<ExperienceLevel>()();
  TextColumn get physiqueId => text()();
  IntColumn get daysPerWeek => integer()();
  IntColumn get maxSessionMinutes => integer()();
  TextColumn get equipment => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncState => text().withDefault(const Constant('pending'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('BodyMeasurementRow')
class BodyMeasurements extends Table {
  TextColumn get id => text()();
  DateTimeColumn get measuredAt => dateTime()();
  RealColumn get weightKg => real()();
  RealColumn get bodyFatPct => real().nullable()();
  RealColumn get waistCm => real().nullable()();
  RealColumn get chestCm => real().nullable()();
  RealColumn get armCm => real().nullable()();
  RealColumn get thighCm => real().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncState => text().withDefault(const Constant('pending'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('NutritionTargetRow')
class NutritionTargets extends Table {
  TextColumn get id => text()();
  DateTimeColumn get validFrom => dateTime()();
  IntColumn get kcal => integer()();
  IntColumn get proteinG => integer()();
  IntColumn get carbsG => integer()();
  IntColumn get fatG => integer()();
  RealColumn get bmr => real()();
  RealColumn get tdee => real()();
  TextColumn get warnings => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncState => text().withDefault(const Constant('pending'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
