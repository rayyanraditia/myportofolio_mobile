import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/utils/form_validators.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Halaman formulir untuk menambahkan riwayat pendidikan (Edukasi).
///
/// Field-nya mengikuti `EducationSerializer` di proyek Django. Halaman ini
/// bersifat [StatefulWidget] karena menyimpan isian, tanggal yang dipilih,
/// dan status "Masih berlangsung" yang berubah selama pengguna mengisi form.
/// Setelah lolos validasi, data dikirim ke `POST /api/v1/education/` dengan
/// token dari [AuthState], lalu ringkasan entri yang tersimpan ditampilkan.
class EducationFormPage extends StatefulWidget {
  const EducationFormPage({super.key, this.popOnSave = false});

  /// Jika `true` (form dibuka dari [EducationListScreen]), halaman ditutup
  /// dengan hasil `true` setelah tersimpan agar daftar dimuat ulang. Jika
  /// `false`, form diganti dengan [EducationListScreen] yang memuat data baru.
  final bool popOnSave;

  @override
  State<EducationFormPage> createState() => _EducationFormPageState();
}

class _EducationFormPageState extends State<EducationFormPage> {
  /// Kunci untuk mengakses [FormState]: validasi dan reset seluruh field.
  final _formKey = GlobalKey<FormState>();

  final _institutionController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _logoUrlController = TextEditingController();

  /// Menampilkan tanggal selesai terpilih (field tanggal bersifat read-only).
  final _endDateController = TextEditingController();

  EducationLevel _level = EducationLevel.university; // default seperti Django
  DateTime? _endedAt;
  bool _isOngoing = false;

  /// Validasi otomatis baru diaktifkan setelah percobaan simpan pertama,
  /// sehingga pengguna tidak langsung melihat pesan error saat form kosong.
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  /// `true` selama request POST berjalan, untuk mencegah kiriman ganda.
  bool _isSubmitting = false;

  static final DateTime _lastDate = DateTime(2100);

  /// Tanggal mulai yang akan dicatat server, yaitu hari ini. Django mengisi
  /// `started_at` secara otomatis (`auto_now_add`) saat entri dibuat.
  DateTime get _today => DateUtils.dateOnly(DateTime.now());

  @override
  void dispose() {
    _institutionController.dispose();
    _descriptionController.dispose();
    _logoUrlController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  /// Membuka [showDatePicker] untuk memilih tanggal selesai.
  ///
  /// Tanggal paling awal yang dapat dipilih adalah hari ini, karena server
  /// mencatat tanggal mulai sebagai tanggal entri dibuat. Validator tetap
  /// memeriksa urutan tanggal sebagai pengaman tambahan.
  Future<void> _pickEndDate() async {
    final firstDate = _today;
    final ended = _endedAt;
    var initialDate = ended == null
        ? firstDate
        : DateTime(ended.year, ended.month, ended.day);
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: _lastDate,
      helpText: 'Pilih tanggal selesai',
    );
    if (picked == null) return;
    setState(() {
      // Disimpan sebagai tengah malam UTC agar tanggal yang terkirim ke
      // Django (USE_TZ=True) tidak bergeser karena zona waktu perangkat.
      _endedAt = DateTime.utc(picked.year, picked.month, picked.day);
      _endDateController.text = formatDate(picked);
    });
  }

  void _onOngoingChanged(bool value) {
    setState(() {
      _isOngoing = value;
      if (value) {
        // Pendidikan yang masih berlangsung tidak memiliki tanggal selesai,
        // sama seperti ended_at = null pada model Django.
        _endedAt = null;
        _endDateController.clear();
      }
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Dipanggil saat tombol Simpan ditekan.
  Future<void> _submit() async {
    // Tutup papan ketik agar pesan error atau dialog terlihat utuh.
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() {
        _autovalidateMode = AutovalidateMode.onUserInteraction;
      });
      return;
    }

    // Pastikan pengguna sudah login; jika belum, buka LoginScreen.
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;
    final token = context.read<AuthState>().token;
    if (token == null) return;

    final logoUrl = _logoUrlController.text.trim();
    final education = Education(
      title: _institutionController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _level,
      thumbnail: logoUrl.isEmpty ? null : logoUrl,
      endedAt: _isOngoing ? null : _endedAt,
    );

    setState(() => _isSubmitting = true);
    try {
      final created = await context.read<ApiClient>().createEducation(
        education,
        token: token,
      );
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showCreatedDialog(created);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        // Token sudah tidak berlaku: hapus sesi lalu minta login ulang.
        await context.read<AuthState>().logout();
        if (!mounted) return;
        _showSnackBar(
          'Sesi berakhir, silakan login kembali lalu simpan ulang.',
        );
        await ensureLoggedIn(context);
      } else {
        _showSnackBar('Gagal menyimpan edukasi: ${error.userMessage}');
      }
    } on http.ClientException {
      if (mounted) _showSnackBar('Tidak dapat terhubung ke server.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Menampilkan ringkasan entri yang tersimpan (respons 201 dari server),
  /// lalu kembali ke daftar edukasi agar entri baru langsung terlihat.
  void _showCreatedDialog(Education education) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edukasi berhasil ditambahkan!'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _SummaryRow('Nama Institusi', education.title),
              _SummaryRow('Deskripsi', education.description),
              _SummaryRow('Jenjang', education.category.label),
              _SummaryRow('URL Logo', education.thumbnail ?? '-'),
              _SummaryRow(
                'Tanggal Mulai',
                education.startedAt == null
                    ? '-'
                    : formatDate(education.startedAt!.toLocal()),
              ),
              _SummaryRow(
                'Tanggal Selesai',
                education.isOngoing
                    ? 'Masih berlangsung'
                    : formatDate(education.endedAt!),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _goToList();
            },
            child: const Text('Lihat Daftar'),
          ),
        ],
      ),
    );
  }

  /// Kembali ke daftar edukasi yang dimuat ulang dari server.
  void _goToList() {
    if (widget.popOnSave) {
      Navigator.pop(context, true);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const EducationListScreen()),
      );
    }
  }

  /// Dekorasi seragam untuk semua field agar tampilan form konsisten.
  InputDecoration _decoration(
    String label, {
    String? hint,
    IconData? icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Add Education Form',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        // Warna primer tema yang sama dengan AppBar halaman utama.
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      body: Form(
        key: _formKey,
        autovalidateMode: _autovalidateMode,
        // SingleChildScrollView membuat seluruh field dan tombol Simpan tetap
        // dapat dijangkau pada layar sempit atau saat papan ketik tampil.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Lengkapi riwayat pendidikanmu. Kolom bertanda * wajib diisi. '
                'Tanggal mulai dicatat otomatis oleh server saat data '
                'disimpan.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16.0),

              // === Nama Institusi (title, max_length=255) ===
              TextFormField(
                controller: _institutionController,
                maxLength: maxTitleLength,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _decoration(
                  'Nama Institusi *',
                  hint: 'Contoh: Universitas Indonesia',
                  icon: Icons.account_balance,
                ),
                validator: (value) => validateRequiredWithMaxLength(
                  value,
                  'Nama institusi',
                  maxTitleLength,
                ),
              ),
              const SizedBox(height: 8.0),

              // === Deskripsi (description) ===
              TextFormField(
                controller: _descriptionController,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: _decoration(
                  'Deskripsi Pendidikan *',
                  hint: 'Contoh: S1 Ilmu Komputer, fokus pada AI',
                  icon: Icons.notes,
                ),
                validator: (value) =>
                    validateRequired(value, 'Deskripsi pendidikan'),
              ),
              const SizedBox(height: 16.0),

              // === Jenjang (category dengan pilihan tetap) ===
              DropdownButtonFormField<EducationLevel>(
                initialValue: _level,
                // isExpanded membuat teks pilihan menyesuaikan lebar field
                // sehingga tidak overflow di layar sempit.
                isExpanded: true,
                decoration: _decoration(
                  'Jenjang Pendidikan *',
                  icon: Icons.school,
                ),
                items: EducationLevel.values
                    .map(
                      (level) => DropdownMenuItem(
                        value: level,
                        child: Text(level.label),
                      ),
                    )
                    .toList(),
                onChanged: (level) {
                  if (level != null) setState(() => _level = level);
                },
              ),
              const SizedBox(height: 16.0),

              // === URL Logo (thumbnail, opsional) ===
              TextFormField(
                controller: _logoUrlController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                decoration: _decoration(
                  'URL Logo Institusi (opsional)',
                  hint: 'https://example.com/logo.png',
                  icon: Icons.link,
                ),
                validator: validateOptionalUrl,
              ),
              const SizedBox(height: 16.0),

              // === Status "Masih berlangsung" (ended_at = null) ===
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Masih berlangsung'),
                subtitle: const Text('Tanggal selesai tidak perlu diisi'),
                value: _isOngoing,
                onChanged: _onOngoingChanged,
              ),
              const SizedBox(height: 8.0),

              // === Tanggal Selesai (ended_at) ===
              TextFormField(
                controller: _endDateController,
                readOnly: true,
                enabled: !_isOngoing,
                onTap: _pickEndDate,
                decoration: _decoration(
                  'Tanggal Selesai${_isOngoing ? '' : ' *'}',
                  hint: _isOngoing ? 'Masih berlangsung' : 'Pilih tanggal',
                  icon: Icons.event_available,
                  suffixIcon: const Icon(Icons.calendar_month),
                ),
                validator: (_) => validateEndDate(
                  _endedAt,
                  startedAt: DateTime.utc(
                    _today.year,
                    _today.month,
                    _today.day,
                  ),
                  isOngoing: _isOngoing,
                ),
              ),
              const SizedBox(height: 24.0),

              // === Tombol Simpan ===
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14.0),
                ),
                onPressed: _isSubmitting ? null : _submit,
                icon: _isSubmitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu baris ringkasan pada dialog: label tebal diikuti nilainya.
class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
