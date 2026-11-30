import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/models/project.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

import 'helpers/fake_backend.dart';

void main() {
  test('Project memetakan JSON snake_case dan tidak mengirim id', () {
    final project = Project.fromJson(sampleProject());

    expect(project.id, 'p1');
    expect(project.techStack, 'Django, Tailwind');
    expect(project.toJson().containsKey('id'), isFalse);
    expect(project.toJson()['tech_stack'], 'Django, Tailwind');
  });

  test('project_image_url null menjadi string kosong', () {
    final json = sampleProject()..['project_image_url'] = null;
    expect(Project.fromJson(json).projectImageUrl, '');
  });

  test('obtainToken mengembalikan token dan logout mengirim header', () async {
    final backend = FakeBackend();

    final token = await backend.apiClient.obtainToken('owner', 'secret');
    await backend.apiClient.logout(token: token);

    expect(token, validToken);
    expect(backend.requests.last.headers['Authorization'], 'Token $validToken');
  });

  test('Status non-2xx dilempar sebagai ApiException', () async {
    final backend = FakeBackend(listStatus: 503);

    expect(
      backend.apiClient.getProjects(),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, 'statusCode', 503),
      ),
    );
  });

  group('Education', () {
    test('fromJson memetakan enum, tanggal, dan field opsional', () {
      final education = Education.fromJson(sampleEducation(endedAt: null));

      expect(education.id, 'e1');
      expect(education.category, EducationLevel.university);
      expect(education.startedAt, DateTime.utc(2024, 8, 19));
      expect(education.isOngoing, isTrue);
      expect(education.thumbnail, isNull);
      expect(education.starCount, 2);
    });

    test('toJson memakai snake_case dan tidak mengirim field server', () {
      // id, started_at, star_count, dan starred_by_names ditetapkan server.
      final education = Education(
        title: 'SMA Negeri 8',
        description: 'Jurusan IPA',
        category: EducationLevel.juniorHighSchool,
      );

      expect(education.toJson(), {
        'title': 'SMA Negeri 8',
        'description': 'Jurusan IPA',
        'category': 'juniour high school',
        'thumbnail': null,
        'ended_at': null,
      });
    });

    test('getEducations publik, create dan delete memakai token', () async {
      final backend = FakeBackend(educations: [sampleEducation()]);
      final client = backend.apiClient;

      final list = await client.getEducations();
      final created = await client.createEducation(
        Education(
          title: 'SMP Negeri 1',
          description: 'Lulus',
          category: EducationLevel.juniorHighSchool,
          endedAt: DateTime.utc(2027, 6, 1),
        ),
        token: validToken,
      );
      await client.deleteEducation(created.id!, token: validToken);

      expect(list.single.title, 'Universitas Indonesia');
      expect(backend.requests[0].headers['Authorization'], isNull);
      expect(created.id, 'edu-2');
      expect(
        jsonDecode(backend.requests[1].body),
        containsPair('category', 'juniour high school'),
      );
      expect(backend.requests[2].method, 'DELETE');
      expect(backend.requests[2].headers['Authorization'], 'Token $validToken');
      expect(backend.educations, hasLength(1));
    });

    test('POST tanpa token valid dilempar sebagai ApiException 401', () {
      final backend = FakeBackend();

      expect(
        backend.apiClient.createEducation(
          Education(
            title: 'X',
            description: 'Y',
            category: EducationLevel.university,
          ),
          token: 'expired-token',
        ),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
    });
  });
}
