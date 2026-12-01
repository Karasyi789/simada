import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../services/simada_repository.dart';
import '../../widgets/queue_card.dart';
import '../../widgets/custom_button.dart';
import 'pemeriksaan_dokumen_screen.dart';
import 'riwayat_validasi_screen.dart';
import '../auth/login_screen.dart';

class DosenDashboardScreen extends StatefulWidget {
  const DosenDashboardScreen({super.key});

  @override
  State<DosenDashboardScreen> createState() => _DosenDashboardScreenState();
}

class _DosenDashboardScreenState extends State<DosenDashboardScreen> {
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

  void _logout() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Future<void> _openDocumentReview(int dokumenId) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PemeriksaanDokumenScreen(dokumenId: dokumenId),
      ),
    );
    if (mounted) setState(() {});
  }

  void _triggerNextQueue(String dosenId) {
    final currentlyExamining = _repo.getCurrentlyExaminingDoc(dosenId);
    if (currentlyExamining != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Harap selesaikan Dokumen #${currentlyExamining.dokumenId} terlebih dahulu sebelum memanggil antrean berikutnya.',
          ),
          backgroundColor: AppColors.statusMenunggu,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final success = _repo.processNextQueue(dosenId);
    if (success) {
      final currentDoc = _repo.getCurrentlyExaminingDoc(dosenId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Antrean berhasil dipanggil: ${currentDoc?.judulDokumen ?? "Dokumen"}',
          ),
          backgroundColor: AppColors.statusProses,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada mahasiswa dalam antrean menunggu.'),
          backgroundColor: AppColors.statusMenunggu,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _repo.currentUser ?? _repo.dosenList.first;
    final activeQueue = _repo.getActiveQueueForDosen(user.userId);
    final currentlyExamining = _repo.getCurrentlyExaminingDoc(user.userId);
    final nextWaiting = _repo.getNextWaitingDocument(user.userId);
    final validationHistory = _repo.getValidationHistoryForDosen(user.userId);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dashboard Dosen',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              '${user.namaLengkap} • ${user.username}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded, size: 21),
            tooltip: 'Riwayat Validasi',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RiwayatValidasiScreen(dosenId: user.userId),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, size: 21),
            tooltip: 'Keluar',
            onPressed: _logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {});
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ==========================================
              // 1. RINGKASAN METRIK
              // ==========================================
              Row(
                children: [
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Antrean Aktif',
                      count: activeQueue.length,
                      icon: Icons.hourglass_top_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Perlu Ditinjau',
                      count: activeQueue.where((d) => d.isMenunggu).length,
                      icon: Icons.pending_actions_rounded,
                      color: AppColors.statusMenunggu,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Selesai',
                      count: validationHistory.where((d) => d.isSelesai).length,
                      icon: Icons.check_circle_outline_rounded,
                      color: AppColors.statusSelesai,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ==========================================
              // 2. DISPATCHER ANTREAN FIFO
              // ==========================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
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
                      children: const [
                        Icon(
                          Icons.format_list_numbered_rounded,
                          color: AppColors.primary,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Panggilan Antrean Bimbingan',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      currentlyExamining != null
                          ? 'Dokumen #${currentlyExamining.dokumenId} sedang Anda periksa. Selesaikan terlebih dahulu untuk memanggil antrean berikutnya.'
                          : (nextWaiting != null
                              ? 'Antrean teratas siap dipanggil: ${_repo.getUserById(nextWaiting.mahasiswaId)?.namaLengkap} (#${nextWaiting.dokumenId})'
                              : 'Tidak ada dokumen dalam daftar tunggu antrean.'),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    CustomButton(
                      text: currentlyExamining != null
                          ? 'Selesaikan Pemeriksaan Aktif'
                          : 'Panggil Antrean Berikutnya',
                      icon: currentlyExamining != null
                          ? Icons.arrow_forward_rounded
                          : Icons.skip_next_rounded,
                      type: currentlyExamining != null ? ButtonType.outline : ButtonType.primary,
                      onPressed: currentlyExamining != null
                          ? () => _openDocumentReview(currentlyExamining.dokumenId)
                          : (nextWaiting != null ? () => _triggerNextQueue(user.userId) : null),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ==========================================
              // 3. DAFTAR ANTREAN MAHASISWA
              // ==========================================
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Daftar Antrean Mahasiswa',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${activeQueue.length} Pengajuan',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (activeQueue.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.done_all_rounded,
                        size: 38,
                        color: AppColors.statusSelesai,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Semua Antrean Telah Selesai',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Tidak ada dokumen mahasiswa yang menunggu pemeriksaan saat ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: activeQueue.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final doc = activeQueue[index];
                    final student = _repo.getUserById(doc.mahasiswaId);
                    final isLocked = _repo.isQueueItemLocked(activeQueue, index);

                    return QueueCard(
                      document: doc,
                      studentOrDosen: student,
                      queuePosition: index + 1,
                      showStudentInfo: true,
                      isLocked: isLocked,
                      trailingAction: SizedBox(
                        width: double.infinity,
                        child: CustomButton(
                          text: doc.isSedangDiperiksa
                              ? 'Lanjutkan Pemeriksaan'
                              : (isLocked ? 'Terkunci (Urutan FIFO)' : 'Buka Dokumen'),
                          icon: doc.isSedangDiperiksa
                              ? Icons.visibility_outlined
                              : (isLocked ? Icons.lock_outline : Icons.file_open_outlined),
                          type: doc.isSedangDiperiksa
                              ? ButtonType.primary
                              : (isLocked ? ButtonType.secondary : ButtonType.outline),
                          onPressed: isLocked
                              ? () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Dokumen terkunci. Mohon selesaikan dokumen urutan pertama terlebih dahulu.',
                                      ),
                                      backgroundColor: AppColors.statusMenunggu,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              : () => _openDocumentReview(doc.dokumenId),
                        ),
                      ),
                      onTap: () {
                        if (isLocked) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Dokumen terkunci. Mohon selesaikan dokumen urutan pertama terlebih dahulu.',
                              ),
                              backgroundColor: AppColors.statusMenunggu,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        } else {
                          _openDocumentReview(doc.dokumenId);
                        }
                      },
                    );
                  },
                ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required int count,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 10),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
