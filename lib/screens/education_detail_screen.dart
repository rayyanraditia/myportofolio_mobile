import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/utils/form_validators.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:provider/provider.dart';

/// Halaman detail satu riwayat pendidikan yang menampilkan seluruh field.
///
/// Juga menyediakan aksi hapus terautentikasi
/// (`DELETE /api/v1/education/<id>/`). Halaman ditutup dengan hasil `true`
/// jika entri berhasil dihapus, agar daftar memuat ulang datanya.
class EducationDetailScreen extends StatefulWidget {
  const EducationDetailScreen({required this.education, super.key});

  /// Riwayat pendidikan yang ditampilkan.
  final Education education;

  @override
  State<EducationDetailScreen> createState() => _EducationDetailScreenState();
}

class _EducationDetailScreenState extends State<EducationDetailScreen> {
  bool _isDeleting = false;

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus edukasi?'),
        content: Text(
          '"${widget.education.title}" akan dihapus permanen dari server.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _delete() async {
    final id = widget.education.id;
    if (id == null) return;
    if (!await ensureLoggedIn(context)) return;
    if (!mounted || !await _confirmDelete()) return;
    if (!mounted) return;
    final token = context.read<AuthState>().token;
    if (token == null) return;

    setState(() => _isDeleting = true);
    try {
      await context.read<ApiClient>().deleteEducation(id, token: token);
      if (!mounted) return;
      _showSnackBar('Edukasi berhasil dihapus.');
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        await context.read<AuthState>().logout();
        if (!mounted) return;
        _showSnackBar('Sesi berakhir, silakan login kembali.');
        await ensureLoggedIn(context);
      } else {
        _showSnackBar('Gagal menghapus edukasi: ${error.userMessage}');
      }
    } on http.ClientException {
      if (mounted) _showSnackBar('Tidak dapat terhubung ke server.');
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final education = widget.education;
    final colorScheme = Theme.of(context).colorScheme;
    final thumbnail = education.thumbnail ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(education.title),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Hapus',
            onPressed: _isDeleting ? null : _delete,
            icon: _isDeleting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Logo hanya ditampilkan jika URL logo tidak kosong.
            if (thumbnail.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  thumbnail,
                  height: 160,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 160,
                    color: colorScheme.surfaceContainerHighest,
                    alignment: Alignment.center,
                    child: const Text('Logo tidak dapat dimuat'),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              education.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            _DetailRow(
              icon: Icons.school,
              label: 'Jenjang',
              value: education.category.label,
            ),
            _DetailRow(
              icon: Icons.notes,
              label: 'Deskripsi',
              value: education.description,
            ),
            _DetailRow(
              icon: Icons.event,
              label: 'Tanggal Mulai',
              value: education.startedAt == null
                  ? '-'
                  : formatDate(education.startedAt!.toLocal()),
            ),
            _DetailRow(
              icon: Icons.event_available,
              label: 'Tanggal Selesai',
              value: education.isOngoing
                  ? 'Masih berlangsung'
                  : formatDate(education.endedAt!),
            ),
            _DetailRow(
              icon: Icons.link,
              label: 'URL Logo',
              value: thumbnail.isEmpty ? '-' : thumbnail,
              selectable: true,
            ),
            _DetailRow(
              icon: Icons.star_outline,
              label: 'Bintang',
              value: education.starredByNames.isEmpty
                  ? '${education.starCount}'
                  : '${education.starCount} (${education.starredByNames})',
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu baris detail: ikon, label tebal, lalu nilainya.
class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.selectable = false,
  });

  final IconData icon;
  final String label;
  final String value;

  /// Jika `true`, nilai dapat diseleksi dan disalin (misalnya URL).
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                selectable ? SelectableText(value) : Text(value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
