
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class TeachersScreen extends StatefulWidget {
  const TeachersScreen({super.key});

  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends State<TeachersScreen> {
  final ApiService api = ApiService();
  final TextEditingController searchController =
      TextEditingController();

  List<Map<String, dynamic>> teachers = [];

  bool loading = true;
  String? error;
  String searchQuery = '';

  static const Color primaryBlue = Color(0xFF2874D0);
  static const Color darkBlue = Color(0xFF173B78);
  static const Color backgroundColor = Color(0xFFF4F7FC);

  @override
  void initState() {
    super.initState();
    loadTeachers();

    searchController.addListener(() {
      if (mounted) {
        setState(() {
          searchQuery = searchController.text.toLowerCase().trim();
        });
      }
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get filteredTeachers {
    if (searchQuery.isEmpty) return teachers;

    return teachers.where((teacher) {
      final nama =
          teacher['nama_guru']?.toString().toLowerCase() ?? '';
      final email =
          teacher['email']?.toString().toLowerCase() ?? '';
      final noHp =
          teacher['no_hp']?.toString().toLowerCase() ?? '';

      return nama.contains(searchQuery) ||
          email.contains(searchQuery) ||
          noHp.contains(searchQuery);
    }).toList();
  }

  Future<void> loadTeachers() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final result = await api.request('api/guru/index.php');

      if (!mounted) return;

      if (result['success'] == true) {
        final data = result['data'];

        if (data is List) {
          teachers = data
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        } else {
          teachers = [];
          error = 'Format data guru tidak sesuai.';
        }
      } else {
        error = result['message']?.toString() ??
            'Gagal mengambil data guru.';
      }
    } catch (e) {
      if (!mounted) return;

      error = 'Terjadi kesalahan saat mengambil data guru.';
      debugPrint('ERROR LOAD GURU: $e');
    }

    if (!mounted) return;

    setState(() {
      loading = false;
    });
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget buildInput({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    bool enabled = true,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      enabled: enabled,
      obscureText: obscureText,
      keyboardType: keyboardType,
      maxLines: obscureText ? 1 : maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: primaryBlue),
        filled: true,
        fillColor: const Color(0xFFF4F7FC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE1E9F5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: primaryBlue,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Future<void> showForm({
    Map<String, dynamic>? teacher,
  }) async {
    final editing = teacher != null;

    final nama = TextEditingController(
      text: teacher?['nama_guru']?.toString() ?? '',
    );

    final email = TextEditingController(
      text: teacher?['email']?.toString() ?? '',
    );

    final password = TextEditingController();

    final noHp = TextEditingController(
      text: teacher?['no_hp']?.toString() ?? '',
    );

    final alamat = TextEditingController(
      text: teacher?['alamat']?.toString() ?? '',
    );

    bool saving = false;
    bool hidePassword = true;

    try {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              return Dialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE4EEFF),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            editing
                                ? Icons.edit_outlined
                                : Icons.person_add_alt_1,
                            color: primaryBlue,
                            size: 32,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Center(
                        child: Text(
                          editing ? 'Edit Data Guru' : 'Tambah Guru',
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: darkBlue,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      buildInput(
                        label: 'Nama Guru',
                        icon: Icons.person_outline,
                        controller: nama,
                        enabled: !saving,
                      ),
                      const SizedBox(height: 14),

                      buildInput(
                        label: 'Email',
                        icon: Icons.email_outlined,
                        controller: email,
                        enabled: !saving && !editing,
                        keyboardType: TextInputType.emailAddress,
                      ),

                      if (!editing) ...[
                        const SizedBox(height: 14),
                        TextField(
                          controller: password,
                          enabled: !saving,
                          obscureText: hidePassword,
                          decoration: InputDecoration(
                            labelText: 'Password (minimal 8 karakter)',
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              color: primaryBlue,
                            ),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setDialogState(() {
                                  hidePassword = !hidePassword;
                                });
                              },
                              icon: Icon(
                                hidePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF4F7FC),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),

                      buildInput(
                        label: 'Nomor HP',
                        icon: Icons.phone_outlined,
                        controller: noHp,
                        enabled: !saving,
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 14),

                      buildInput(
                        label: 'Alamat',
                        icon: Icons.location_on_outlined,
                        controller: alamat,
                        enabled: !saving,
                        maxLines: 3,
                      ),

                      const SizedBox(height: 22),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () => Navigator.pop(dialogContext),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final namaValue = nama.text.trim();
                                      final emailValue = email.text.trim();

                                      if (namaValue.isEmpty ||
                                          emailValue.isEmpty) {
                                        showMessage(
                                          'Nama dan email wajib diisi.',
                                        );
                                        return;
                                      }

                                      if (!RegExp(
                                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                      ).hasMatch(emailValue)) {
                                        showMessage(
                                          'Format email tidak valid.',
                                        );
                                        return;
                                      }

                                      if (!editing &&
                                          password.text.length < 8) {
                                        showMessage(
                                          'Password minimal 8 karakter.',
                                        );
                                        return;
                                      }

                                      setDialogState(() {
                                        saving = true;
                                      });

                                      try {
                                        final savedToken = await api.token;

                                        if (savedToken == null ||
                                            savedToken.trim().isEmpty) {
                                          setDialogState(() {
                                            saving = false;
                                          });
                                          showMessage(
                                            'Sesi login tidak ditemukan.',
                                          );
                                          return;
                                        }

                                        final result = await api.request(
                                          'api/guru/index.php',
                                          method: editing ? 'PUT' : 'POST',
                                          body: {
                                            if (editing)
                                              'id_guru': teacher['id_guru'],
                                            'nama_guru': namaValue,
                                            if (!editing)
                                              'email': emailValue,
                                            if (!editing)
                                              'password': password.text,
                                            'no_hp': noHp.text.trim(),
                                            'alamat': alamat.text.trim(),
                                          },
                                        );

                                        if (!mounted) return;

                                        if (result['success'] == true) {
                                          Navigator.pop(dialogContext);

                                          showMessage(
                                            result['message']?.toString() ??
                                                'Data guru berhasil disimpan.',
                                          );

                                          await loadTeachers();
                                        } else {
                                          setDialogState(() {
                                            saving = false;
                                          });
                                          showMessage(
                                            result['message']?.toString() ??
                                                'Gagal menyimpan data guru.',
                                          );
                                        }
                                      } catch (e) {
                                        if (!mounted) return;

                                        setDialogState(() {
                                          saving = false;
                                        });

                                        showMessage(
                                          'Terjadi kesalahan saat menyimpan data.',
                                        );
                                        debugPrint('ERROR SIMPAN GURU: $e');
                                      }
                                    },
                              style: FilledButton.styleFrom(
                                backgroundColor: primaryBlue,
                                minimumSize: const Size(0, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              child: saving
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Simpan'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      Future.delayed(const Duration(milliseconds: 350), () {
        nama.dispose();
        email.dispose();
        password.dispose();
        noHp.dispose();
        alamat.dispose();
      });
    }
  }

  Future<void> deleteTeacher(
    Map<String, dynamic> teacher,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Hapus Guru'),
          content: Text(
            'Yakin ingin menghapus ${teacher['nama_guru']}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      final savedToken = await api.token;

      if (savedToken == null || savedToken.trim().isEmpty) {
        showMessage('Sesi login tidak ditemukan.');
        return;
      }

      final id = teacher['id_guru'];

      if (id == null) {
        showMessage('ID guru tidak ditemukan.');
        return;
      }

      final result = await api.request(
        'api/guru/index.php?id=$id',
        method: 'DELETE',
      );

      if (!mounted) return;

      showMessage(
        result['message']?.toString() ??
            'Proses penghapusan selesai.',
      );

      if (result['success'] == true) {
        await loadTeachers();
      }
    } catch (e) {
      if (!mounted) return;
      showMessage('Gagal menghapus data guru.');
      debugPrint('ERROR HAPUS GURU: $e');
    }
  }

  Widget buildSearch() {
    return TextField(
      controller: searchController,
      decoration: InputDecoration(
        hintText: 'Cari nama, email, atau nomor HP...',
        prefixIcon: const Icon(
          Icons.search,
          color: primaryBlue,
        ),
        suffixIcon: searchQuery.isNotEmpty
            ? IconButton(
                onPressed: searchController.clear,
                icon: const Icon(Icons.close),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFFE3EAF4),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xFFE3EAF4),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: primaryBlue,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.people_outline_rounded,
              size: 76,
              color: Color(0xFF9BB7D8),
            ),
            const SizedBox(height: 16),
            Text(
              searchQuery.isNotEmpty
                  ? 'Guru Tidak Ditemukan'
                  : 'Belum Ada Data Guru',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: darkBlue,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              searchQuery.isNotEmpty
                  ? 'Coba gunakan kata pencarian lain.'
                  : 'Silakan tambahkan data guru terlebih dahulu.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            if (searchQuery.isEmpty) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => showForm(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Guru'),
              ),
            ],
          ],
        ),
        ),
      ),
    );
  }

  Widget teacherCard(Map<String, dynamic> teacher) {
    final nama = teacher['nama_guru']?.toString() ?? '-';
    final email = teacher['email']?.toString() ?? '-';
    final noHp = teacher['no_hp']?.toString() ?? '-';
    final alamat = teacher['alamat']?.toString() ?? '-';

    return Card(
      margin: const EdgeInsets.only(bottom: 13),
      elevation: 1,
      color: Colors.white,
      shadowColor: Colors.black.withValues(alpha: 0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: const BorderSide(color: Color(0xFFE6ECF5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 27,
              backgroundColor: const Color(0xFFE4EEFF),
              child: Text(
                nama.isNotEmpty ? nama[0].toUpperCase() : 'G',
                style: const TextStyle(
                  color: primaryBlue,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 13),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nama,
                    style: const TextStyle(
                      color: darkBlue,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  buildInfoRow(Icons.email_outlined, email),
                  const SizedBox(height: 7),
                  buildInfoRow(Icons.phone_outlined, noHp),
                  const SizedBox(height: 7),
                  buildInfoRow(Icons.location_on_outlined, alamat),
                ],
              ),
            ),

            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  showForm(teacher: teacher);
                } else if (value == 'delete') {
                  deleteTeacher(teacher);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined),
                      SizedBox(width: 10),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                      SizedBox(width: 10),
                      Text('Hapus'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 16,
          color: primaryBlue,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedTeachers = filteredTeachers;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Data Guru',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: loading ? null : loadTeachers,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: SafeArea(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: primaryBlue,
                ),
              )
          : error != null && teachers.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off_outlined,
                          size: 65,
                          color: Colors.redAccent,
                        ),
                        const SizedBox(height: 15),
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: loadTeachers,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadTeachers,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFB9DBFF),
                              Color(0xFFE1F0FF),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.people_alt_outlined,
                                size: 34,
                                color: primaryBlue,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Manajemen Guru',
                                    style: TextStyle(
                                      color: darkBlue,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Total ${teachers.length} guru terdaftar',
                                    style: const TextStyle(
                                      color: darkBlue,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      const Text(
                        'Daftar Guru',
                        style: TextStyle(
                          color: darkBlue,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 13),

                      buildSearch(),

                      const SizedBox(height: 17),

                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            error!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),

                      if (displayedTeachers.isEmpty)
                        SizedBox(
                          height: 250,
                          child: buildEmptyState(),
                        )
                      else ...[
                        Text(
                          'Menampilkan ${displayedTeachers.length} guru',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...displayedTeachers.map(teacherCard),
                      ],
                    ],
                  ),
                ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showForm(),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text(
          'Tambah Guru',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
