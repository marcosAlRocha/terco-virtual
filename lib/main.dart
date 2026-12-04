import 'package:terco_virtual/bootstrap.dart';
import 'package:terco_virtual/data/logging/console_logger.dart';
import 'package:terco_virtual/presentation/app.dart';

void main() {
  final logger = ConsoleLogger();
  bootstrap(
    logger: logger,
    appBuilder: () => TercoApp(logger: logger),
  );
}
