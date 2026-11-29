import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_detail_screen.dart';
import 'package:myportofolio_mobile/screens/experience_form.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/utils/formatters.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Daftar pengalaman dari `GET /api/v1/experience/` (bisa dibuka tanpa
/// login). Tombol tambah meminta login terlebih dahulu.
class ExperienceListScreen extends StatefulWidget {
  const ExperienceListScreen({super.key});

  @override
  State<ExperienceListScreen> createState() => _ExperienceListScreenState();
}

class _ExperienceListScreenState extends State<ExperienceListScreen> {
  late Future<List<Experience>> _experiencesFuture;

  @override
  void initState() {
    super.initState();
    // Future dibuat sekali di initState (bukan di build) agar request HTTP
    // tidak dikirim ulang setiap kali widget di-rebuild.
    _experiencesFuture = context.read<ApiClient>().getExperiences();
  }

  Future<void> _reload() async {
    final future = context.read<ApiClient>().getExperiences();
    setState(() {
      _experiencesFuture = future;
    });
    try {
      await future;
    } on Exception {
      // Error sudah ditampilkan oleh FutureBuilder.
    }
  }

  /// Membuka formulir tambah (butuh login), lalu memuat ulang daftar jika
  /// entri baru berhasil disimpan.
  Future<void> _openAddForm() async {
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ExperienceFormPage(openedFromList: true),
      ),
    );
    if (saved == true) await _reload();
  }

  /// Membuka detail; memuat ulang jika entri diubah atau dihapus di sana.
  Future<void> _openDetail(Experience experience) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ExperienceDetailScreen(experience: experience),
      ),
    );
    if (changed == true) await _reload();
  }

  static String _errorMessage(Object? error) => switch (error) {
    ApiException e => e.userMessage,
    http.ClientException _ =>
      'Tidak dapat terhubung ke server. Pastikan backend Django berjalan.',
    _ => 'Terjadi kesalahan saat memuat pengalaman.',
  };

  static String _period(Experience e) {
    final start = e.startedAt == null
        ? '?'
        : formatMonthYear(e.startedAt!.toLocal());
    final end = e.endedAt == null
        ? 'Sekarang'
        : formatMonthYear(e.endedAt!.toLocal());
    return '$start – $end';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Daftar Pengalaman',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const LeftDrawer(current: DrawerPage.experiences),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddForm,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: FutureBuilder<List<Experience>>(
        future: _experiencesFuture,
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
                    const SizedBox(height: 12),
                    Text(
                      'Gagal memuat pengalaman: '
                      '${_errorMessage(snapshot.error)}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final experiences = snapshot.data ?? const <Experience>[];
          if (experiences.isEmpty) {
            // AlwaysScrollableScrollPhysics agar pull-to-refresh tetap
            // bisa dipakai walaupun daftar kosong.
            return RefreshIndicator(
              onRefresh: _reload,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.6,
                  child: const Center(child: Text('Belum ada pengalaman.')),
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              // Ruang bawah agar kartu terakhir tidak tertutup FAB.
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              itemCount: experiences.length,
              itemBuilder: (context, index) {
                final experience = experiences[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Icon(
                        experience.endedAt == null
                            ? Icons.work
                            : Icons.work_history,
                      ),
                    ),
                    title: Text(
                      experience.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${experience.categoryLabel} · ${_period(experience)}\n'
                      '${experience.description}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openDetail(experience),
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
