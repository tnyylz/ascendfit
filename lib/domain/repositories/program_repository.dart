import '../models/workout_program.dart';

abstract class ProgramRepository {
  Future<WorkoutProgram?> getActiveProgram();
  Future<void> saveActiveProgram(WorkoutProgram program, {String? name});
}
