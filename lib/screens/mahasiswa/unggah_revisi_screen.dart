import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../models/document_model.dart';
import '../../services/simada_repository.dart';
import '../../widgets/custom_button.dart';

class UnggahRevisiScreen extends StatefulWidget {
  final DocumentModel document;

  const UnggahRevisiScreen({
    super.key,
    required this.document,
  });

  @override
  State<UnggahRevisiScreen> createState() => _UnggahRevisiScreenState();
}

class _UnggahRevisiScreenState extends State<UnggahRevisiScreen> {
  final _keteranganController = TextEditingController();
  final SimadaRepository _repo = SimadaRepository();

  String? _selectedFilePath;
  String? _selectedFileName;
  Uint8List? _selectedFileBytes;
  double _selectedFileSizeMb = 0.0;
  bool _isPickingFile = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _keteranganController.dispose();
    super.dispose();
  }

  Future<void> _pickRevisedFile() async {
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
                content: Text('Ukuran berkas melebihi batas maksimal 10 MB!'),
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
              content: Text('Berkas revisi dipilih: ${file.name} ($_selectedFileSizeMb MB)'),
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
              content: Text('Pemilihan berkas perbaikan dibatalkan.'),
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
            content: Text('Gagal memilih berkas PDF: $e'),
            backgroundColor: AppColors.statusRevisi,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPickingFile = false);
    }
  }

  void _submitRevision() {
    if (_selectedFileName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih berkas PDF perbaikan terlebih dahulu.'),
          backgroundColor: AppColors.statusRevisi,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    Future.delayed(const Duration(milliseconds: 600), () {
      _repo.submitRevisionDocument(
        dokumenId: widget.document.dokumenId,
        fileName: _selectedFileName!,
        filePath: _selectedFilePath,
        fileBytes: _selectedFileBytes,
        fileSizeMb: _selectedFileSizeMb,
      );

      setState(() => _isSubmitting = false);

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
                Text('Revisi Terkirim', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
            content: const Text(
              'Dokumen perbaikan telah masuk kembali ke antrean pemeriksaan dosen sesuai waktu pengiriman.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text('Selesai'),
              ),
            ],
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Unggah Dokumen Revisi'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info Dokumen Asal
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dokumen yang Direvisi',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.document.judulDokumen,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Berkas sebelumnya: ${widget.document.fileName}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Area Pemilihan File PDF
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pilih Berkas PDF Revisi',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                    if (_selectedFileName != null)
                      GestureDetector(
                        onTap: _isSubmitting ? null : _pickRevisedFile,
                        child: const Text(
                          'Ganti Berkas',
                          style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                InkWell(
                  onTap: _isSubmitting ? null : _pickRevisedFile,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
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
                              SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                              SizedBox(height: 10),
                              Text('Membuka direktori...', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          )
                        : Column(
                            children: [
                              Icon(
                                _selectedFileName != null ? Icons.picture_as_pdf_rounded : Icons.upload_file_rounded,
                                size: 34,
                                color: _selectedFileName != null ? const Color(0xFFDC2626) : AppColors.primary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _selectedFileName ?? 'Ketuk untuk Memilih Berkas Perbaikan (.pdf)',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: _selectedFileName != null ? AppColors.textPrimary : AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selectedFileName != null
                                    ? 'Ukuran: $_selectedFileSizeMb MB • Siap dikirim'
                                    : 'Format PDF (Maksimum 10 MB)',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: _selectedFileName != null ? AppColors.statusSelesai : AppColors.textSecondary,
                                  fontWeight: _selectedFileName != null ? FontWeight.w500 : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),

                // Catatan Perubahan
                const Text(
                  'Catatan Perbaikan (Opsional)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _keteranganController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Jelaskan ringkas poin-poin yang telah diperbaiki sesuai catatan dosen...',
                  ),
                ),
                const SizedBox(height: 32),

                // Tombol Kirim
                CustomButton(
                  text: 'Kirimkan Dokumen Perbaikan',
                  icon: Icons.send_rounded,
                  isLoading: _isSubmitting,
                  onPressed: _selectedFileName != null ? _submitRevision : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
