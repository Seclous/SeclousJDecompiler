// Coverage gate: line coverage of lib/core + lib/services must be >= the threshold (default 80).
// Generated code (`*.g.dart`, e.g. drift) is excluded.
//
// Usage (from app/): fvm flutter test --coverage && fvm dart run tool/check_coverage.dart [threshold]
// ignore_for_file: avoid_print
import 'dart:io';

void main(List<String> args) {
  final threshold = args.isEmpty ? 80.0 : double.parse(args.first);
  final lcov = File('coverage/lcov.info');
  if (!lcov.existsSync()) {
    stderr.writeln('coverage/lcov.info not found. Run `fvm flutter test --coverage` first.');
    exit(2);
  }

  final gated = RegExp(r'^lib[\\/](core|services)[\\/]');
  var total = 0;
  var hit = 0;
  var inGatedFile = false;

  for (final line in lcov.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      final path = line.substring(3);
      inGatedFile = gated.hasMatch(path) && !path.endsWith('.g.dart');
    } else if (inGatedFile && line.startsWith('DA:')) {
      total++;
      if (int.parse(line.substring(3).split(',')[1]) > 0) hit++;
    }
  }

  final percent = total == 0 ? 100.0 : 100 * hit / total;
  print('lib/core + lib/services line coverage: ${percent.toStringAsFixed(1)}% ($hit/$total), threshold $threshold%');
  if (percent < threshold) exit(1);
}
