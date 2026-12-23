import 'package:drift/drift.dart';

import '../../domain/models/enum_parsing.dart';
import '../../domain/models/training_enums.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/models/user_setup.dart';
import '../../domain/repositories/profile_repository.dart';
import '../local/app_database.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  static const _localId = 'local';

  @override
  Future<UserSetup?> getSetup() async {
    final row =
        await (_db.select(_db.profiles)
              ..where((t) => t.id.equals(_localId) & t.deletedAt.isNull()))
            .getSingleOrNull();
    if (row == null) return null;

    final equipment = row.equipment
        .split(',')
        .where((s) => s.isNotEmpty)
        .map((s) => tryEnumByName(Equipment.values, s)).whereType<Equipment>()
        .toSet();

    return UserSetup(
      profile: UserProfile(
        sex: row.sex,
        age: _now().year - row.birthYear,
        heightCm: row.heightCm,
        weightKg: row.weightKg,
        bodyFatPct: row.bodyFatPct,
        activityLevel: row.activityLevel,
        goal: row.goal,
      ),
      training: TrainingPreferences(
        experience: row.experience,
        daysPerWeek: row.daysPerWeek,
        maxSessionMinutes: row.maxSessionMinutes,
        equipment: equipment,
        physiqueId: row.physiqueId,
      ),
    );
  }

  @override
  Future<void> saveSetup(UserSetup setup) async {
    final now = _now();
    final p = setup.profile;
    final t = setup.training;
    final birthYear = now.year - p.age;
    final equipment = (t.equipment.map((e) => e.name).toList()..sort()).join(
      ',',
    );

    final existing = await (_db.select(
      _db.profiles,
    )..where((r) => r.id.equals(_localId))).getSingleOrNull();

    if (existing == null) {
      await _db
          .into(_db.profiles)
          .insert(
            ProfilesCompanion.insert(
              id: _localId,
              birthYear: birthYear,
              sex: p.sex,
              heightCm: p.heightCm,
              weightKg: p.weightKg,
              bodyFatPct: Value(p.bodyFatPct),
              activityLevel: p.activityLevel,
              goal: p.goal,
              experience: t.experience,
              physiqueId: t.physiqueId,
              daysPerWeek: t.daysPerWeek,
              maxSessionMinutes: t.maxSessionMinutes,
              equipment: equipment,
              createdAt: now,
              updatedAt: now,
            ),
          );
    } else {
      await (_db.update(
        _db.profiles,
      )..where((r) => r.id.equals(_localId))).write(
        ProfilesCompanion(
          birthYear: Value(birthYear),
          sex: Value(p.sex),
          heightCm: Value(p.heightCm),
          weightKg: Value(p.weightKg),
          bodyFatPct: Value(p.bodyFatPct),
          activityLevel: Value(p.activityLevel),
          goal: Value(p.goal),
          experience: Value(t.experience),
          physiqueId: Value(t.physiqueId),
          daysPerWeek: Value(t.daysPerWeek),
          maxSessionMinutes: Value(t.maxSessionMinutes),
          equipment: Value(equipment),
          updatedAt: Value(now),
          deletedAt: const Value(null),
          syncState: const Value('pending'),
        ),
      );
    }
  }
}
