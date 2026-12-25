import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/date_utils.dart';
import '../data/admin_repository.dart';
import '../providers/admin_providers.dart';

class AdminExportScreen extends ConsumerStatefulWidget {
  const AdminExportScreen({super.key});

  @override
  ConsumerState<AdminExportScreen> createState() => _AdminExportScreenState();
}

class _AdminExportScreenState extends ConsumerState<AdminExportScreen> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  bool _exporting = false;
  double _progress = 0;
  ExcelExportResult? _lastResult;

  Future<void> _pickDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2022),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _runExport() async {
    final candidates = ref.read(allCandidatesProvider).valueOrNull;
    if (candidates == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Candidates are still loading...')),
      );
      return;
    }

    setState(() {
      _exporting = true;
      _progress = 0;
      _lastResult = null;
    });

    try {
      final result =
          await ref.read(adminRepositoryProvider).exportCandidatesToExcel(
                candidates: candidates,
                startDate: _startDate,
                endDate: _endDate,
                onProgress: (p) {
                  if (mounted) {
                    setState(() => _progress = p.clamp(0.0, 1.0));
                  }
                },
              );
      if (!mounted) return;
      setState(() => _lastResult = result);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Exported ${result.rowCount} candidates (${result.fileName})',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final candidates = ref.watch(allCandidatesProvider).valueOrNull ?? const [];
    final rangeStart = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final rangeEnd =
        DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);
    final matchCount = candidates.where((c) {
      final created = c.createdAt;
      if (created == null) return false;
      return !created.isBefore(rangeStart) && !created.isAfter(rangeEnd);
    }).length;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Export Candidates')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Icon(
                            Icons.table_chart_outlined,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Excel Candidate Report',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Generates .xlsx, saves locally, and archives to Firebase Storage.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: theme.colorScheme.outlineVariant),
                      ),
                      leading: const Icon(Icons.date_range_outlined),
                      title: const Text('Start Date'),
                      subtitle: Text(formatShortDate(_startDate)),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap: _exporting ? null : () => _pickDate(isStart: true),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: theme.colorScheme.outlineVariant),
                      ),
                      leading: const Icon(Icons.event_outlined),
                      title: const Text('End Date'),
                      subtitle: Text(formatShortDate(_endDate)),
                      trailing: const Icon(Icons.edit_calendar_outlined),
                      onTap:
                          _exporting ? null : () => _pickDate(isStart: false),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Matching candidates'),
                          Text(
                            '$matchCount',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_exporting) ...[
                      LinearProgressIndicator(value: _progress),
                      const SizedBox(height: 8),
                      Text(
                        'Uploading workbook... ${(_progress * 100).round()}%',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ] else
                      FilledButton.icon(
                        onPressed: matchCount == 0 ? null : _runExport,
                        icon: const Icon(Icons.file_download_outlined),
                        label: const Text('Generate & Export Excel'),
                      ),
                    if (_lastResult != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF059669).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Export Complete',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF059669),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_lastResult!.fileName} (${_lastResult!.rowCount} rows)',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
