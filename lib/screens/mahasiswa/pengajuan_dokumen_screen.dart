import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/user_model.dart';
import '../../services/simada_repository.dart';
import '../../widgets/custom_button.dart';

class PengajuanDokumenScreen extends StatefulWidget {
  final UserModel mahasiswa;

  const PengajuanDokumenScreen({
    super.key,
    required this.mahasiswa,
  });

  @override
  State<PengajuanDokumenScreen> createState() => _PengajuanDokumenScreenState();
}

class _PengajuanDokumenScreenState extends State<PengajuanDokumenScreen> {
  final _formKey = GlobalKey<FormState>();
  final _judulController = TextEditingController();
  final SimadaRepository _repo = SimadaRepository();

  String _selectedKategori = AppConstants.kategoriDokumen.first;
  String? _selectedDosenId;
  String? _selectedFilePath;
  String? _selectedFileName;
  Uint8List? _selectedFileBytes;
  double _selectedFileSizeMb = 0.0;
  bool _isPickingFile = false;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    if (_repo.dosenList.isNotEmpty) {
      _selectedDosenId = _repo.dosenList.first.userId;
    }
  }

  @override
  void dispose() {
    _judulController.dispose();
    super.dispose();
  }

  Future<void> _pickPdfFile() async {
    setState(() => _isPickingFile = true);

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (files.isNotEmpty) {
        final file = files.first;
        final bytes = await file.readAsBytes();
        final lengthInBytes =
            file.lengthSync() ?? (await file.length()) ?? bytes.length;
        final sizeMb = lengthInBytes > 0 ? (lengthInBytes / (1024 * 1024)) : 0.0;

        if (sizeMb > 10.0) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ukuran file melebihi batas maksimal 10 MB!'),
                backgroundColor: AppColors.statusRevisi,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return;
        }

        setState(() {
          _selectedFilePath = file.path;
          _selectedFileName = file.name;
          _selectedFileBytes = bytes;
          _selectedFileSizeMb = double.parse(sizeMb.toStringAsFixed(2));
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Berkas PDF dipilih: ${file.name} ($_selectedFileSizeMb MB)',
              ),
              backgroundColor: AppColors.statusProses,
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        if (mounted && _selectedFileName == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pemilihan berkas PDF dibatalkan.'),
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuka berkas: $e'),
            backgroundColor: AppColors.statusRevisi,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingFile = false);
      }
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedDosenId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap pilih Dosen tujuan.'),
          backgroundColor: AppColors.statusRevisi,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_selectedFileName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap pilih berkas PDF yang akan diunggah.'),
          backgroundColor: AppColors.statusRevisi,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isUploading = true);

    Future.delayed(const Duration(milliseconds: 600), () {
      final doc = _repo.submitNewDocument(
        mahasiswaId: widget.mahasiswa.userId,
        dosenId: _selectedDosenId!,
        judulDokumen: _judulController.text.trim(),
        kategori: _selectedKategori,
        fileName: _selectedFileName!,
        filePath: _selectedFilePath,
        fileBytes: _selectedFileBytes,
        fileSizeMb: _selectedFileSizeMb,
      );

      setState(() => _isUploading = false);

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: const [
                Icon(Icons.check_circle_rounded, color: AppColors.statusSelesai, size: 24),
                SizedBox(width: 8),
                Text(
                  'Pengajuan Berhasil',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dokumen "${doc.judulDokumen}" telah berhasil masuk ke antrean FIFO dosen pemeriksa.',
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ID Dokumen: #${doc.dokumenId}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Status: Menunggu Pemeriksaan',
                        style: TextStyle(fontSize: 11.5, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text('Ke Halaman Utama'),
              ),
            ],
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dosenList = _repo.dosenList;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Ajukan Dokumen'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info Singkat FIFO
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoftBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primarySoftBorder),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.info_outline_rounded, color: AppColors.primaryText, size: 18),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Sistem menerapkan antrean otomatis FIFO (First-In, First-Out). Urutan bimbingan ditentukan dari waktu pengajuan.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primaryDark,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Kategori Dokumen
                  const Text(
                    'Kategori Dokumen',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedKategori,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.category_outlined, size: 20, color: AppColors.textSecondary),
                    ),
                    items: AppConstants.kategoriDokumen.map((kategori) {
                      return DropdownMenuItem(
                        value: kategori,
                        child: Text(kategori, style: const TextStyle(fontSize: 13.5)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedKategori = val);
                    },
                  ),
                  const SizedBox(height: 18),

                  // Dosen Tujuan
                  const Text(
                    'Dosen Pembimbing / Pemeriksa',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedDosenId,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.school_outlined, size: 20, color: AppColors.textSecondary),
                    ),
                    items: dosenList.map((dosen) {
                      return DropdownMenuItem(
                        value: dosen.userId,
                        child: Text(
                          '${dosen.namaLengkap} (${dosen.username})',
                          style: const TextStyle(fontSize: 13.5),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() => _selectedDosenId = val);
                    },
                  ),
                  const SizedBox(height: 18),

                  // Judul Dokumen
                  const Text(
                    'Judul / Topik Pengajuan',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _judulController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Masukkan judul lengkap proposal, laporan, atau berkas Anda...',
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Judul pengajuan wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // Berkas PDF
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Berkas Dokumen PDF',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      ),
                      if (_selectedFileName != null)
                        GestureDetector(
                          onTap: _isUploading ? null : _pickPdfFile,
                          child: const Text(
                            'Ganti Berkas',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  InkWell(
                    onTap: _isUploading ? null : _pickPdfFile,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
                      decoration: BoxDecoration(
                        color: _selectedFileName != null ? const Color(0xFFF8FAFC) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedFileName != null ? AppColors.primary : AppColors.border,
                          width: _selectedFileName != null ? 1.4 : 1.0,
                        ),
                      ),
                      child: _isPickingFile
                          ? Column(
                              children: const [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                                SizedBox(height: 10),
                                Text(
                                  'Membuka direktori perangkat...',
                                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                Icon(
                                  _selectedFileName != null
                                      ? Icons.picture_as_pdf_rounded
                                      : Icons.upload_file_rounded,
                                  size: 34,
                                  color: _selectedFileName != null
                                      ? const Color(0xFFDC2626)
                                      : AppColors.primary,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _selectedFileName ?? 'Pilih Berkas PDF dari Perangkat',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: _selectedFileName != null
                                        ? AppColors.textPrimary
                                        : AppColors.primary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _selectedFileName != null
                                      ? 'Ukuran: $_selectedFileSizeMb MB • Siap diajukan'
                                      : 'Maksimal 10 MB (Format PDF)',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: _selectedFileName != null
                                        ? AppColors.statusSelesai
                                        : AppColors.textSecondary,
                                    fontWeight: _selectedFileName != null
                                        ? FontWeight.w500
                                        : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Tombol Kirim Pengajuan
                  CustomButton(
                    text: 'Kirim Pengajuan Dokumen',
                    icon: Icons.send_rounded,
                    isLoading: _isUploading,
                    onPressed: _selectedFileName != null ? _submit : null,
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
