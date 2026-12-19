import 'dart:convert';
import 'dart:io';

import 'package:tinyrack_ui/tinyrack_ui_check.dart';

Future<void> main(List<String> arguments) async {
  try {
    final flags = <String, String>{};
    final args = arguments.iterator;
    while (args.moveNext()) {
      final parts = args.current.split('=');
      final key = parts.first;
      if (flags.containsKey(key)) throw FormatException('Duplicate flag: $key');
      if (const {'--strict', '--list-rules', '--layout-only'}.contains(key) &&
          parts.length == 1) {
        flags[key] = 'true';
        continue;
      }
      if (!const {'--config', '--category', '--format', '--root'}.contains(key)) {
        throw FormatException('Unknown flag: $key');
      }
      final value = parts.length > 1
          ? parts.skip(1).join('=')
          : args.moveNext()
          ? args.current
          : '';
      if (value.isEmpty || value.startsWith('--')) {
        throw FormatException('Missing value for $key');
      }
      flags[key] = value;
    }
    final strict = flags.containsKey('--strict');
    final layout = flags.containsKey('--layout-only');
    final category = layout ? 'layout' : flags['--category'];
    if ((strict && category != null) ||
        (layout && flags.containsKey('--category'))) {
      throw const FormatException('Cannot combine strict and filtered checks.');
    }
    final format = TinyrackCheckFormat.values.byName(
      flags['--format'] ?? 'pretty',
    );
    final rules = Map.fromEntries(
      tinyrackRules.entries.where(
        (r) => category == null || r.key.split('/').first == category,
      ),
    );
    if (rules.isEmpty) throw FormatException('Unknown category: $category');
    if (flags.containsKey('--list-rules')) {
      stdout.writeln(
        format == TinyrackCheckFormat.json
            ? jsonEncode(rules)
            : rules.entries.map((r) => '${r.key}: ${r.value}').join('\n'),
      );
      return;
    }
    final result = await checkTinyrackProject(
      TinyrackCheckOptions(
        configPath: flags['--config'],
        root: flags['--root'] ?? Directory.current.path,
        strict: strict || flags.containsKey('--category'),
      ),
    );
    if (result.checkedFiles == 0) {
      throw const FormatException('No application sources found.');
    }
    final report = category == null
        ? result
        : TinyrackCheckResult(
            checkedFiles: result.checkedFiles,
            violations: result.violations
                .where((v) => rules.containsKey(v.ruleId))
                .toList(),
          );
    stdout.writeln(formatTinyrackCheckResult(report, format));
    exitCode = report.violations.isEmpty ? 0 : 1;
  } on Object catch (error) {
    stderr.writeln('tinyrack_ui_check: $error');
    exitCode = 2;
  }
}
