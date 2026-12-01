import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../services/simada_repository.dart';
import '../../widgets/queue_card.dart';
import 'pemeriksaan_dokumen_screen.dart';

class RiwayatValidasiScreen extends StatefulWidget {
  final String dosenId;

  const RiwayatValidasiScreen({super.key, required this.dosenId});

  @override
  State<RiwayatValidasiScreen> createState() => _RiwayatValidasiScreenState();
}

class _RiwayatValidasiScreenState extends State<RiwayatValidasiScreen> {
  final SimadaRepository _repo = SimadaRepository();
  String _searchQuery = '';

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

  Future<void> _openReview(int dokumenId) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PemeriksaanDokumenScreen(dokumenId: dokumenId),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final history = _repo.getValidationHistoryForDosen(widget.dosenId);
    final filtered = history.where((d) {
      final student = _repo.getUserById(d.mahasiswaId);
      final query = _searchQuery.toLowerCase();
      final titleMatch = d.judulDokumen.toLowerCase().contains(query);
      final studentMatch =
          student != null &&
          (student.namaLengkap.toLowerCase().contains(query) ||
              student.username.toLowerCase().contains(query));
      return titleMatch || studentMatch;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Riwayat Validasi Berkas')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Cari nama mahasiswa atau judul berkas...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () => setState(() => _searchQuery = ''),
                          )
                        : null,
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
                const SizedBox(height: 16),

                // List of completed/revised documents
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                Icons.inventory_2_outlined,
                                size: 42,
                                color: AppColors.textTertiary,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Belum Ada Riwayat Validasi',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Dokumen yang telah disetujui atau diminta revisi akan muncul di sini.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final doc = filtered[index];
                            final student = _repo.getUserById(doc.mahasiswaId);
                            return QueueCard(
                              document: doc,
                              studentOrDosen: student,
                              showStudentInfo: true,
                              onTap: () => _openReview(doc.dokumenId),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
