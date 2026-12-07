import 'dart:io';

import 'package:flutter/material.dart';
import 'package:patili_dostlar/main.dart';
import 'package:patili_dostlar/models/health/health_document.dart';
import 'package:pdfx/pdfx.dart';

class DocumentPreviewScreen extends StatefulWidget {
  final HealthDocument document;
  final FurColorTheme theme;

  const DocumentPreviewScreen({
    super.key,
    required this.document,
    required this.theme,
  });

  @override
  State<DocumentPreviewScreen> createState() => _DocumentPreviewScreenState();
}

class _DocumentPreviewScreenState extends State<DocumentPreviewScreen> {
  PdfControllerPinch? _pdfController;

  @override
  void initState() {
    super.initState();
    if (widget.document.isPdf) {
      _pdfController = PdfControllerPinch(
        document: PdfDocument.openFile(widget.document.filePath),
      );
    }
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final file = File(widget.document.filePath);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.document.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        foregroundColor: widget.theme.textOnPrimary,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: widget.theme.appBarGradient),
          ),
        ),
      ),
      body: !file.existsSync()
          ? _PreviewError(
              message: 'Belge dosyası bulunamadı.',
              theme: widget.theme,
            )
          : widget.document.isPdf
          ? PdfViewPinch(
              controller: _pdfController!,
              builders: const PdfViewPinchBuilders<DefaultBuilderOptions>(
                options: DefaultBuilderOptions(),
              ),
            )
          : widget.document.isImage
          ? InteractiveViewer(
              minScale: 0.5,
              maxScale: 5,
              child: Center(
                child: Image.file(
                  file,
                  fit: BoxFit.contain,
                  errorBuilder: (_, error, _) {
                    return _PreviewError(
                      message: 'Görsel açılamadı.',
                      theme: widget.theme,
                    );
                  },
                ),
              ),
            )
          : _PreviewError(
              message: 'Desteklenmeyen belge biçimi.',
              theme: widget.theme,
            ),
    );
  }
}

class _PreviewError extends StatelessWidget {
  final String message;
  final FurColorTheme theme;

  const _PreviewError({required this.message, required this.theme});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            size: 48,
            color: theme.accentForSurface,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
