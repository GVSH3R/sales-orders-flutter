import 'package:intl/intl.dart';

final _mxnFormat = NumberFormat.currency(locale: 'en_US', symbol: 'MX\$');

String formatMxn(double amount) => _mxnFormat.format(amount);
