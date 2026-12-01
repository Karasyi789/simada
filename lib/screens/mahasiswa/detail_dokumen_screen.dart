import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../services/simada_repository.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/pdf_document_viewer.dart';
import '../../widgets/custom_button.dart';
import 'unggah_revisi_screen.dart';

class DetailDokumenScreen extends StatefulWidget {
  final int dokumenId;

  const DetailDokumenScreen({super.key, required this.dokumenId});

  @override
  State<DetailDokumenScreen> createState() => _DetailDokumenScreenState();
}

class _DetailDokumenScreenState extends State<DetailDokumenScreen> {
  final SimadaRepository _repo = SimadaRepository();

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

  @override
  Widget build(BuildContext context) {
    final doc = _repo.getDocumentById(widget.dokumenId);

    if (doc == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dokumen')),
        body: const Center(
          child: Text('Data dokumen tidak ditemukan.', style: TextStyle(color: AppColors.textSecondary)),
        ),
      );
    }

    final dosen = _repo.getUserById(doc.dosenId);
    final revisions = _repo.getRevisionsForDocument(doc.dokumenId);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Dokumen #${doc.dokumenId}'),
      ),
      bottomNavigationBar: doc.status == AppConstants.statusRevisi
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: CustomButton(
                text: 'Unggah Berkas Perbaikan (Revisi)',
                icon: Icons.upload_file_rounded,
                type: ButtonType.primary,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => UnggahRevisiScreen(document: doc),
                    ),
                  );
                },
              ),
            )
          : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // Kartu Ringkasan Dokumen
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          doc.kategori,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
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
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 12),

                  // Data Pembimbing & Waktu
                  Row(
                    children: [
                      const Icon(Icons.school_outlined, size: 15, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Pemeriksa: ${dosen?.namaLengkap ?? "-"}',
                          style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.schedule_rounded, size: 15, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      Text(
                        'Diajukan: ${DateFormatter.formatFull(doc.createdAt)}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  if (doc.revisionCount > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.edit_note_rounded, size: 15, color: AppColors.statusMenunggu),
                        const SizedBox(width: 8),
                        Text(
                          'Iterasi Perbaikan ke-${doc.revisionCount}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Banner Permintaan Revisi
            if (doc.status == AppConstants.statusRevisi) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Icon(Icons.info_outline_rounded, color: AppColors.statusRevisi, size: 18),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Perlu Perbaikan Dokumen',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF991B1B),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Dosen pembimbing telah memberikan catatan koreksi. Silakan periksa catatan dan unggah berkas PDF perbaikan.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF7F1D1D), height: 1.3),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Daftar Catatan Koreksi
            if (revisions.isNotEmpty) ...[
              const Text(
                'Catatan Koreksi dari Dosen',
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
                  final rev = revisions[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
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
                            if (rev.halamanRevisi != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.statusRevisiBg,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Halaman ${rev.halamanRevisi}',
                                  style: const TextStyle(
                                    color: AppColors.statusRevisiText,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              )
                            else
                              const Text(
                                'Catatan Umum',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            Text(
                              DateFormatter.formatShortDate(rev.createdAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          rev.catatan,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],

            // Pratinjau Dokumen PDF
            const Text(
              'Pratinjau Berkas PDF',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            PdfDocumentViewer(
              title: doc.judulDokumen,
              fileName: doc.fileName,
              filePath: doc.filePath,
              fileBytes: doc.fileBytes,
              revisions: revisions,
              isDosen: false,
            ),
            const SizedBox(height: 32),
          ],
        ),
          ),
        ),
      ),
    );
  }
}
