import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/user_model.dart';
import '../../services/simada_repository.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final SimadaRepository _repo = SimadaRepository();
  String _selectedRoleFilter = 'Semua';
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

  void _showAddUserDialog() {
    final formKey = GlobalKey<FormState>();
    final idController = TextEditingController();
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    String selectedRole = AppConstants.roleMahasiswa;
    String selectedProdi = 'Teknik Informatika';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Tambah Pengguna Baru', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Peran (Role)',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: AppConstants.roleMahasiswa,
                        child: Text('Mahasiswa'),
                      ),
                      DropdownMenuItem(
                        value: AppConstants.roleDosen,
                        child: Text('Dosen'),
                      ),
                      DropdownMenuItem(
                        value: AppConstants.roleAdmin,
                        child: Text('Administrator'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedRole = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: idController,
                    decoration: InputDecoration(
                      labelText: selectedRole == AppConstants.roleMahasiswa
                          ? 'NIM Mahasiswa'
                          : (selectedRole == AppConstants.roleDosen
                                ? 'NIP Dosen'
                                : 'Username Admin'),
                    ),
                    validator: (val) => val == null || val.trim().isEmpty
                        ? 'Wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                    ),
                    validator: (val) => val == null || val.trim().isEmpty
                        ? 'Wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (val) => val == null || !val.contains('@')
                        ? 'Email tidak valid'
                        : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;

                final newUser = UserModel(
                  userId: 'usr_${DateTime.now().millisecondsSinceEpoch % 10000}',
                  username: idController.text.trim(),
                  namaLengkap: nameController.text.trim(),
                  role: selectedRole,
                  createdAt: DateTime.now(),
                  email: emailController.text.trim(),
                  prodi: selectedProdi,
                );

                _repo.addUser(newUser);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Pengguna ${newUser.namaLengkap} berhasil ditambahkan.'),
                    backgroundColor: AppColors.statusSelesai,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteUser(UserModel user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Pengguna', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(
          'Apakah Anda yakin ingin menghapus akun "${user.namaLengkap}" (${user.username})?',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusRevisi),
            onPressed: () {
              _repo.deleteUser(user.userId);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Pengguna ${user.namaLengkap} telah dihapus.'),
                  backgroundColor: AppColors.statusRevisi,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allUsers = _repo.users;
    final filteredUsers = allUsers.where((u) {
      final roleMatch = _selectedRoleFilter == 'Semua' ||
          u.role.toLowerCase() == _selectedRoleFilter.toLowerCase();
      final query = _searchQuery.toLowerCase();
      final queryMatch = u.namaLengkap.toLowerCase().contains(query) ||
          u.username.toLowerCase().contains(query) ||
          (u.email?.toLowerCase().contains(query) ?? false);
      return roleMatch && queryMatch;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Manajemen Pengguna'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: const Icon(Icons.person_add_rounded, size: 20),
        label: const Text('Tambah Akun', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        onPressed: _showAddUserDialog,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          children: [
            // Pencarian
            TextField(
              decoration: InputDecoration(
                hintText: 'Cari nama, NIM, atau NIP...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () => setState(() => _searchQuery = ''),
                      )
                    : null,
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
            const SizedBox(height: 12),

            // Filter Role
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  'Semua',
                  AppConstants.roleMahasiswa,
                  AppConstants.roleDosen,
                  AppConstants.roleAdmin,
                ].map((role) {
                  final isSelected = _selectedRoleFilter.toLowerCase() == role.toLowerCase();
                  String label = role;
                  if (role == AppConstants.roleMahasiswa) label = 'Mahasiswa';
                  if (role == AppConstants.roleDosen) label = 'Dosen';
                  if (role == AppConstants.roleAdmin) label = 'Admin';

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: isSelected,
                      label: Text(label),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected ? Colors.white : AppColors.textPrimary,
                      ),
                      backgroundColor: Colors.white,
                      selectedColor: AppColors.primary,
                      showCheckmark: false,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      onSelected: (val) {
                        setState(() => _selectedRoleFilter = role);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Daftar Pengguna
            Expanded(
              child: ListView.separated(
                itemCount: filteredUsers.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final user = filteredUsers[index];
                  Color roleColor = AppColors.primary;
                  if (user.isDosen) roleColor = AppColors.secondary;
                  if (user.isAdmin) roleColor = AppColors.statusMenunggu;

                  return Container(
                    padding: const EdgeInsets.all(14),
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
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: roleColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            user.isMahasiswa
                                ? Icons.person_outline_rounded
                                : (user.isDosen
                                      ? Icons.school_outlined
                                      : Icons.admin_panel_settings_outlined),
                            color: roleColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.namaLengkap,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${user.idLabel}: ${user.username} • ${user.roleDisplay}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (user.email != null)
                                Text(
                                  user.email!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.primaryLight,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert_rounded, size: 18, color: AppColors.textSecondary),
                          onSelected: (val) {
                            if (val == 'switch') {
                              _repo.setCurrentUser(user);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Beralih sebagai ${user.namaLengkap}'),
                                  backgroundColor: AppColors.statusProses,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            } else if (val == 'delete') {
                              _confirmDeleteUser(user);
                            }
                          },
                          itemBuilder: (ctx) => [
                            const PopupMenuItem(
                              value: 'switch',
                              child: Row(
                                children: [
                                  Icon(Icons.login_rounded, size: 16),
                                  SizedBox(width: 8),
                                  Text('Beralih ke Akun Ini', style: TextStyle(fontSize: 13)),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_outline_rounded, size: 16, color: Colors.red),
                                  SizedBox(width: 8),
                                  Text('Hapus Akun', style: TextStyle(color: Colors.red, fontSize: 13)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
