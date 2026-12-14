import 'package:uuid/uuid.dart';

const _uuid = Uuid();

String createIdempotencyKey() => _uuid.v4();
