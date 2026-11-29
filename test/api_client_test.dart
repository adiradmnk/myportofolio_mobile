import 'package:flutter_test/flutter_test.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/models/project.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';

import 'helpers/fake_backend.dart';

void main() {
  late FakeBackend backend;
  late ApiClient client;

  setUp(() {
    backend = FakeBackend();
    client = backend.client;
  });

  group('Project JSON', () {
    test(
      'fromJson memetakan snake_case dan link null menjadi string kosong',
      () {
        final project = Project.fromJson({
          'id': 'abc',
          'title': 'A',
          'role': 'B',
          'description': 'C',
          'link': null,
          'star_count': 3,
        });
        expect(project.id, 'abc');
        expect(project.link, '');
        expect(project.starCount, 3);
      },
    );

    test('toJson tidak mengirim field read-only id dan star_count', () {
      const project = Project(
        id: 'abc',
        title: 'A',
        role: 'B',
        description: 'C',
        starCount: 5,
      );
      expect(project.toJson(), {
        'title': 'A',
        'role': 'B',
        'description': 'C',
        'link': '',
      });
    });
  });

  group('Experience JSON', () {
    test('fromJson memetakan semua field serializer', () {
      final experience = Experience.fromJson({
        'id': 'abc',
        'title': 'Intern',
        'category': 'internship',
        'category_display': 'Internship',
        'description': 'Desk',
        'thumbnail': null,
        'started_at': '2026-08-01T02:00:00Z',
        'ended_at': '2026-10-31T00:00:00Z',
        'is_ongoing': false,
        'star_count': 4,
        'starred_by_names': 'a, b',
      });
      expect(experience.id, 'abc');
      expect(experience.categoryLabel, 'Internship');
      expect(experience.thumbnail, '');
      expect(experience.startedAt, DateTime.utc(2026, 8, 1, 2));
      expect(experience.endedAt, DateTime.utc(2026, 10, 31));
      expect(experience.isOngoing, isFalse);
      expect(experience.starCount, 4);
    });

    test('toJson hanya mengirim field yang bisa ditulis', () {
      final experience = Experience(
        id: 'abc',
        title: 'Intern',
        description: 'Desk',
        category: 'research',
        endedAt: DateTime(2026, 10, 31, 15, 30),
        startedAt: DateTime(2026),
        starCount: 9,
      );
      expect(experience.toJson(), {
        'title': 'Intern',
        'category': 'research',
        'description': 'Desk',
        'thumbnail': '',
        // Dikirim sebagai tanggal UTC tanpa jam agar tidak naive di Django.
        'ended_at': '2026-10-31T00:00:00.000Z',
      });
    });

    test('ended_at null dikirim sebagai null (masih berlangsung)', () {
      const experience = Experience(title: 'A', description: 'B');
      expect(experience.toJson()['ended_at'], isNull);
      expect(experience.categoryLabel, 'Full-Time');
    });
  });

  group('ApiClient', () {
    test('getProjects mengambil daftar proyek', () async {
      final projects = await client.getProjects();
      expect(projects.single.title, 'MyPortfolio Web');
      expect(projects.single.starCount, 2);
    });

    test('status non-2xx dilempar sebagai ApiException', () async {
      backend.failProjects = true;
      await expectLater(
        client.getProjects(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 500)),
      );
    });

    test('obtainToken mengembalikan token atau 400 jika salah', () async {
      expect(
        await client.obtainToken(FakeBackend.username, FakeBackend.password),
        FakeBackend.validToken,
      );
      await expectLater(
        client.obtainToken(FakeBackend.username, 'salah'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 400)),
      );
    });

    test('createProject mengirim header Authorization dan body JSON', () async {
      backend.activeTokens.add(FakeBackend.validToken);
      final created = await client.createProject(
        const Project(title: 'Baru', role: 'Dev', description: 'Desk'),
        token: FakeBackend.validToken,
      );
      expect(created.id, isNotNull);
      final request = backend.requests.last;
      expect(request.headers['Authorization'], 'Token token-valid');
      expect(request.headers['Content-Type'], contains('application/json'));
    });

    test('createProject tanpa token valid menghasilkan 401', () async {
      await expectLater(
        client.createProject(
          const Project(title: 'Baru', role: 'Dev', description: 'Desk'),
          token: 'token-palsu',
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 401)),
      );
    });
  });

  group('ApiClient experience', () {
    const draft = Experience(
      title: 'Freelance Flutter',
      description: 'Membuat aplikasi klien.',
      category: 'freelance',
    );

    test('getExperiences publik tanpa header Authorization', () async {
      final experiences = await client.getExperiences();
      expect(experiences.single.title, 'Asisten Dosen PBP');
      expect(experiences.single.isOngoing, isTrue);
      expect(backend.requests.last.headers['Authorization'], isNull);
    });

    test('getExperiences melempar ApiException saat 500', () async {
      backend.failExperiences = true;
      await expectLater(
        client.getExperiences(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 500)),
      );
    });

    test(
      'createExperience mengirim token dan mengembalikan data server',
      () async {
        backend.activeTokens.add(FakeBackend.validToken);
        final created = await client.createExperience(
          draft,
          token: FakeBackend.validToken,
        );
        expect(created.id, isNotNull);
        expect(created.categoryDisplay, 'Freelance');
        expect(created.startedAt, isNotNull);
        expect(
          backend.requests.last.headers['Authorization'],
          'Token ${FakeBackend.validToken}',
        );
        expect(backend.experiences, hasLength(2));
      },
    );

    test('createExperience tanpa token valid menghasilkan 401', () async {
      await expectLater(
        client.createExperience(draft, token: 'token-palsu'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 401)),
      );
      expect(backend.experiences, hasLength(1));
    });

    test('updateExperience mengirim PATCH ke detail endpoint', () async {
      backend.activeTokens.add(FakeBackend.validToken);
      final existing = (await client.getExperiences()).single;
      final updated = await client.updateExperience(
        Experience(
          id: existing.id,
          title: 'Asisten Dosen PBP (Selesai)',
          description: existing.description,
          category: existing.category,
          endedAt: DateTime(2026, 11, 20),
        ),
        token: FakeBackend.validToken,
      );
      expect(backend.requests.last.method, 'PATCH');
      expect(
        backend.requests.last.url.path,
        '/api/v1/experience/${existing.id}/',
      );
      expect(updated.title, 'Asisten Dosen PBP (Selesai)');
      expect(updated.isOngoing, isFalse);
    });

    test('deleteExperience mengirim DELETE dan menghapus data', () async {
      backend.activeTokens.add(FakeBackend.validToken);
      final existing = (await client.getExperiences()).single;
      await client.deleteExperience(
        existing.id!,
        token: FakeBackend.validToken,
      );
      expect(backend.requests.last.method, 'DELETE');
      expect(backend.experiences, isEmpty);
    });
  });

  group('AuthState', () {
    test('login lalu logout mencabut token di server', () async {
      final auth = AuthState(client);
      await auth.login(FakeBackend.username, FakeBackend.password);
      expect(auth.isLoggedIn, isTrue);

      await auth.logout();
      expect(auth.isLoggedIn, isFalse);
      expect(backend.activeTokens, isEmpty);
    });

    test('logout tetap menghapus token lokal walau server menolak', () async {
      final auth = AuthState(client, initialToken: 'token-kedaluwarsa');
      await auth.logout();
      expect(auth.isLoggedIn, isFalse);
    });
  });
}
