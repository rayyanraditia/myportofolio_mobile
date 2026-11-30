import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_detail_screen.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/utils/form_validators.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Halaman daftar riwayat pendidikan dari endpoint publik
/// `GET /api/v1/education/` (tidak perlu login).
class EducationListScreen extends StatefulWidget {
  const EducationListScreen({super.key});

  @override
  State<EducationListScreen> createState() => _EducationListScreenState();
}

class _EducationListScreenState extends State<EducationListScreen> {
  late Future<List<Education>> _educationsFuture;

  @override
  void initState() {
    super.initState();
    // Future dibuat di initState (bukan di build) agar request HTTP tidak
    // dikirim ulang setiap kali widget dibangun ulang.
    _educationsFuture = context.read<ApiClient>().getEducations();
  }

  /// Mengambil ulang data, dipakai oleh Retry, pull-to-refresh, dan setelah
  /// data berubah (tambah atau hapus).
  Future<void> _reload() async {
    final future = context.read<ApiClient>().getEducations();
    setState(() {
      _educationsFuture = future;
    });
    try {
      await future;
    } catch (_) {
      // Error ditampilkan oleh FutureBuilder.
    }
  }

  /// Membuka form tambah (setelah login) lalu memuat ulang daftar jika
  /// entri baru berhasil disimpan.
  Future<void> _openForm() async {
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const EducationFormPage(popOnSave: true),
      ),
    );
    if (saved ?? false) await _reload();
  }

  /// Membuka detail lalu memuat ulang daftar jika entri dihapus.
  Future<void> _openDetail(Education education) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EducationDetailScreen(education: education),
      ),
    );
    if (deleted ?? false) await _reload();
  }

  String _errorMessage(Object? error) {
    if (error is ApiException) return error.userMessage;
    return 'Tidak dapat terhubung ke server.';
  }

  String _period(Education education) {
    final end = education.isOngoing
        ? 'Sekarang'
        : formatDate(education.endedAt!);
    final start = education.startedAt;
    return '${start == null ? '-' : formatDate(start.toLocal())} - $end';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Achievements: Education'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: FutureBuilder<List<Education>>(
        future: _educationsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 48),
                    const SizedBox(height: 8),
                    Text(
                      'Failed to load education: '
                      '${_errorMessage(snapshot.error)}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final educations = snapshot.data ?? const <Education>[];
          if (educations.isEmpty) {
            // AlwaysScrollableScrollPhysics agar pull-to-refresh tetap bisa
            // dipakai walaupun daftar kosong.
            return RefreshIndicator(
              onRefresh: _reload,
              child: const SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 120),
                  child: Center(child: Text('No education found.')),
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              // Ruang bawah agar item terakhir tidak tertutup tombol Tambah.
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
              itemCount: educations.length,
              itemBuilder: (context, index) {
                final education = educations[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.school),
                    title: Text(
                      education.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${education.category.label} · ${_period(education)}\n'
                      '${education.description}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openDetail(education),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
