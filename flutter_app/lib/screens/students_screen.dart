
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class StudentsScreen extends StatefulWidget {
  final bool readOnly;

  const StudentsScreen({super.key, this.readOnly = false});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final api = ApiService();
  final searchController = TextEditingController();

  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> classes = [];

  bool loading = true;
  String? error;

  static const Color primaryBlue = Color(0xFF3478C8);
  static const Color darkBlue = Color(0xFF205493);
  static const Color backgroundColor = Color(0xFFF5F7FB);

  List<Map<String, dynamic>> get filteredStudents {
    final query = searchController.text.toLowerCase().trim();

    if (query.isEmpty) return students;

    return students.where((student) {
      final nama =
          student['nama_siswa']?.toString().toLowerCase() ?? '';
      final nis = student['nis']?.toString().toLowerCase() ?? '';
      final kelas =
          student['nama_kelas']?.toString().toLowerCase() ?? '';

      return nama.contains(query) ||
          nis.contains(query) ||
          kelas.contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final results = await Future.wait([
        api.request('api/siswa/index.php'),
        api.request('api/kelas/index.php'),
      ]);

      if (!mounted) return;

      final studentResult = results[0];
      final classResult = results[1];

      if (studentResult['success'] == true) {
        students = List<Map<String, dynamic>>.from(
          studentResult['data'] ?? [],
        );
      } else {
        error = studentResult['message'] ??
            'Gagal memuat data siswa';
      }

      if (classResult['success'] == true) {
        classes = List<Map<String, dynamic>>.from(
          classResult['data'] ?? [],
        );
      } else {
        classes = [];
      }

      setState(() {
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = 'Terjadi kesalahan saat memuat data: $e';
      });
    }
  }

  Future<void> showForm({Map<String, dynamic>? student}) async {
    final editing = student != null;

    final nis = TextEditingController(
      text: student?['nis']?.toString() ?? '',
    );

    final nama = TextEditingController(
      text: student?['nama_siswa']?.toString() ?? '',
    );

    final tanggalLahir = TextEditingController(
      text: student?['tanggal_lahir']?.toString() ?? '',
    );

    final namaOrangTua = TextEditingController(
      text: student?['nama_orang_tua']?.toString() ?? '',
    );

    final noHp = TextEditingController(
      text: student?['no_hp_orang_tua']?.toString() ?? '',
    );

    String? jenisKelamin =
        student?['jenis_kelamin']?.toString();

    int? idKelas = student == null
        ? null
        : int.tryParse(student['id_kelas']?.toString() ?? '');

    if (idKelas != null &&
        !classes.any(
          (kelas) =>
              int.tryParse(kelas['id_kelas']?.toString() ?? '') ==
              idKelas,
        )) {
      idKelas = null;
    }

    if (jenisKelamin != 'Laki-laki' &&
        jenisKelamin != 'Perempuan') {
      jenisKelamin = null;
    }

    await showDialog(
      context: context,
      builder: (dialogContext) {
        bool saving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Row(
                children: [
                  const Icon(
                    Icons.child_care,
                    color: primaryBlue,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      editing ? 'Edit Data Siswa' : 'Tambah Siswa',
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 430,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      buildInput(
                        controller: nis,
                        label: 'NIS',
                        icon: Icons.badge_outlined,
                        hint: 'Masukkan nomor induk siswa',
                      ),
                      const SizedBox(height: 14),

                      buildInput(
                        controller: nama,
                        label: 'Nama Siswa',
                        icon: Icons.person_outline,
                        hint: 'Masukkan nama lengkap',
                      ),
                      const SizedBox(height: 14),

                      DropdownButtonFormField<String>(
                        initialValue: jenisKelamin,
                        isExpanded: true,
                        decoration: inputDecoration(
                          'Jenis Kelamin',
                          Icons.wc_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Laki-laki',
                            child: Text('Laki-laki'),
                          ),
                          DropdownMenuItem(
                            value: 'Perempuan',
                            child: Text('Perempuan'),
                          ),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            jenisKelamin = value;
                          });
                        },
                      ),
                      const SizedBox(height: 14),

                      DropdownButtonFormField<int>(
                        initialValue: idKelas,
                        isExpanded: true,
                        decoration: inputDecoration(
                          'Kelas',
                          Icons.class_outlined,
                        ),
                        items: classes.map((kelas) {
                          final id = int.tryParse(
                            kelas['id_kelas']?.toString() ?? '',
                          );

                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(
                              kelas['nama_kelas']?.toString() ?? '-',
                            ),
                          );
                        }).where((item) => item.value != null).toList(),
                        onChanged: (value) {
                          setDialogState(() {
                            idKelas = value;
                          });
                        },
                      ),
                      const SizedBox(height: 14),

                      TextField(
                        controller: tanggalLahir,
                        readOnly: true,
                        decoration: inputDecoration(
                          'Tanggal Lahir',
                          Icons.calendar_today_outlined,
                        ).copyWith(
                          hintText: 'Pilih tanggal lahir',
                          suffixIcon: const Icon(
                            Icons.date_range,
                          ),
                        ),
                        onTap: () async {
                          final now = DateTime.now();
                          final existingDate =
                              DateTime.tryParse(tanggalLahir.text);

                          final initialDate = existingDate != null &&
                                  !existingDate.isAfter(now)
                              ? existingDate
                              : DateTime(
                                  now.year - 5,
                                  now.month,
                                  now.day,
                                );

                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: initialDate,
                            firstDate: DateTime(2000),
                            lastDate: now,
                          );

                          if (picked != null) {
                            tanggalLahir.text =
                                '${picked.year}-'
                                '${picked.month.toString().padLeft(2, '0')}-'
                                '${picked.day.toString().padLeft(2, '0')}';

                            setDialogState(() {});
                          }
                        },
                      ),
                      const SizedBox(height: 14),

                      buildInput(
                        controller: namaOrangTua,
                        label: 'Nama Orang Tua',
                        icon: Icons.family_restroom_outlined,
                        hint: 'Masukkan nama orang tua',
                      ),
                      const SizedBox(height: 14),

                      buildInput(
                        controller: noHp,
                        label: 'Nomor HP Orang Tua',
                        icon: Icons.phone_outlined,
                        hint: 'Masukkan nomor HP',
                        keyboardType: TextInputType.phone,
                      ),

                      if (classes.isEmpty) ...[
                        const SizedBox(height: 14),
                        const Text(
                          'Data kelas belum tersedia. Tambahkan kelas terlebih dahulu.',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton.icon(
                  icon: saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  onPressed: saving
                      ? null
                      : () async {
                          if (nis.text.trim().isEmpty ||
                              nama.text.trim().isEmpty ||
                              jenisKelamin == null ||
                              idKelas == null) {
                            ScaffoldMessenger.of(dialogContext)
                                .showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Lengkapi semua data wajib siswa.',
                                ),
                              ),
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final result = await api.request(
                              'api/siswa/index.php',
                              method: editing ? 'PUT' : 'POST',
                              body: {
                                if (editing)
                                  'id_siswa': student['id_siswa'],
                                'nis': nis.text.trim(),
                                'nama_siswa': nama.text.trim(),
                                'jenis_kelamin': jenisKelamin,
                                'tanggal_lahir':
                                    tanggalLahir.text.trim().isEmpty
                                        ? null
                                        : tanggalLahir.text.trim(),
                                'nama_orang_tua':
                                    namaOrangTua.text.trim(),
                                'no_hp_orang_tua': noHp.text.trim(),
                                'id_kelas': idKelas,
                              },
                            );

                            if (!mounted ||
                                !dialogContext.mounted) {
                              return;
                            }

                            if (result['success'] == true) {
                              Navigator.pop(dialogContext);

                              ScaffoldMessenger.of(this.context)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result['message'] ??
                                        'Data siswa berhasil disimpan',
                                  ),
                                ),
                              );

                              await loadData();
                            } else {
                              setDialogState(() {
                                saving = false;
                              });

                              ScaffoldMessenger.of(dialogContext)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result['message'] ??
                                        'Gagal menyimpan data siswa',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (!dialogContext.mounted) return;

                            setDialogState(() {
                              saving = false;
                            });

                            ScaffoldMessenger.of(dialogContext)
                                .showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Terjadi kesalahan: $e',
                                ),
                              ),
                            );
                          }
                        },
                  label: Text(
                    saving ? 'Menyimpan...' : 'Simpan',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    Future.delayed(const Duration(milliseconds: 350), () {
      nis.dispose();
      nama.dispose();
      tanggalLahir.dispose();
      namaOrangTua.dispose();
      noHp.dispose();
    });
  }

  InputDecoration inputDecoration(
    String label,
    IconData icon,
  ) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Widget buildInput({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: inputDecoration(label, icon).copyWith(
        hintText: hint,
      ),
    );
  }

  Future<void> deleteStudent(
    Map<String, dynamic> student,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Hapus Siswa'),
          content: Text(
            'Apakah kamu yakin ingin menghapus ${student['nama_siswa']}?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      final result = await api.request(
        'api/siswa/index.php?id=${student['id_siswa']}',
        method: 'DELETE',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message'] ?? 'Proses penghapusan selesai',
          ),
        ),
      );

      if (result['success'] == true) {
        await loadData();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus siswa: $e'),
        ),
      );
    }
  }

  Widget buildStatCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [primaryBlue, darkBlue],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withValues(alpha: 0.20),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.child_care,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total Siswa',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${students.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.groups,
            color: Colors.white30,
            size: 45,
          ),
        ],
      ),
    );
  }

  Widget buildStudentCard(Map<String, dynamic> student) {
    final nama = student['nama_siswa']?.toString() ?? '-';
    final nis = student['nis']?.toString() ?? '-';
    final kelas = student['nama_kelas']?.toString() ?? '-';
    final gender =
        student['jenis_kelamin']?.toString() ?? '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: primaryBlue.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.child_care,
                color: primaryBlue,
                size: 28,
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
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF243247),
                    ),
                  ),
                  const SizedBox(height: 9),
                  buildInfoRow(Icons.badge_outlined, 'NIS: $nis'),
                  const SizedBox(height: 6),
                  buildInfoRow(
                    Icons.class_outlined,
                    'Kelas: $kelas',
                  ),
                  const SizedBox(height: 6),
                  buildInfoRow(
                    Icons.wc_outlined,
                    'Jenis Kelamin: $gender',
                  ),
                ],
              ),
            ),
            if (!widget.readOnly)
              PopupMenuButton<String>(
              tooltip: 'Pilihan siswa',
              onSelected: (value) {
                if (value == 'edit') {
                  showForm(student: student);
                } else if (value == 'delete') {
                  deleteStudent(student);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 19),
                      SizedBox(width: 9),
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
                        size: 19,
                      ),
                      SizedBox(width: 9),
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
      children: [
        Icon(
          icon,
          size: 16,
          color: Colors.grey,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayedStudents = filteredStudents;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Data Siswa',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loading ? null : loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
          const SizedBox(width: 5),
        ],
      ),
      floatingActionButton: widget.readOnly
          ? null
          : FloatingActionButton.extended(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        onPressed: () {
          if (classes.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Data kelas belum tersedia. Tambahkan kelas terlebih dahulu.',
                ),
              ),
            );
            return;
          }

          showForm();
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah Siswa'),
      ),
      body: SafeArea(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: primaryBlue,
                ),
              )
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 45,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: loadData,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadData,
                  child: ListView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      18,
                      16,
                      90,
                    ),
                    children: [
                      buildStatCard(),
                      const SizedBox(height: 22),
                      const Text(
                        'Daftar Siswa',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF243247),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Cari nama, NIS, atau kelas...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon:
                              searchController.text.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        searchController.clear();
                                        setState(() {});
                                      },
                                      icon: const Icon(Icons.close),
                                    )
                                  : null,
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: Colors.grey.shade200,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (displayedStudents.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(30),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.child_care,
                                size: 55,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                students.isEmpty
                                    ? 'Belum ada data siswa'
                                    : 'Siswa tidak ditemukan',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black54,
                                ),
                              ),
                              const SizedBox(height: 5),
                              const Text(
                                'Data siswa akan ditampilkan di sini.',
                                style: TextStyle(
                                  color: Colors.black45,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...displayedStudents.map(buildStudentCard),
                    ],
                  ),
                ),
      ),
    );
  }
}
