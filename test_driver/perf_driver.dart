import 'dart:convert';
import 'dart:io';
import 'package:integration_test/integration_test_driver.dart';

/// Writes the frame timings of integration_test/smoothness_test.dart to
/// build/smoothness.json.
Future<void> main() => integrationDriver(
      responseDataCallback: (data) async {
        if (data == null) return;
        const keep = [
          'average_frame_build_time_millis',
          '90th_percentile_frame_build_time_millis',
          'worst_frame_build_time_millis',
          'missed_frame_build_budget_count',
          'average_frame_rasterizer_time_millis',
          '90th_percentile_frame_rasterizer_time_millis',
          'worst_frame_rasterizer_time_millis',
          'missed_frame_rasterizer_budget_count',
          'frame_count',
        ];
        final out = {
          for (final e in data.entries)
            if (e.value is Map)
              e.key: {for (final k in keep) k: (e.value as Map)[k]},
        };
        await Directory('build').create(recursive: true);
        await File('build/smoothness.json')
            .writeAsString(const JsonEncoder.withIndent('  ').convert(out));
      },
    );
