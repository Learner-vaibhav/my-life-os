import 'package:uuid/uuid.dart';

class IdGenerator {
  IdGenerator._();

  static const Uuid _uuid = Uuid();

  static String nextId() => _uuid.v7();

  static String nextDeviceId() => _uuid.v4();
}
