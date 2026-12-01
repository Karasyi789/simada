import 'package:flutter/material.dart';
import '../models/document_model.dart';
import '../models/user_model.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/date_formatter.dart';
import 'status_badge.dart';

class QueueCard extends StatelessWidget {
  final DocumentModel document;
  final UserModel? studentOrDosen;
  final int? queuePosition;
  final VoidCallback? onTap;
  final Widget? trailingAction;
  final bool showStudentInfo;
  final bool isLocked;

  const QueueCard({
    super.key,
    required this.document,
    this.studentOrDosen,
    this.queuePosition,
    this.onTap,
    this.trailingAction,
    this.showStudentInfo = true,
    this.isLocked = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isHighlighted = document.isSedangDiperiksa && !isLocked;

    // Latar belakang dan border yang tenang & modern
    final Color bgColor = isLocked ? const Color(0xFFFBFCFD) : Colors.white;
    final Color borderColor = isHighlighted
        ? AppColors.primary.withValues(alpha: 0.35)
        : (isLocked ? const Color(0xFFE2E8F0) : const Color(0xFFE2E8F0));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: AppColors.primary.withValues(alpha: 0.05),
        highlightColor: AppColors.primary.withValues(alpha: 0.02),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: isHighlighted ? 1.4 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isLocked ? 0.015 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baris Tag Atas: Nomor Antrean FIFO + Kategori + Status
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (queuePosition != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isLocked
                            ? const Color(0xFFF1F5F9)
                            : (isHighlighted
                                  ? AppColors.primary
                                  : AppColors.primarySoftBg),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Antrean #$queuePosition',
                        style: TextStyle(
                          color: isLocked
                              ? const Color(0xFF64748B)
                              : (isHighlighted
                                    ? Colors.white
                                    : AppColors.primaryText),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      document.kategori,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (isLocked)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFCBD5E1),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 12,
                            color: Color(0xFF64748B),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Terkunci (FIFO)',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    StatusBadge(status: document.status),
                ],
              ),
              const SizedBox(height: 10),

              // Judul Dokumen
              Text(
                document.judulDokumen,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),

              // Identitas Mahasiswa / Dosen
              if (studentOrDosen != null) ...[
                Row(
                  children: [
                    Icon(
                      showStudentInfo
                          ? Icons.person_outline_rounded
                          : Icons.school_outlined,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${studentOrDosen!.namaLengkap} • ${studentOrDosen!.username}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],

              // Waktu Masuk & Berkas PDF
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 13,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Diajukan ${DateFormatter.formatTime(document.createdAt)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text('•', style: TextStyle(color: Color(0xFFCBD5E1))),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.description_outlined,
                    size: 13,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${document.fileSizeMb} MB',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),

              // Catatan Kunci FIFO yang manusiawi
              if (isLocked) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFF1F5F9)),
                  ),
                  child: Row(
                    children: const [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 13,
                        color: Color(0xFF64748B),
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Menunggu pemeriksaan dokumen di urutan sebelumnya selesai.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (trailingAction != null) ...[
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 8),
                trailingAction!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
