T? tryEnumByName<T extends Enum>(Iterable<T> values, String? name) {
  if (name == null || name.isEmpty) return null;
  for (final value in values) {
    if (value.name == name) return value;
  }
  return null;
}

T enumByNameOrDefault<T extends Enum>(
  Iterable<T> values,
  String? name,
  T fallback,
) {
  return tryEnumByName(values, name) ?? fallback;
}
