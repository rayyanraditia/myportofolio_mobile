import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/screens/education_detail_screen.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';

import 'helpers/fake_backend.dart';

Future<void> openList(
  WidgetTester tester,
  FakeBackend backend, {
  String? token,
}) async {
  await tester.pumpWidget(
    wrapWithProviders(const EducationListScreen(), backend, token: token),
  );
}

Future<void> openFirstDetail(WidgetTester tester) async {
  await tester.tap(find.text('Universitas Indonesia'));
  await tester.pumpAndSettle();
}

Future<void> tapDelete(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Hapus'));
  await tester.pumpAndSettle();
}

void main() {
  group('Daftar edukasi', () {
    testWidgets('Loading lalu menampilkan data publik tanpa token', (
      tester,
    ) async {
      final backend = FakeBackend(educations: [sampleEducation()]);
      await openList(tester, backend);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.text('Universitas Indonesia'), findsOneWidget);
      expect(find.textContaining('University · 19/08/2024'), findsOneWidget);
      expect(backend.requests.single.headers['Authorization'], isNull);
    });

    testWidgets('Daftar kosong menampilkan pesan', (tester) async {
      await openList(tester, FakeBackend());
      await tester.pumpAndSettle();

      expect(find.text('No education found.'), findsOneWidget);
    });

    testWidgets('Error menampilkan pesan dan Retry memuat ulang', (
      tester,
    ) async {
      final backend = FakeBackend(
        educations: [sampleEducation()],
        listStatus: 500,
      );
      await openList(tester, backend);
      await tester.pumpAndSettle();

      expect(find.textContaining('Failed to load education'), findsOneWidget);
      expect(find.textContaining('(500)'), findsOneWidget);

      backend.listStatus = 200;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Universitas Indonesia'), findsOneWidget);
    });

    testWidgets('Tombol Tambah meminta login jika belum login', (tester) async {
      await openList(tester, FakeBackend());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('Tombol Tambah membuka form jika sudah login', (tester) async {
      await openList(tester, FakeBackend(), token: validToken);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();

      expect(find.byType(EducationFormPage), findsOneWidget);
    });
  });

  group('Detail edukasi', () {
    testWidgets('Menampilkan seluruh field entri', (tester) async {
      final backend = FakeBackend(
        educations: [sampleEducation(thumbnail: 'https://ui.ac.id/logo.png')],
      );
      await openList(tester, backend);
      await tester.pumpAndSettle();
      await openFirstDetail(tester);

      expect(find.byType(EducationDetailScreen), findsOneWidget);
      for (final value in [
        'University',
        'S1 Ilmu Komputer',
        '19/08/2024',
        '31/08/2028',
        'https://ui.ac.id/logo.png',
        '2 (alice, bob)',
      ]) {
        expect(find.text(value), findsOneWidget);
      }
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('Entri yang masih berlangsung tanpa logo', (tester) async {
      final backend = FakeBackend(educations: [sampleEducation(endedAt: null)]);
      await openList(tester, backend);
      await tester.pumpAndSettle();
      await openFirstDetail(tester);

      expect(find.text('Masih berlangsung'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('Hapus dengan konfirmasi lalu daftar dimuat ulang', (
      tester,
    ) async {
      final backend = FakeBackend(educations: [sampleEducation()]);
      await openList(tester, backend, token: validToken);
      await tester.pumpAndSettle();
      await openFirstDetail(tester);

      await tapDelete(tester);
      expect(find.text('Hapus edukasi?'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      final delete = backend.requests.firstWhere((r) => r.method == 'DELETE');
      expect(delete.url.path, '/api/v1/education/e1/');
      expect(delete.headers['Authorization'], 'Token $validToken');
      expect(find.byType(EducationListScreen), findsOneWidget);
      expect(find.text('No education found.'), findsOneWidget);
      expect(find.text('Edukasi berhasil dihapus.'), findsOneWidget);
    });

    testWidgets('Batal menghapus tidak mengirim request', (tester) async {
      final backend = FakeBackend(educations: [sampleEducation()]);
      await openList(tester, backend, token: validToken);
      await tester.pumpAndSettle();
      await openFirstDetail(tester);

      await tapDelete(tester);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(backend.requests.where((r) => r.method == 'DELETE'), isEmpty);
      expect(find.byType(EducationDetailScreen), findsOneWidget);
    });

    testWidgets('Hapus saat belum login membuka halaman login', (tester) async {
      await openList(tester, FakeBackend(educations: [sampleEducation()]));
      await tester.pumpAndSettle();
      await openFirstDetail(tester);

      await tapDelete(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('403 saat menghapus menampilkan SnackBar', (tester) async {
      final backend = FakeBackend(
        educations: [sampleEducation()],
        deleteStatus: 403,
      );
      await openList(tester, backend, token: validToken);
      await tester.pumpAndSettle();
      await openFirstDetail(tester);

      await tapDelete(tester);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Gagal menghapus edukasi: '
          'Akun ini tidak memiliki izin untuk aksi tersebut (403).',
        ),
        findsOneWidget,
      );
      expect(find.byType(EducationDetailScreen), findsOneWidget);
    });

    testWidgets('401 saat menghapus meminta login ulang', (tester) async {
      await openList(
        tester,
        FakeBackend(educations: [sampleEducation()]),
        token: 'expired-token',
      );
      await tester.pumpAndSettle();
      await openFirstDetail(tester);

      await tapDelete(tester);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
