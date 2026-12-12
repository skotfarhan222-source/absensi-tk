
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_service.dart';
import '../config/api_config.dart';

class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  final ApiService api = ApiService();
  final ImagePicker picker = ImagePicker();

  final TextEditingController title = TextEditingController();
  final TextEditingController description = TextEditingController();

  List<Map<String, dynamic>> rows = [];
  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> teachers = [];

  int? classId;
  int? teacherId;

  DateTime selectedDate = DateTime.now();

  XFile? selectedImage;
  Uint8List? selectedImageBytes;

  bool loading = true;
  bool saving = false;
  bool isAdmin = false;

  String? error;

  static const Color primaryBlue = Color(0xFF3478C8);
  static const Color darkBlue = Color(0xFF205493);
  static const Color backgroundColor = Color(0xFFF5F7FB);

  String get formattedDate {
    final year = selectedDate.year.toString();
    final month = selectedDate.month.toString().padLeft(2, '0');
    final day = selectedDate.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  String get displayDate {
    return '${selectedDate.day.toString().padLeft(2, '0')}/'
        '${selectedDate.month.toString().padLeft(2, '0')}/'
        '${selectedDate.year}';
  }

  int? parseId(dynamic value) {
    if (value == null) return null;
    return int.tryParse(value.toString());
  }

  List<Map<String, dynamic>> get classOptions {
    final Map<int, String> result = {};

    for (final student in students) {
      final id = parseId(student['id_kelas']);

      if (id != null) {
        result[id] =
            student['nama_kelas']?.toString() ?? 'Kelas $id';
      }
    }

    return result.entries.map((entry) {
      return {
        'id_kelas': entry.key,
        'nama_kelas': entry.value,
      };
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final user = await api.getStoredUser();

      isAdmin = user['role']?.toString().toLowerCase() == 'admin';

      final studentResult =
          await api.request('api/siswa/index.php');

      if (studentResult['success'] != true) {
        throw Exception(
          studentResult['message'] ?? 'Gagal mengambil data siswa',
        );
      }

      students = List<Map<String, dynamic>>.from(
        studentResult['data'] ?? [],
      );

      if (isAdmin) {
        final teacherResult =
            await api.request('api/guru/index.php');

        if (teacherResult['success'] != true) {
          throw Exception(
            teacherResult['message'] ?? 'Gagal mengambil data guru',
          );
        }

        teachers = List<Map<String, dynamic>>.from(
          teacherResult['data'] ?? [],
        );
      } else {
        teachers = [];
      }

      final activityResult =
          await api.request('api/kegiatan/index.php');

      if (activityResult['success'] != true) {
        throw Exception(
          activityResult['message'] ??
              'Gagal mengambil riwayat kegiatan',
        );
      }

      rows = List<Map<String, dynamic>>.from(
        activityResult['data'] ?? [],
      );

      final availableClasses = classOptions;

      if (availableClasses.isNotEmpty) {
        final exists = availableClasses.any(
          (item) => parseId(item['id_kelas']) == classId,
        );

        if (!exists) {
          classId = parseId(
            availableClasses.first['id_kelas'],
          );
        }
      } else {
        classId = null;
      }

      if (isAdmin && teachers.isNotEmpty) {
        final exists = teachers.any(
          (item) => parseId(item['id_guru']) == teacherId,
        );

        if (!exists) {
          teacherId = parseId(teachers.first['id_guru']);
        }
      } else {
        teacherId = null;
      }
    } catch (e) {
      if (!mounted) return;

      error = e.toString().replaceFirst('Exception: ', '');
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> chooseDate() async {
    final result = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal kegiatan',
    );

    if (result != null && mounted) {
      setState(() {
        selectedDate = result;
      });
    }
  }

  Future<void> chooseImage() async {
    try {
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        selectedImage = image;
        selectedImageBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      showMessage('Gagal memilih foto: $e');
    }
  }

  void removeImage() {
    setState(() {
      selectedImage = null;
      selectedImageBytes = null;
    });
  }

  Future<void> save() async {
    if (saving) return;

    if (classId == null) {
      showMessage(
        'Kelas belum tersedia. Periksa penugasan kelas guru.',
      );
      return;
    }

    if (isAdmin && teacherId == null) {
      showMessage('Silakan pilih guru terlebih dahulu.');
      return;
    }

    if (title.text.trim().isEmpty) {
      showMessage('Judul kegiatan wajib diisi.');
      return;
    }

    if (description.text.trim().isEmpty) {
      showMessage('Deskripsi kegiatan wajib diisi.');
      return;
    }

    setState(() {
      saving = true;
    });

    try {
      final Map<String, dynamic> body = {
        'id_kelas': classId,
        'judul_kegiatan': title.text.trim(),
        'deskripsi': description.text.trim(),
        'tanggal': formattedDate,
      };

      if (isAdmin) {
        body['id_guru'] = teacherId;
      }

      final result = await api.request(
        'api/kegiatan/index.php',
        method: 'POST',
        body: body,
      );

      if (result['success'] != true) {
        throw Exception(
          result['message'] ?? 'Gagal menyimpan kegiatan',
        );
      }

      final activityId = parseId(result['id_kegiatan']);

      String message = 'Kegiatan berhasil disimpan.';

      if (selectedImage != null &&
          selectedImageBytes != null &&
          activityId != null) {
        final uploadResult = await api.uploadFile(
          path: 'api/kegiatan/upload.php',
          fileField: 'foto',
          fileBytes: selectedImageBytes!,
          fileName: selectedImage!.name,
          fields: {
            'id_kegiatan': activityId.toString(),
            'deskripsi': 'Dokumentasi ${title.text.trim()}',
          },
        );

        if (uploadResult['success'] == true) {
          message = 'Kegiatan dan foto berhasil disimpan.';
        } else {
          message =
              'Kegiatan tersimpan, tetapi foto gagal diunggah: '
              '${uploadResult['message'] ?? 'Kesalahan upload'}';
        }
      } else if (selectedImage != null && activityId == null) {
        message =
            'Kegiatan tersimpan, tetapi ID kegiatan tidak diterima. '
            'Foto belum diunggah.';
      }

      if (!mounted) return;

      title.clear();
      description.clear();

      selectedImage = null;
      selectedImageBytes = null;

      await load();

      if (!mounted) return;

      showMessage(message);
    } catch (e) {
      if (mounted) {
        showMessage(
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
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

  Widget buildHeaderCard() {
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
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.menu_book_outlined,
              color: Colors.white,
              size: 29,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kegiatan Harian',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Catat aktivitas pembelajaran dan dokumentasi siswa.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSectionTitle(
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: primaryBlue.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: primaryBlue,
            size: 21,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF243247),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  InputDecoration inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: primaryBlue),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: primaryBlue,
          width: 1.5,
        ),
      ),
    );
  }

  Widget buildDatePicker() {
    return InkWell(
      onTap: saving ? null : chooseDate,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              color: primaryBlue,
              size: 25,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tanggal Kegiatan',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayDate,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.edit_calendar_outlined,
              color: primaryBlue,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildSectionTitle(
            'Tambah Laporan',
            'Lengkapi informasi kegiatan pembelajaran.',
            Icons.add_circle_outline,
          ),
          const SizedBox(height: 20),

          DropdownButtonFormField<int>(
            initialValue: classId,
            isExpanded: true,
            decoration: inputDecoration(
              label: 'Kelas',
              icon: Icons.class_outlined,
            ),
            hint: const Text('Pilih kelas'),
            items: classOptions.map((item) {
              return DropdownMenuItem<int>(
                value: item['id_kelas'] as int,
                child: Text(item['nama_kelas'].toString()),
              );
            }).toList(),
            onChanged: saving
                ? null
                : (value) {
                    setState(() {
                      classId = value;
                    });
                  },
          ),

          if (isAdmin) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: teacherId,
              isExpanded: true,
              decoration: inputDecoration(
                label: 'Guru Penanggung Jawab',
                icon: Icons.person_outline,
              ),
              hint: const Text('Pilih guru'),
              items: teachers.map((teacher) {
                final id = parseId(teacher['id_guru']);

                if (id == null) return null;

                return DropdownMenuItem<int>(
                  value: id,
                  child: Text(
                    teacher['nama_guru']?.toString() ?? 'Guru',
                  ),
                );
              }).whereType<DropdownMenuItem<int>>().toList(),
              onChanged: saving
                  ? null
                  : (value) {
                      setState(() {
                        teacherId = value;
                      });
                    },
            ),
          ],

          const SizedBox(height: 14),
          buildDatePicker(),

          const SizedBox(height: 14),
          TextField(
            controller: title,
            enabled: !saving,
            textCapitalization: TextCapitalization.sentences,
            decoration: inputDecoration(
              label: 'Judul Kegiatan',
              icon: Icons.edit_note,
              hint: 'Contoh: Belajar Mengenal Warna',
            ),
          ),

          const SizedBox(height: 14),
          TextField(
            controller: description,
            enabled: !saving,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: inputDecoration(
              label: 'Deskripsi Kegiatan',
              icon: Icons.description_outlined,
              hint: 'Tuliskan kegiatan pembelajaran hari ini...',
            ).copyWith(
              alignLabelWithHint: true,
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Dokumentasi Kegiatan',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),

          InkWell(
            onTap: saving ? null : chooseImage,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 19),
              decoration: BoxDecoration(
                color: primaryBlue.withValues(alpha: 0.045),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: primaryBlue.withValues(alpha: 0.30),
                  style: BorderStyle.solid,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.cloud_upload_outlined,
                    color: primaryBlue,
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    selectedImage == null
                        ? 'Pilih Foto Dokumentasi'
                        : 'Ganti Foto Dokumentasi',
                    style: const TextStyle(
                      color: primaryBlue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pilih gambar dari galeri perangkat',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (selectedImageBytes != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: Image.memory(
                selectedImageBytes!,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: saving ? null : removeImage,
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
                label: const Text(
                  'Hapus Foto',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              onPressed: saving ? null : save,
              icon: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                saving ? 'Menyimpan...' : 'Simpan Kegiatan',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildHistoryCard(Map<String, dynamic> row) {
    final documents = row['dokumentasi'] is List
        ? List<Map<String, dynamic>>.from(row['dokumentasi'])
        : <Map<String, dynamic>>[];

    final activityTitle =
        row['judul_kegiatan']?.toString() ?? 'Tanpa judul';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: primaryBlue.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.menu_book_outlined,
                  color: primaryBlue,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activityTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF243247),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 12,
                          color: Colors.black45,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          row['tanggal']?.toString() ?? '-',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),

          Row(
            children: [
              const Icon(
                Icons.class_outlined,
                size: 17,
                color: primaryBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kelas: ${row['nama_kelas'] ?? '-'}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              const Icon(
                Icons.person_outline,
                size: 17,
                color: primaryBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Guru: ${row['nama_guru'] ?? '-'}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          const Text(
            'Deskripsi',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 5),

          Text(
            row['deskripsi']?.toString() ?? '-',
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Colors.black87,
            ),
          ),

          const SizedBox(height: 14),

          if (documents.isNotEmpty) ...[
            const Divider(height: 1),
            const SizedBox(height: 12),
            const Text(
              'Dokumentasi Foto',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),

            ...documents.map((document) {
              final file = document['file']?.toString() ?? '';
              final imageUrl = file.isNotEmpty
                  ? '${ApiConfig.baseUrl}/$file'
                  : '';

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (imageUrl.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          imageUrl,
                          width: double.infinity,
                          height: 200,
                          fit: BoxFit.cover,
                          loadingBuilder: (
                            context,
                            child,
                            progress,
                          ) {
                            if (progress == null) return child;

                            return Container(
                              height: 200,
                              color: Colors.grey.shade100,
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            );
                          },
                          errorBuilder: (
                            context,
                            error,
                            stackTrace,
                          ) {
                            return Container(
                              height: 120,
                              width: double.infinity,
                              color: Colors.grey.shade100,
                              child: const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.broken_image_outlined,
                                      color: Colors.grey,
                                      size: 30,
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Foto tidak dapat ditampilkan',
                                      style: TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      )
                    else
                      const Text(
                        'Lokasi foto tidak tersedia.',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),

                    if ((document['deskripsi'] ?? '')
                        .toString()
                        .isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 7),
                        child: Text(
                          document['deskripsi'].toString(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ] else ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.image_not_supported_outlined,
                  color: Colors.grey,
                  size: 17,
                ),
                const SizedBox(width: 7),
                const Text(
                  'Belum ada dokumentasi foto.',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget buildHistory() {
    if (rows.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.event_note_outlined,
              size: 45,
              color: Colors.grey,
            ),
            SizedBox(height: 10),
            Text(
              'Belum ada riwayat kegiatan.',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: rows.map(buildHistoryCard).toList(),
    );
  }

  Widget buildError() {
    return Center(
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
              error ?? 'Terjadi kesalahan.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: load,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Kegiatan Harian',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loading || saving ? null : load,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: SafeArea(
        child: loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: primaryBlue,
                ),
              )
            : error != null
                ? buildError()
                : ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(16),
                  children: [
                    buildHeaderCard(),
                    const SizedBox(height: 20),

                    buildFormCard(),
                    const SizedBox(height: 25),

                    buildSectionTitle(
                      'Riwayat Kegiatan',
                      '${rows.length} kegiatan tercatat',
                      Icons.history,
                    ),
                    const SizedBox(height: 14),

                    buildHistory(),
                    const SizedBox(height: 12),
                  ],
                ),
      ),
    );
  }
}
