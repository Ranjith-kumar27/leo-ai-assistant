import 'package:uuid/uuid.dart';

/// Abstraction for generating unique identifiers (test-friendly).
abstract interface class IdGenerator {
  String nextId();
}

/// UUID v4 implementation backed by package:uuid.
final class UuidGenerator implements IdGenerator {
  const UuidGenerator();

  static const Uuid _uuid = Uuid();

  @override
  String nextId() => _uuid.v4();
}
