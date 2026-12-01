import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import '../core/constants/app_colors.dart';
import '../models/revision_model.dart';

class PdfDocumentViewer extends StatefulWidget {
  final String title;
  final String fileName;
  final String? filePath;
  final Uint8List? fileBytes;
  final List<RevisionModel> revisions;
  final Function(int pageNumber, String note)? onAddAnnotation;
  final bool isDosen;

  const PdfDocumentViewer({
    super.key,
    required this.title,
    required this.fileName,
    this.filePath,
    this.fileBytes,
    this.revisions = const [],
    this.onAddAnnotation,
    this.isDosen = false,
  });

  @override
  State<PdfDocumentViewer> createState() => _PdfDocumentViewerState();
}

class _PdfDocumentViewerState extends State<PdfDocumentViewer> {
  final PdfViewerController _pdfController = PdfViewerController();
  int _currentPage = 1;
  int _totalPages = 0;
  bool _isViewerReady = false;

  bool get _hasByteData =>
      widget.fileBytes != null && widget.fileBytes!.isNotEmpty;

  bool get _hasUsableFilePath =>
      !kIsWeb &&
      widget.filePath != null &&
      widget.filePath!.trim().isNotEmpty &&
      !widget.filePath!.startsWith('dokumen/');

  bool get _canRenderPdf => _hasByteData || _hasUsableFilePath;

  void _goToPage(int page) {
    if (!_isViewerReady || _totalPages <= 0) return;
    final target = page.clamp(1, _totalPages);
    _pdfController.goToPage(pageNumber: target);
  }

  void _openFullScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _FullScreenPdfReaderPage(
          title: widget.title,
          fileName: widget.fileName,
          filePath: widget.filePath,
          fileBytes: widget.fileBytes,
          initialPage: _currentPage,
          revisions: widget.revisions,
          isDosen: widget.isDosen,
          onAddAnnotation: widget.onAddAnnotation,
        ),
      ),
    );
  }

  void _showAddAnnotationDialog() {
    final noteController = TextEditingController();
    final targetPage = _currentPage > 0 ? _currentPage : 1;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Row(
          children: [
            const Icon(Icons.note_add_outlined, color: AppColors.primary, size: 22),
            const SizedBox(width: 8),
            Text(
              'Catatan Halaman $targetPage',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tuliskan poin koreksi untuk disematkan pada halaman ini:',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Contoh: Perbaiki penulisan sitasi pada paragraf kedua...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = noteController.text.trim();
              if (text.isNotEmpty && widget.onAddAnnotation != null) {
                widget.onAddAnnotation!(targetPage, text);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Catatan disematkan pada Halaman $targetPage'),
                    backgroundColor: AppColors.statusProses,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('Simpan Catatan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    // Minimal 650px atau sekitar 72% tinggi viewport agar PDF terbaca lega
    final double viewerHeight =
        (screenHeight * 0.72) < 650.0 ? 650.0 : (screenHeight * 0.72);
    final pageRevisions =
        widget.revisions.where((r) => r.halamanRevisi == _currentPage).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Toolbar (File info, Zoom, Layar Penuh)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: AppColors.statusRevisi,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.fileName,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_canRenderPdf) ...[
                  IconButton(
                    icon: const Icon(Icons.zoom_out_rounded, size: 19),
                    color: AppColors.textSecondary,
                    tooltip: 'Perkecil',
                    visualDensity: VisualDensity.compact,
                    onPressed: _isViewerReady
                        ? () => _pdfController.zoomDown()
                        : null,
                  ),
                  IconButton(
                    icon: const Icon(Icons.zoom_in_rounded, size: 19),
                    color: AppColors.textSecondary,
                    tooltip: 'Perbesar',
                    visualDensity: VisualDensity.compact,
                    onPressed: _isViewerReady
                        ? () => _pdfController.zoomUp()
                        : null,
                  ),
                  const SizedBox(width: 4),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.border),
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _openFullScreen,
                    icon: const Icon(Icons.open_in_full_rounded, size: 14),
                    label: const Text(
                      'Layar Penuh',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Area Utama Pembaca PDF
          if (_canRenderPdf)
            SizedBox(
              height: viewerHeight,
              width: double.infinity,
              child: _buildPdfCanvas(
                controller: _pdfController,
                initialPage: 1,
                onReady: (doc, ctrl) {
                  if (mounted) {
                    setState(() {
                      _isViewerReady = true;
                      _totalPages = doc.pages.length;
                      _currentPage = ctrl.pageNumber ?? 1;
                    });
                  }
                },
                onPageChanged: (page) {
                  if (page != null && mounted && page != _currentPage) {
                    setState(() => _currentPage = page);
                  }
                },
              ),
            )
          else
            _buildUnavailableState(),

          // Strip Catatan Revisi untuk Halaman Saat Ini
          if (pageRevisions.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                color: AppColors.statusRevisiBg,
                border: Border(top: BorderSide(color: Color(0xFFFECACA))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.edit_note_rounded,
                        color: AppColors.statusRevisiText,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Catatan Halaman $_currentPage',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: AppColors.statusRevisiText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ...pageRevisions.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '• ${r.catatan}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.statusRevisiText,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Kontrol Navigasi Bawah yang Mudah Dijangkau
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                // Navigasi Halaman
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _NavPageButton(
                      icon: Icons.chevron_left_rounded,
                      label: 'Sebelumnya',
                      onPressed: (_isViewerReady && _currentPage > 1)
                          ? () => _goToPage(_currentPage - 1)
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        _totalPages > 0
                            ? 'Hal $_currentPage / $_totalPages'
                            : 'Hal - / -',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _NavPageButton(
                      icon: Icons.chevron_right_rounded,
                      label: 'Berikutnya',
                      iconAtEnd: true,
                      onPressed: (_isViewerReady && _currentPage < _totalPages)
                          ? () => _goToPage(_currentPage + 1)
                          : null,
                    ),
                  ],
                ),

                // Tombol Beri Catatan untuk Dosen
                if (widget.isDosen)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _showAddAnnotationDialog,
                    icon: const Icon(Icons.add_comment_outlined, size: 15),
                    label: const Text(
                      'Beri Catatan',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPdfCanvas({
    required PdfViewerController controller,
    required int initialPage,
    required void Function(PdfDocument, PdfViewerController) onReady,
    required void Function(int?) onPageChanged,
  }) {
    final params = PdfViewerParams(
      backgroundColor: const Color(0xFFF1F5F9),
      pageDropShadow: const BoxShadow(
        color: Color(0x160F172A),
        blurRadius: 8,
        offset: Offset(0, 2),
      ),
      onViewerReady: onReady,
      onPageChanged: onPageChanged,
      loadingBannerBuilder: (context, bytesDownloaded, totalBytes) {
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(strokeWidth: 2.5),
              SizedBox(height: 12),
              Text(
                'Memuat dokumen PDF...',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
            ],
          ),
        );
      },
      errorBannerBuilder: (context, error, stackTrace, documentRef) {
        return _buildUnavailableState(
          message:
              'Berkas PDF tidak dapat dibuka atau belum tersedia secara fisik di perangkat ini.',
        );
      },
    );

    if (_hasByteData) {
      final uniqueSourceName =
          '${widget.fileName}_${widget.fileBytes!.lengthInBytes}_${identityHashCode(widget.fileBytes)}';
      return PdfViewer.data(
        widget.fileBytes!,
        sourceName: uniqueSourceName,
        controller: controller,
        initialPageNumber: initialPage,
        params: params,
      );
    }

    return PdfViewer.file(
      widget.filePath!,
      controller: controller,
      initialPageNumber: initialPage,
      params: params,
    );
  }

  Widget _buildUnavailableState({String? message}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
      color: const Color(0xFFF8FAFC),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.picture_as_pdf_outlined,
              size: 34,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Berkas PDF Asli Belum Tersedia',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Text(
              message ??
                  'Data contoh awal ini belum memuat berkas PDF fisik. Silakan ajukan dokumen baru atau unggah revisi PDF dari perangkat Anda untuk melihat pratinjau dokumen asli.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavPageButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool iconAtEnd;
  final VoidCallback? onPressed;

  const _NavPageButton({
    required this.icon,
    required this.label,
    this.iconAtEnd = false,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        disabledForegroundColor: AppColors.textTertiary,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!iconAtEnd) ...[
            Icon(icon, size: 16),
            const SizedBox(width: 2),
          ],
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          if (iconAtEnd) ...[
            const SizedBox(width: 2),
            Icon(icon, size: 16),
          ],
        ],
      ),
    );
  }
}

class _FullScreenPdfReaderPage extends StatefulWidget {
  final String title;
  final String fileName;
  final String? filePath;
  final Uint8List? fileBytes;
  final int initialPage;
  final List<RevisionModel> revisions;
  final bool isDosen;
  final Function(int pageNumber, String note)? onAddAnnotation;

  const _FullScreenPdfReaderPage({
    required this.title,
    required this.fileName,
    this.filePath,
    this.fileBytes,
    required this.initialPage,
    required this.revisions,
    required this.isDosen,
    this.onAddAnnotation,
  });

  @override
  State<_FullScreenPdfReaderPage> createState() =>
      _FullScreenPdfReaderPageState();
}

class _FullScreenPdfReaderPageState extends State<_FullScreenPdfReaderPage> {
  final PdfViewerController _controller = PdfViewerController();
  late int _currentPage;
  int _totalPages = 0;
  bool _isReady = false;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage > 0 ? widget.initialPage : 1;
  }

  void _goToPage(int page) {
    if (!_isReady || _totalPages <= 0) return;
    _controller.goToPage(pageNumber: page.clamp(1, _totalPages));
  }

  void _showAnnotationModal() {
    final noteController = TextEditingController();
    final targetPage = _currentPage > 0 ? _currentPage : 1;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Catatan Halaman $targetPage',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: noteController,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Tulis catatan perbaikan untuk halaman ini...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = noteController.text.trim();
              if (text.isNotEmpty && widget.onAddAnnotation != null) {
                widget.onAddAnnotation!(targetPage, text);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Catatan disematkan pada Halaman $targetPage'),
                    backgroundColor: AppColors.statusProses,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasBytes = widget.fileBytes != null && widget.fileBytes!.isNotEmpty;

    final params = PdfViewerParams(
      backgroundColor: const Color(0xFFF1F5F9),
      pageDropShadow: const BoxShadow(
        color: Color(0x160F172A),
        blurRadius: 8,
        offset: Offset(0, 2),
      ),
      onViewerReady: (doc, ctrl) {
        if (mounted) {
          setState(() {
            _isReady = true;
            _totalPages = doc.pages.length;
            _currentPage = ctrl.pageNumber ?? widget.initialPage;
          });
        }
      },
      onPageChanged: (page) {
        if (page != null && mounted && page != _currentPage) {
          setState(() => _currentPage = page);
        }
      },
      loadingBannerBuilder: (context, _, _) => const Center(
        child: CircularProgressIndicator(strokeWidth: 2.5),
      ),
      errorBannerBuilder: (context, error, stackTrace, ref) => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Berkas PDF tidak dapat dimuat.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.fileName,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              widget.title,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w400,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.zoom_out_rounded),
            tooltip: 'Perkecil',
            onPressed: _isReady ? () => _controller.zoomDown() : null,
          ),
          IconButton(
            icon: const Icon(Icons.zoom_in_rounded),
            tooltip: 'Perbesar',
            onPressed: _isReady ? () => _controller.zoomUp() : null,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: hasBytes
                ? PdfViewer.data(
                    widget.fileBytes!,
                    sourceName:
                        'fs_${widget.fileName}_${widget.fileBytes!.lengthInBytes}_${identityHashCode(widget.fileBytes)}',
                    controller: _controller,
                    initialPageNumber: widget.initialPage,
                    params: params,
                  )
                : PdfViewer.file(
                    widget.filePath ?? '',
                    controller: _controller,
                    initialPageNumber: widget.initialPage,
                    params: params,
                  ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _NavPageButton(
                        icon: Icons.chevron_left_rounded,
                        label: 'Sebelumnya',
                        onPressed: (_isReady && _currentPage > 1)
                            ? () => _goToPage(_currentPage - 1)
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _totalPages > 0
                            ? 'Hal $_currentPage / $_totalPages'
                            : 'Hal -',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _NavPageButton(
                        icon: Icons.chevron_right_rounded,
                        label: 'Berikutnya',
                        iconAtEnd: true,
                        onPressed: (_isReady && _currentPage < _totalPages)
                            ? () => _goToPage(_currentPage + 1)
                            : null,
                      ),
                    ],
                  ),
                  if (widget.isDosen && widget.onAddAnnotation != null)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                      onPressed: _showAnnotationModal,
                      icon: const Icon(Icons.add_comment_outlined, size: 16),
                      label: const Text('Beri Catatan', style: TextStyle(fontSize: 12.5)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
