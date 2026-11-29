import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/utils/formatters.dart';
import 'package:myportofolio_mobile/utils/validators.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/form_widgets.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Aksi lanjutan yang dipilih pengguna di dialog sukses.
enum _AfterSave { addAnother, viewList }

/// Formulir Tambah/Edit Pengalaman yang terhubung ke `/api/v1/experience/`.
///
/// Field mengikuti `ExperienceSerializer` di repositori Django
/// `myportofolio`: `title`, `category`, `description`, `thumbnail`, dan
/// `ended_at` (kosong berarti masih berlangsung). `started_at` tidak
/// ditampilkan karena diisi otomatis oleh server (`auto_now_add=True`).
///
/// Jika [initial] diisi, formulir berjalan dalam mode edit dan mengirim
/// `PATCH`; jika tidak, formulir mengirim `POST`.
class ExperienceFormPage extends StatefulWidget {
  const ExperienceFormPage({
    this.initial,
    this.openedFromList = false,
    super.key,
  });

  /// Pengalaman yang sedang diedit, atau `null` untuk menambah baru.
  final Experience? initial;

  /// `true` jika dibuka dengan `push` dari daftar/detail, sehingga setelah
  /// berhasil cukup `pop(true)` dan daftar memuat ulang datanya sendiri.
  final bool openedFromList;

  @override
  State<ExperienceFormPage> createState() => _ExperienceFormPageState();
}

class _ExperienceFormPageState extends State<ExperienceFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _endController = TextEditingController();

  late String _title;
  late String _category;
  late String _description;
  late String _thumbnail;
  DateTime? _endedAt;
  late bool _isOngoing;
  bool _isSubmitting = false;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _title = initial?.title ?? '';
    _category = initial?.category ?? 'full-time'; // default di model
    _description = initial?.description ?? '';
    _thumbnail = initial?.thumbnail ?? '';
    _endedAt = initial?.endedAt?.toLocal();
    _isOngoing = initial != null && initial.endedAt == null;
    if (_endedAt != null) _endController.text = formatDate(_endedAt!);
  }

  @override
  void dispose() {
    _endController.dispose();
    super.dispose();
  }

  /// Membuka [showDatePicker] untuk memilih tanggal selesai.
  Future<void> _pickEndDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _endedAt ?? now,
      firstDate: DateTime(1990),
      lastDate: now,
    );
    if (picked == null) return;

    setState(() {
      _endedAt = picked;
      _endController.text = formatDate(picked);
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Mengosongkan formulir untuk entri berikutnya. `initialValue` field
  /// teks diambil dari [ExperienceFormPage.initial] (bukan state), sehingga
  /// `reset()` benar-benar mengosongkan isian, bukan kembali ke nilai yang
  /// baru disimpan.
  void _resetForm() {
    _formKey.currentState!.reset();
    setState(() {
      _category = 'full-time';
      _endedAt = null;
      _isOngoing = false;
      _endController.clear();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;

    final apiClient = context.read<ApiClient>();
    final auth = context.read<AuthState>();
    final experience = Experience(
      id: widget.initial?.id,
      title: _title,
      category: _category,
      description: _description,
      thumbnail: _thumbnail,
      endedAt: _isOngoing ? null : _endedAt,
    );

    setState(() => _isSubmitting = true);
    try {
      final saved = _isEdit
          ? await apiClient.updateExperience(experience, token: auth.token!)
          : await apiClient.createExperience(experience, token: auth.token!);
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      final next = await showSummaryDialog<_AfterSave>(
        context,
        title: _isEdit
            ? 'Pengalaman berhasil diperbarui!'
            : 'Pengalaman berhasil ditambahkan!',
        entries: {
          'Judul Pengalaman': saved.title,
          'Kategori': saved.categoryLabel,
          'Deskripsi': saved.description,
          'URL Thumbnail / Logo': saved.thumbnail.isEmpty
              ? '-'
              : saved.thumbnail,
          'Tanggal Selesai': saved.endedAt == null
              ? 'Masih berlangsung'
              : formatDate(saved.endedAt!.toLocal()),
        },
        actions: _isEdit
            ? const {'OK': _AfterSave.viewList}
            : const {
                'Tambah Lagi': _AfterSave.addAnother,
                'Lihat Daftar': _AfterSave.viewList,
              },
      );
      if (!mounted) return;

      switch (next) {
        case _AfterSave.addAnother:
          _resetForm();
        case _AfterSave.viewList when widget.openedFromList:
          Navigator.pop(context, true);
        case _AfterSave.viewList:
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const ExperienceListScreen()),
          );
        case null:
          break; // dialog ditutup di luar tombol; tetap di formulir.
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        // Token kedaluwarsa/dicabut: hapus sesi lalu minta login ulang.
        await auth.logout();
        if (!mounted) return;
        _showSnackBar(e.userMessage);
        await ensureLoggedIn(context);
      } else {
        _showSnackBar('Gagal menyimpan (${e.statusCode}): ${e.userMessage}');
      }
    } on http.ClientException {
      if (!mounted) return;
      _showSnackBar('Tidak dapat terhubung ke server. Coba lagi nanti.');
    } finally {
      if (mounted && _isSubmitting) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEdit ? 'Edit Experience' : 'Add Experience Form',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const LeftDrawer(current: DrawerPage.addExperience),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                initialValue: widget.initial?.title ?? '',
                decoration: const InputDecoration(
                  labelText: 'Judul Pengalaman',
                  hintText: 'Software Engineer Intern',
                  border: OutlineInputBorder(),
                ),
                maxLength: 255,
                textInputAction: TextInputAction.next,
                validator: (value) => Validators.requiredText(
                  value,
                  fieldName: 'Judul pengalaman',
                  maxLength: 255,
                ),
                onSaved: (value) => _title = value!.trim(),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  border: OutlineInputBorder(),
                ),
                items: experienceCategories.entries
                    .map(
                      (e) =>
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _category = value!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: widget.initial?.description ?? '',
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  hintText: 'Deskripsikan pengalaman Anda...',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
                validator: (value) =>
                    Validators.requiredText(value, fieldName: 'Deskripsi'),
                onSaved: (value) => _description = value!.trim(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: widget.initial?.thumbnail ?? '',
                decoration: const InputDecoration(
                  labelText: 'URL Thumbnail / Logo (opsional)',
                  hintText: 'https://...',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.url,
                validator: Validators.optionalUrl,
                onSaved: (value) => _thumbnail = value!.trim(),
              ),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Masih berlangsung'),
                value: _isOngoing,
                onChanged: (value) => setState(() => _isOngoing = value),
              ),
              if (!_isOngoing) ...[
                TextFormField(
                  controller: _endController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Tanggal Selesai',
                    hintText: 'Pilih tanggal',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.event_available),
                  ),
                  onTap: _pickEndDate,
                  validator: (_) =>
                      Validators.endDate(_endedAt, isOngoing: _isOngoing),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 4),
              SaveButton(onPressed: _submit, isLoading: _isSubmitting),
            ],
          ),
        ),
      ),
    );
  }
}
