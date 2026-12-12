
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  final api = ApiService();
  final searchController = TextEditingController();

  List<Map<String, dynamic>> classes = [];
  List<Map<String, dynamic>> teachers = [];

  bool loading = true;
  String? error;

  static const Color primaryBlue = Color(0xFF3478C8);
  static const Color darkBlue = Color(0xFF205493);
  static const Color backgroundColor = Color(0xFFF5F7FB);

  List<Map<String, dynamic>> get filteredClasses {
    final query = searchController.text.toLowerCase().trim();

    if (query.isEmpty) return classes;

    return classes.where((item) {
      final nama = item['nama_kelas']?.toString().toLowerCase() ?? '';
      final guru = item['nama_guru']?.toString().toLowerCase() ?? '';
      final keterangan =
          item['keterangan']?.toString().toLowerCase() ?? '';

      return nama.contains(query) ||
          guru.contains(query) ||
          keterangan.contains(query);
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
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }

    try {
      final results = await Future.wait([
        api.request('api/kelas/index.php'),
        api.request('api/guru/index.php'),
      ]);

      if (!mounted) return;

      final classResult = results[0];
      final teacherResult = results[1];

      if (classResult['success'] == true) {
        classes = List<Map<String, dynamic>>.from(
          classResult['data'] ?? [],
        );
      } else {
        error = classResult['message'] ?? 'Gagal memuat kelas';
      }

      if (teacherResult['success'] == true) {
        teachers = List<Map<String, dynamic>>.from(
          teacherResult['data'] ?? [],
        );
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

  Future<void> showForm({Map<String, dynamic>? item}) async {
    final editing = item != null;

    final nama = TextEditingController(
      text: item?['nama_kelas']?.toString() ?? '',
    );

    final keterangan = TextEditingController(
      text: item?['keterangan']?.toString() ?? '',
    );

    int idGuru = int.tryParse(
          item?['id_guru']?.toString() ?? '',
        ) ??
        0;

    if (idGuru != 0 &&
        !teachers.any(
          (guru) =>
              int.tryParse(guru['id_guru']?.toString() ?? '') == idGuru,
        )) {
      idGuru = 0;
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
                  const Icon(Icons.class_outlined, color: primaryBlue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      editing ? 'Edit Data Kelas' : 'Tambah Kelas',
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nama,
                        decoration: InputDecoration(
                          labelText: 'Nama Kelas',
                          hintText: 'Contoh: TK-A',
                          prefixIcon: const Icon(Icons.school_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        initialValue: idGuru,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Guru Pengajar',
                          prefixIcon: const Icon(Icons.person_outline),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<int>(
                            value: 0,
                            child: Text('Belum ditentukan'),
                          ),
                          ...teachers.map((guru) {
                            final guruId = int.tryParse(
                                  guru['id_guru']?.toString() ?? '',
                                ) ??
                                0;

                            return DropdownMenuItem<int>(
                              value: guruId,
                              child: Text(
                                guru['nama_guru']?.toString() ?? '-',
                              ),
                            );
                          }).where((element) => element.value != 0),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            idGuru = value ?? 0;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: keterangan,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Keterangan',
                          hintText: 'Keterangan tambahan kelas',
                          prefixIcon: const Icon(
                            Icons.description_outlined,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      if (teachers.isEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Belum ada data guru. Kelas tetap bisa dibuat tanpa guru.',
                          style: TextStyle(
                            color: Colors.orange,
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
                          if (nama.text.trim().isEmpty) {
                            ScaffoldMessenger.of(dialogContext)
                                .showSnackBar(
                              const SnackBar(
                                content: Text('Nama kelas wajib diisi.'),
                              ),
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          try {
                            final result = await api.request(
                              'api/kelas/index.php',
                              method: editing ? 'PUT' : 'POST',
                              body: {
                                if (editing)
                                  'id_kelas': item['id_kelas'],
                                'nama_kelas': nama.text.trim(),
                                'id_guru': idGuru == 0 ? null : idGuru,
                                'keterangan': keterangan.text.trim(),
                              },
                            );

                            if (!mounted || !dialogContext.mounted) {
                              return;
                            }

                            if (result['success'] == true) {
                              Navigator.pop(dialogContext);

                              ScaffoldMessenger.of(this.context)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result['message'] ??
                                        'Data kelas berhasil disimpan',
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
                                        'Gagal menyimpan kelas',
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
                                content: Text('Terjadi kesalahan: $e'),
                              ),
                            );
                          }
                        },
                  label: Text(saving ? 'Menyimpan...' : 'Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    Future.delayed(const Duration(milliseconds: 350), () {
      nama.dispose();
      keterangan.dispose();
    });
  }

  Future<void> deleteClass(Map<String, dynamic> item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Hapus Kelas'),
          content: Text(
            'Apakah kamu yakin ingin menghapus kelas ${item['nama_kelas']}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      final result = await api.request(
        'api/kelas/index.php?id=${item['id_kelas']}',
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
        SnackBar(content: Text('Gagal menghapus kelas: $e')),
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
              Icons.class_outlined,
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
                  'Total Kelas',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${classes.length}',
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
            Icons.school,
            color: Colors.white30,
            size: 45,
          ),
        ],
      ),
    );
  }

  Widget buildClassCard(Map<String, dynamic> item) {
    final namaGuru =
        item['nama_guru']?.toString() ?? 'Belum ditentukan';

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
                Icons.class_outlined,
                color: primaryBlue,
                size: 27,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['nama_kelas']?.toString() ?? '-',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF243247),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 16,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          namaGuru,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.description_outlined,
                        size: 16,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item['keterangan']?.toString().isNotEmpty == true
                              ? item['keterangan'].toString()
                              : '-',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Pilihan kelas',
              onSelected: (value) {
                if (value == 'edit') {
                  showForm(item: item);
                } else if (value == 'delete') {
                  deleteClass(item);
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

  @override
  Widget build(BuildContext context) {
    final displayedClasses = filteredClasses;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Data Kelas',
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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        onPressed: () => showForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kelas'),
      ),
      body: SafeArea(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(color: primaryBlue),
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
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 90),
                    children: [
                      buildStatCard(),
                      const SizedBox(height: 22),
                      const Text(
                        'Daftar Kelas',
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
                          hintText: 'Cari nama kelas atau guru...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: searchController.text.isNotEmpty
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
                      if (displayedClasses.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(30),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.school_outlined,
                                size: 55,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                classes.isEmpty
                                    ? 'Belum ada data kelas'
                                    : 'Kelas tidak ditemukan',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black54,
                                ),
                              ),
                              const SizedBox(height: 5),
                              const Text(
                                'Data kelas akan ditampilkan di sini.',
                                style: TextStyle(
                                  color: Colors.black45,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...displayedClasses.map(buildClassCard),
                    ],
                  ),
                ),
      ),
    );
  }
}
