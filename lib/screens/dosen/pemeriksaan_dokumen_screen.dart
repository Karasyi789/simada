import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/document_model.dart';
import '../../services/simada_repository.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/pdf_document_viewer.dart';
import '../../widgets/custom_button.dart';

class PemeriksaanDokumenScreen extends StatefulWidget {
  final int dokumenId;

  const PemeriksaanDokumenScreen({super.key, required this.dokumenId});

  @override
  State<PemeriksaanDokumenScreen> createState() =>
      _PemeriksaanDokumenScreenState();
}

class _PemeriksaanDokumenScreenState extends State<PemeriksaanDokumenScreen> {
  final SimadaRepository _repo = SimadaRepository();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onRepoChange);
  }

  @override
  void dispose() {
    _repo.removeListener(_onRepoChange);
    super.dispose();
  }

  void _onRepoChange() {
    if (mounted) setState(() {});
  }

  void _showFifoLockedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Dokumen terkunci. Selesaikan dokumen urutan sebelumnya terlebih dahulu.',
        ),
        backgroundColor: AppColors.statusMenunggu,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _addAnnotationFromViewer(int pageNumber, String note) {
    if (!_repo.canValidateDocument(widget.dokumenId)) {
      _showFifoLockedMessage();
      return;
    }

    _repo.updateDocumentStatus(
      dokumenId: widget.dokumenId,
      newStatus: AppConstants.statusRevisi,
      revisionNotes: note,
      revisionPage: pageNumber,
    );
  }

  void _approveDocument(DocumentModel doc) {
    if (_isSubmitting) return;
    if (!_repo.canValidateDocument(doc.dokumenId)) {
      _showFifoLockedMessage();
      return;
    }

    setState(() => _isSubmitting = true);

    _repo.updateDocumentStatus(
      dokumenId: doc.dokumenId,
      newStatus: AppConstants.statusSelesai,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Dokumen #${doc.dokumenId} berhasil disetujui.'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _showRequestRevisionDialog(DocumentModel doc) async {
    if (_isSubmitting) return;
    if (!_repo.canValidateDocument(doc.dokumenId)) {
      _showFifoLockedMessage();
      return;
    }

    final noteController = TextEditingController();
    final pageController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.statusMenungguBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.edit_note_rounded,
                color: AppColors.statusMenungguText,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Minta Revisi Dokumen',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tambahkan catatan perbaikan untuk mahasiswa sebelum status dokumen diubah menjadi Revisi.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: pageController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Halaman (opsional)',
                  hintText: 'Contoh: 2',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                maxLines: 3,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Catatan Koreksi',
                  hintText: 'Tuliskan poin bagian yang perlu diperbaiki...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusMenunggu,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Kirim Revisi'),
          ),
        ],
      ),
    );

    final noteText = noteController.text.trim();
    final pageNum = int.tryParse(pageController.text.trim());
    noteController.dispose();
    pageController.dispose();

    if (confirmed != true || !mounted || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    _repo.updateDocumentStatus(
      dokumenId: doc.dokumenId,
      newStatus: AppConstants.statusRevisi,
      revisionNotes: noteText.isNotEmpty
          ? noteText
          : 'Perlu perbaikan sesuai catatan pemeriksaan dosen.',
      revisionPage: pageNum,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Dokumen #${doc.dokumenId} ditandai perlu revisi.'),
        backgroundColor: AppColors.statusMenunggu,
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _showChangeStatusDialog(DocumentModel doc) async {
    if (_isSubmitting) return;
    if (!_repo.canValidateDocument(doc.dokumenId)) {
      _showFifoLockedMessage();
      return;
    }

    String selectedStatus = doc.status;
    final noteController = TextEditingController();
    final pageController = TextEditingController();

    final savedStatus = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalContext, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(modalContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Ubah Status Dokumen',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(modalContext).pop(),
                  ),
                ],
              ),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Status Selector Options
              ...[
                AppConstants.statusSedangDiperiksa,
                AppConstants.statusRevisi,
                AppConstants.statusSelesai,
                AppConstants.statusMenunggu,
              ].map((statusOption) {
                final isSelected = selectedStatus == statusOption;
                return InkWell(
                  onTap: () {
                    setModalState(() => selectedStatus = statusOption);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primarySoftBg
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textTertiary,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        StatusBadge(status: statusOption),
                      ],
                    ),
                  ),
                );
              }),

              // Catatan koreksi jika Revisi dipilih
              if (selectedStatus == AppConstants.statusRevisi) ...[
                const SizedBox(height: 14),
                const Text(
                  'Catatan Perbaikan & Halaman',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 90,
                      child: TextField(
                        controller: pageController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Halaman',
                          hintText: 'Misal: 3',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: noteController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Catatan Koreksi',
                          hintText: 'Poin yang perlu direvisi...',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),

              // Tombol Konfirmasi
              CustomButton(
                text: 'Simpan Perubahan',
                icon: Icons.check_rounded,
                onPressed: () =>
                    Navigator.of(modalContext).pop(selectedStatus),
              ),
            ],
          ),
        ),
      ),
    );

    final noteText = noteController.text.trim();
    final pageNum = int.tryParse(pageController.text.trim());
    noteController.dispose();
    pageController.dispose();

    if (savedStatus == null || !mounted || _isSubmitting) return;

    final shouldAutoClose =
        savedStatus == AppConstants.statusSelesai ||
        savedStatus == AppConstants.statusRevisi;

    if (shouldAutoClose) {
      setState(() => _isSubmitting = true);
    }

    _repo.updateDocumentStatus(
      dokumenId: doc.dokumenId,
      newStatus: savedStatus,
      revisionNotes: noteText.isNotEmpty
          ? noteText
          : (savedStatus == AppConstants.statusRevisi
                ? 'Harap lengkapi dan perbaiki bagian dokumen ini sesuai petunjuk dosen.'
                : null),
      revisionPage: pageNum,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Status dokumen berhasil diubah menjadi: $savedStatus'),
        backgroundColor: savedStatus == AppConstants.statusRevisi
            ? AppColors.statusMenunggu
            : AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (shouldAutoClose) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = _repo.getDocumentById(widget.dokumenId);

    if (doc == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Pemeriksaan Dokumen')),
        body: const Center(child: Text('Data dokumen tidak ditemukan.')),
      );
    }

    final student = _repo.getUserById(doc.mahasiswaId);
    final revisions = _repo.getRevisionsForDocument(doc.dokumenId);
    final bool canValidate = _repo.canValidateDocument(doc.dokumenId);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text('Pemeriksaan Dokumen #${doc.dokumenId}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
        actions: [
          if (canValidate)
            IconButton(
              icon: const Icon(
                Icons.tune_rounded,
                size: 21,
                color: AppColors.primaryText,
              ),
              tooltip: 'Ubah Status',
              onPressed: _isSubmitting
                  ? null
                  : () => _showChangeStatusDialog(doc),
            ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: canValidate
                    ? Row(
                        children: [
                          Expanded(
                            child: CustomButton(
                              text: 'Minta Revisi',
                              icon: Icons.edit_note_rounded,
                              type: ButtonType.warning,
                              isLoading: _isSubmitting,
                              onPressed: _isSubmitting
                                  ? null
                                  : () => _showRequestRevisionDialog(doc),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: CustomButton(
                              text: 'Setujui Dokumen',
                              icon: Icons.check_circle_outline_rounded,
                              type: ButtonType.primary,
                              isLoading: _isSubmitting,
                              onPressed: _isSubmitting
                                  ? null
                                  : () => _approveDocument(doc),
                            ),
                          ),
                        ],
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: const [
                            Icon(
                              Icons.lock_outline_rounded,
                              color: AppColors.textSecondary,
                              size: 16,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Aksi validasi terkunci. Dokumen pada antrean teratas wajib disetujui atau direvisi terlebih dahulu sesuai prinsip FIFO.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Peringatan jika Antrean Terkunci
                if (!canValidate) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.statusMenungguBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.statusMenungguBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Icon(
                          Icons.lock_outline_rounded,
                          color: AppColors.statusMenungguText,
                          size: 18,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Antrean Terkunci (Aturan FIFO)',
                                style: TextStyle(
                                  color: AppColors.statusMenungguText,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Dokumen ini berada pada antrean berikutnya. Sesuai prinsip FIFO, dokumen urutan pertama harus disetujui atau diberi catatan revisi terlebih dahulu.',
                                style: TextStyle(
                                  color: AppColors.statusMenungguText,
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Ringkasan Dokumen & Mahasiswa (Kartu Putih Bersih + Aksen Hijau Lembut)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoftBg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.primarySoftBorder,
                              ),
                            ),
                            child: Text(
                              doc.kategori,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryText,
                              ),
                            ),
                          ),
                          StatusBadge(status: doc.status, isLarge: true),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        doc.judulDokumen,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Divider(height: 1),
                      const SizedBox(height: 12),

                      // Detail Mahasiswa & Pengajuan
                      Wrap(
                        spacing: 18,
                        runSpacing: 8,
                        children: [
                          _MetadataItem(
                            icon: Icons.person_outline_rounded,
                            iconColor: AppColors.primaryText,
                            label:
                                '${student?.namaLengkap ?? "-"} (${student?.username ?? "-"})',
                            isBold: true,
                          ),
                          _MetadataItem(
                            icon: Icons.school_outlined,
                            iconColor: AppColors.primaryText,
                            label: student?.prodi ?? 'Teknik Informatika',
                          ),
                          _MetadataItem(
                            icon: Icons.schedule_rounded,
                            iconColor: AppColors.textSecondary,
                            label:
                                'Masuk ${DateFormatter.formatFull(doc.createdAt)}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Catatan Revisi Tersimpan
                if (revisions.isNotEmpty) ...[
                  const Text(
                    'Riwayat Catatan Koreksi',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: revisions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final r = revisions[index];
                      return Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.statusMenungguBg,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    r.halamanRevisi != null
                                        ? 'Halaman ${r.halamanRevisi}'
                                        : 'Catatan Umum',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.statusMenungguText,
                                    ),
                                  ),
                                ),
                                Text(
                                  DateFormatter.formatShortDate(r.createdAt),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              r.catatan,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 22),
                ],

                // Area Baca PDF
                Row(
                  children: const [
                    Icon(
                      Icons.article_outlined,
                      size: 18,
                      color: AppColors.primaryText,
                    ),
                    SizedBox(width: 7),
                    Text(
                      'Pratinjau Dokumen PDF',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Gunakan Layar Penuh untuk membaca lebih leluasa atau Beri Catatan per halaman.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                PdfDocumentViewer(
                  title: doc.judulDokumen,
                  fileName: doc.fileName,
                  filePath: doc.filePath,
                  fileBytes: doc.fileBytes,
                  revisions: revisions,
                  isDosen: canValidate,
                  onAddAnnotation: canValidate ? _addAnnotationFromViewer : null,
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetadataItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final bool isBold;

  const _MetadataItem({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: iconColor),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
              color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
