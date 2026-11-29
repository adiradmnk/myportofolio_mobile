import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_form.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/utils/formatters.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:provider/provider.dart';

/// Detail satu pengalaman beserta seluruh field dari API.
///
/// Menyediakan aksi Edit (`PATCH`) dan Hapus (`DELETE`) yang butuh login.
/// Mengembalikan `true` lewat `Navigator.pop` jika data berubah agar
/// [ExperienceListScreen] memuat ulang daftarnya.
class ExperienceDetailScreen extends StatefulWidget {
  const ExperienceDetailScreen({required this.experience, super.key});

  final Experience experience;

  @override
  State<ExperienceDetailScreen> createState() => _ExperienceDetailScreenState();
}

class _ExperienceDetailScreenState extends State<ExperienceDetailScreen> {
  bool _isDeleting = false;

  Experience get _experience => widget.experience;

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit() async {
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ExperienceFormPage(initial: _experience, openedFromList: true),
      ),
    );
    if (saved == true && mounted) Navigator.pop(context, true);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus pengalaman?'),
        content: Text('"${_experience.title}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;

    final apiClient = context.read<ApiClient>();
    final auth = context.read<AuthState>();
    setState(() => _isDeleting = true);
    try {
      await apiClient.deleteExperience(_experience.id!, token: auth.token!);
      if (!mounted) return;
      _showSnackBar('Pengalaman "${_experience.title}" berhasil dihapus.');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await auth.logout();
        if (!mounted) return;
        _showSnackBar(e.userMessage);
        await ensureLoggedIn(context);
      } else {
        _showSnackBar('Gagal menghapus (${e.statusCode}): ${e.userMessage}');
      }
    } on http.ClientException {
      if (!mounted) return;
      _showSnackBar('Tidak dapat terhubung ke server. Coba lagi nanti.');
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final e = _experience;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Detail Pengalaman',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit),
            onPressed: _isDeleting ? null : _edit,
          ),
          IconButton(
            tooltip: 'Hapus',
            icon: _isDeleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.delete),
            onPressed: _isDeleting ? null : _delete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar hanya ditampilkan jika URL thumbnail tidak kosong.
            if (e.thumbnail.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  e.thumbnail,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 80,
                    alignment: Alignment.center,
                    color: Colors.black12,
                    child: const Text('Gambar tidak dapat dimuat'),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text(e.title, style: textTheme.headlineSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: const Icon(Icons.category, size: 18),
                  label: Text(e.categoryLabel),
                ),
                Chip(
                  avatar: Icon(
                    e.isOngoing ? Icons.timelapse : Icons.check_circle,
                    size: 18,
                  ),
                  label: Text(e.isOngoing ? 'Masih berlangsung' : 'Selesai'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Field(label: 'Deskripsi', value: e.description),
            _Field(
              label: 'Tanggal Mulai',
              value: e.startedAt == null
                  ? '-'
                  : formatDate(e.startedAt!.toLocal()),
            ),
            _Field(
              label: 'Tanggal Selesai',
              value: e.endedAt == null
                  ? 'Masih berlangsung'
                  : formatDate(e.endedAt!.toLocal()),
            ),
            _Field(
              label: 'URL Thumbnail / Logo',
              value: e.thumbnail.isEmpty ? '-' : e.thumbnail,
              selectable: true,
            ),
            _Field(
              label: 'Bintang',
              value: e.starredByNames.isEmpty
                  ? '${e.starCount}'
                  : '${e.starCount} (${e.starredByNames})',
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu baris label + nilai di halaman detail.
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    this.selectable = false,
  });

  final String label;
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          if (selectable) SelectableText(value) else Text(value),
        ],
      ),
    );
  }
}
