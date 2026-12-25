import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pdfx/pdfx.dart';
import 'package:url_launcher/url_launcher.dart';

/// Descriptor for a candidate document PDF stored in Firebase Storage.
class DocumentEntry {
  const DocumentEntry({
    required this.title,
    required this.url,
  });

  final String title;
  final String? url;

  bool get isAvailable {
    final trimmed = url?.trim() ?? '';
    return trimmed.isNotEmpty && trimmed != 'N/A' && trimmed.startsWith('http');
  }
}

/// Reusable document list card + full-screen PDF viewer using `pdfx`.
class CandidateDocumentsSection extends StatelessWidget {
  const CandidateDocumentsSection({
    super.key,
    required this.documents,
  });

  final List<DocumentEntry> documents;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Uploaded Documents',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        ...documents.map((doc) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: doc.isAvailable
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.surfaceContainerHighest,
                  child: Icon(
                    doc.isAvailable
                        ? Icons.picture_as_pdf_rounded
                        : Icons.insert_drive_file_outlined,
                    color: doc.isAvailable
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                title: Text(
                  doc.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  doc.isAvailable ? 'Tap to preview PDF' : 'Not uploaded',
                  style: TextStyle(
                    color: doc.isAvailable
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.outline,
                  ),
                ),
                trailing: doc.isAvailable
                    ? Icon(
                        Icons.open_in_new_rounded,
                        size: 20,
                        color: theme.colorScheme.primary,
                      )
                    : null,
                onTap: doc.isAvailable
                    ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PdfPreviewScreen(
                              title: doc.title,
                              url: doc.url!,
                            ),
                          ),
                        );
                      }
                    : null,
              ),
            ),
          );
        }),
      ],
    );
  }
}

/// Cross-platform in-memory PDF preview screen powered by `pdfx`.
class PdfPreviewScreen extends StatefulWidget {
  const PdfPreviewScreen({
    super.key,
    required this.title,
    required this.url,
  });

  final String title;
  final String url;

  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  PdfControllerPinch? _pdfController;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await http.get(Uri.parse(widget.url));
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode} while downloading PDF');
      }
      final Uint8List bytes = response.bodyBytes;
      final controller = PdfControllerPinch(
        document: PdfDocument.openData(bytes),
      );
      if (!mounted) {
        controller.dispose();
        return;
      }
      setState(() {
        _pdfController = controller;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  Future<void> _openExternally() async {
    final uri = Uri.tryParse(widget.url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Open externally',
            onPressed: _openExternally,
            icon: const Icon(Icons.open_in_browser_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator.adaptive())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 48,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Unable to preview PDF inline',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _loadPdf,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Retry'),
                            ),
                            FilledButton.icon(
                              onPressed: _openExternally,
                              icon: const Icon(Icons.open_in_new_rounded),
                              label: const Text('Open External'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              : PdfViewPinch(
                  controller: _pdfController!,
                  builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
                    options: const DefaultBuilderOptions(),
                    documentLoaderBuilder: (_) =>
                        const Center(child: CircularProgressIndicator.adaptive()),
                    pageLoaderBuilder: (_) =>
                        const Center(child: CircularProgressIndicator.adaptive()),
                    errorBuilder: (_, error) => Center(
                      child: Text('Render error: $error'),
                    ),
                  ),
                ),
    );
  }
}
