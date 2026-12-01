import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../services/simada_repository.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/custom_button.dart';

class LaporanAktivitasScreen extends StatefulWidget {
  const LaporanAktivitasScreen({super.key});

  @override
  State<LaporanAktivitasScreen> createState() => _LaporanAktivitasScreenState();
}

class _LaporanAktivitasScreenState extends State<LaporanAktivitasScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final SimadaRepository _repo = SimadaRepository();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _repo.addListener(_onRepoChange);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _repo.removeListener(_onRepoChange);
    super.dispose();
  }

  void _onRepoChange() {
    if (mounted) setState(() {});
  }

  void _simulateExport(String format) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              format == 'Excel'
                  ? Icons.table_chart_rounded
                  : Icons.picture_as_pdf_rounded,
              color: format == 'Excel' ? AppColors.statusSelesai : const Color(0xFFDC2626),
              size: 22,
            ),
            const SizedBox(width: 8),
            Text('Ekspor Laporan $format', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rekapitulasi berkas bimbingan akademik (${_repo.documents.length} dokumen) siap diunduh.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'REKAP_SIMADA_${DateTime.now().year}_${format.toLowerCase()}.${format == "Excel" ? "xlsx" : "pdf"}',
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: AppColors.textPrimary),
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
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Laporan $format berhasil diunduh.'),
                  backgroundColor: AppColors.statusSelesai,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Unduh Berkas'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final docs = _repo.documents;
    final logs = _repo.activityLogs;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Laporan & Log Sistem'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          tabs: const [
            Tab(text: 'Rekapitulasi Berkas'),
            Tab(text: 'Log Audit'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: Rekapitulasi Berkas
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tombol Aksi Ekspor
                Row(
                  children: [
                    Expanded(
                      child: CustomButton(
                        text: 'Ekspor Excel',
                        icon: Icons.table_chart_outlined,
                        type: ButtonType.secondary,
                        onPressed: () => _simulateExport('Excel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CustomButton(
                        text: 'Cetak PDF',
                        icon: Icons.picture_as_pdf_outlined,
                        type: ButtonType.primary,
                        onPressed: () => _simulateExport('PDF'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Data Pengajuan Dokumen (${docs.length} entri):',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),

                // Tabel Rekapitulasi
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SingleChildScrollView(
                        child: DataTable(
                          columnSpacing: 20,
                          headingRowColor: WidgetStateProperty.all(
                            const Color(0xFFF8FAFC),
                          ),
                          columns: const [
                            DataColumn(label: Text('ID', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                            DataColumn(label: Text('Mahasiswa (NIM)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                            DataColumn(label: Text('Kategori', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                            DataColumn(label: Text('Dosen Pemeriksa', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                            DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                            DataColumn(label: Text('Waktu Masuk', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
                          ],
                          rows: docs.map((doc) {
                            final mhs = _repo.getUserById(doc.mahasiswaId);
                            final dsn = _repo.getUserById(doc.dosenId);
                            return DataRow(
                              cells: [
                                DataCell(Text('#${doc.dokumenId}', style: const TextStyle(fontSize: 12))),
                                DataCell(Text('${mhs?.namaLengkap ?? "-"} (${mhs?.username ?? "-"})', style: const TextStyle(fontSize: 12))),
                                DataCell(Text(doc.kategori, style: const TextStyle(fontSize: 12))),
                                DataCell(Text(dsn?.namaLengkap ?? "-", style: const TextStyle(fontSize: 12))),
                                DataCell(StatusBadge(status: doc.status)),
                                DataCell(Text(DateFormatter.formatFull(doc.createdAt), style: const TextStyle(fontSize: 12))),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // TAB 2: Log Audit
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Riwayat Aktivitas Sistem',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${logs.length} Log',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListView.separated(
                      itemCount: logs.length,
                      separatorBuilder: (_, _) => const Divider(color: Color(0xFF1E293B), height: 10),
                      itemBuilder: (context, index) {
                        final logText = logs[index];
                        return Text(
                          logText,
                          style: const TextStyle(
                            color: Color(0xFF38BDF8),
                            fontFamily: 'Courier',
                            fontSize: 11.5,
                            height: 1.4,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
