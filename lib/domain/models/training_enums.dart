enum MuscleGroup {
  chest,
  back,
  shoulders, // front delts / overhead pressing
  sideDelts,
  rearDelts,
  biceps,
  triceps,
  quads,
  hamstrings,
  glutes,
  calves,
  abs,
}

enum Equipment { barbell, dumbbell, machine, cable, pullUpBar, bodyweight }

enum ExperienceLevel { beginner, intermediate, advanced }

enum SplitType { fullBody, upperLower, upperLowerPushPullLegs, pushPullLegs }

enum DayFocus { fullBody, upper, lower, push, pull, legs }

/// The UI maps these values to localized messages.
enum ProgramWarning {
  volumeReducedForTime, // sets were trimmed to fit the session length
  noExerciseAvailable, // a muscle was skipped: no exercise for the equipment
  sessionStillTooLong, // even the minimum plan exceeds the session length
}
