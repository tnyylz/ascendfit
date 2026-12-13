/// Which weekdays to train on. 0 = Monday ... 6 = Sunday.
/// Spreads sessions so that hard days are separated by rest where possible.
List<int> weekdaysFor(int daysPerWeek) {
  switch (daysPerWeek) {
    case 2:
      return const [0, 3];
    case 3:
      return const [0, 2, 4];
    case 4:
      return const [0, 1, 3, 4];
    case 5:
      return const [0, 1, 2, 4, 5];
    case 6:
      return const [0, 1, 2, 3, 4, 5];
    default:
      throw ArgumentError.value(
        daysPerWeek,
        'daysPerWeek',
        'must be between 2 and 6',
      );
  }
}
