/// Tolerant readers for Laravel JSON. PHP serializes empty maps as `[]` and
/// whole floats as ints, so DTO mappers read through these instead of casts.
library;

Map<String, Object?> jsonMap(Object? value) => value is Map
    ? value.map((key, item) => MapEntry(key.toString(), item))
    : const {};

List<Object?> jsonList(Object? value) => value is List ? value : const [];

List<Map<String, Object?>> jsonMaps(Object? value) =>
    jsonList(value).whereType<Map<Object?, Object?>>().map(jsonMap).toList();

String? jsonString(Object? value) => switch (value) {
  final String text when text.trim().isNotEmpty => text,
  final num number => number.toString(),
  _ => null,
};

int jsonInt(Object? value, [int fallback = 0]) => switch (value) {
  final int number => number,
  final num number => number.round(),
  final String text => int.tryParse(text) ?? fallback,
  _ => fallback,
};

double jsonDouble(Object? value, [double fallback = 0]) => switch (value) {
  final num number => number.toDouble(),
  final String text => double.tryParse(text) ?? fallback,
  _ => fallback,
};

bool jsonBool(Object? value) => value == true || value == 1;

DateTime? jsonDate(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

List<String> jsonStrings(Object? value) =>
    jsonList(value).map(jsonString).whereType<String>().toList();
