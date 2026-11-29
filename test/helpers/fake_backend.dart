import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

/// Backend DRF palsu berbasis [MockClient] untuk pengujian tanpa server.
///
/// Meniru endpoint `/api/v1/projects/`, `/api/v1/auth/token/`, dan
/// `/api/v1/auth/logout/` beserta aturan autentikasinya.
class FakeBackend {
  static const username = 'adriana';
  static const password = 'rahasia123';
  static const validToken = 'token-valid';

  final List<Map<String, dynamic>> projects = [
    {
      'id': '11111111-1111-1111-1111-111111111111',
      'title': 'MyPortfolio Web',
      'role': 'Fullstack Developer',
      'description': 'Website portofolio berbasis Django.',
      'link': 'https://github.com/adiradmnk/myportofolio',
      'star_count': 2,
      'is_starred': false,
      'starred_by_names': 'a, b',
    },
  ];

  final List<Map<String, dynamic>> experiences = [
    {
      'id': '33333333-3333-3333-3333-333333333333',
      'title': 'Asisten Dosen PBP',
      'category': 'part-time',
      'category_display': 'Part-Time',
      'description': 'Membantu tutorial Pemrograman Berbasis Platform.',
      'thumbnail': null,
      'started_at': '2026-08-01T02:00:00Z',
      'ended_at': null,
      'is_ongoing': true,
      'star_count': 1,
      'is_starred': false,
      'starred_by_names': 'adriana',
    },
  ];

  /// Jika `true`, endpoint daftar pengalaman membalas 500.
  bool failExperiences = false;

  int _nextId = 0;

  /// Jika `true`, endpoint daftar proyek membalas 500.
  bool failProjects = false;

  /// Token yang masih berlaku di "server".
  final Set<String> activeTokens = {};

  /// Request terakhir yang diterima, untuk diperiksa di test.
  final List<http.Request> requests = [];

  ApiClient get client =>
      ApiClient(client: MockClient(_handle), baseUrl: 'http://test');

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final auth = request.headers['Authorization'];
    final token = auth?.replaceFirst('Token ', '');
    final isAuthed = token != null && activeTokens.contains(token);

    final experienceMatch = RegExp(r'^/api/v1/experience/([0-9a-f-]+)/$')
        .firstMatch(request.url.path);
    if (experienceMatch != null) {
      return _experienceDetail(request, experienceMatch.group(1)!, isAuthed);
    }

    switch ((request.method, request.url.path)) {
      case ('GET', '/api/v1/experience/'):
        if (failExperiences) return http.Response('Server Error', 500);
        return _json(experiences);
      case ('POST', '/api/v1/experience/'):
        if (!isAuthed) return _json({'detail': 'Invalid token.'}, 401);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final created = _withServerFields({
          ...body,
          'id':
              '44444444-4444-4444-4444-${(_nextId++).toString().padLeft(12, '0')}',
          'started_at': '2026-11-26T03:00:00Z',
          'star_count': 0,
          'starred_by_names': '',
        });
        // Terbaru di atas, seperti order_by('-started_at') di Django.
        experiences.insert(0, created);
        return _json(created, 201);
      case ('GET', '/api/v1/projects/'):
        if (failProjects) return http.Response('<h1>Server Error</h1>', 500);
        return _json(projects);
      case ('POST', '/api/v1/projects/'):
        if (!isAuthed) {
          return _json({'detail': 'Invalid token.'}, 401);
        }
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final created = {
          ...body,
          'id': '22222222-2222-2222-2222-222222222222',
          'star_count': 0,
        };
        projects.add(created);
        return _json(created, 201);
      case ('POST', '/api/v1/auth/token/'):
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['username'] == username && body['password'] == password) {
          activeTokens.add(validToken);
          return _json({'token': validToken});
        }
        return _json({
          'non_field_errors': ['Unable to log in.'],
        }, 400);
      case ('POST', '/api/v1/auth/logout/'):
        if (!isAuthed) return _json({'detail': 'Invalid token.'}, 401);
        activeTokens.remove(token);
        return http.Response('', 204);
    }
    return http.Response('Not found', 404);
  }

  http.Response _experienceDetail(
    http.Request request,
    String id,
    bool isAuthed,
  ) {
    final index = experiences.indexWhere((e) => e['id'] == id);
    if (index == -1) return _json({'detail': 'Not found.'}, 404);
    if (request.method == 'GET') return _json(experiences[index]);
    if (!isAuthed) return _json({'detail': 'Invalid token.'}, 401);

    switch (request.method) {
      case 'PATCH':
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final updated = _withServerFields({...experiences[index], ...body});
        experiences[index] = updated;
        return _json(updated);
      case 'DELETE':
        experiences.removeAt(index);
        return http.Response('', 204);
    }
    return http.Response('Method not allowed', 405);
  }

  /// Mengisi field read-only seperti yang dilakukan `ExperienceSerializer`.
  static Map<String, dynamic> _withServerFields(Map<String, dynamic> e) => {
    ...e,
    'category_display': const {
      'internship': 'Internship',
      'research': 'Research',
      'volunteer': 'Volunteer',
      'part-time': 'Part-Time',
      'full-time': 'Full-Time',
      'freelance': 'Freelance',
    }[e['category']],
    'thumbnail': (e['thumbnail'] as String?)?.isEmpty ?? true
        ? null
        : e['thumbnail'],
    'is_ongoing': e['ended_at'] == null,
  };

  static http.Response _json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}
