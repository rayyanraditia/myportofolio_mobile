import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/screens/project_form.dart';
import 'package:myportofolio_mobile/screens/project_list_screen.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:myportofolio_mobile/widgets/project_card.dart';

/// Halaman utama aplikasi MyPortfolio Mobile.
///
/// Menampilkan identitas pemilik portofolio dalam tiga [InfoCard] dan
/// tombol-tombol aksi dalam bentuk [ItemCard]. Widget ini bersifat
/// [StatelessWidget] karena seluruh datanya tetap (konstan) dan tidak
/// berubah selama aplikasi berjalan.
class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  /// Nomor Pokok Mahasiswa pemilik portofolio.
  final String npm = "2506598955";

  /// Nama lengkap pemilik portofolio.
  final String nama = "Rayyan Raditia Pramana";

  /// Kelas mata kuliah PBP pemilik portofolio.
  final String kelas = "PBP F";

  /// Daftar tombol aksi yang ditampilkan di halaman utama.
  ///
  /// Setiap tombol membawa warna, halaman tujuan, dan aturan aksesnya
  /// sendiri melalui [ItemHomepage], sehingga [ItemCard] tidak memerlukan
  /// percabangan berdasarkan nama tombol. Daftar dibuat `const` agar hanya
  /// dialokasikan sekali saat kompilasi.
  final List<ItemHomepage> items = const [
    ItemHomepage(
      "Lihat Proyek",
      Icons.folder,
      Colors.blue,
      page: ProjectListScreen(),
    ),
    ItemHomepage(
      "Tambah Proyek",
      Icons.add_circle,
      Colors.green,
      page: ProjectFormPage(),
      requiresLogin: true,
    ),
    ItemHomepage(
      "Lihat Edukasi",
      Icons.menu_book,
      Colors.teal,
      page: EducationListScreen(),
    ),
    ItemHomepage(
      "Tambah Edukasi",
      Icons.school,
      Colors.purple,
      page: EducationFormPage(),
      requiresLogin: true,
    ),
    ItemHomepage("Logout", Icons.logout, Colors.red, isLogout: true),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'MyPortfolio',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        // Ikon hamburger drawer dibuat putih agar kontras dengan AppBar.
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const LeftDrawer(),
      // SingleChildScrollView mencegah overflow ketika tinggi layar tidak
      // cukup, misalnya saat ponsel dalam mode landscape.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // IntrinsicHeight + stretch menyamakan tinggi ketiga kartu,
            // sedangkan Expanded membagi lebar Row secara rata sehingga
            // kartu selalu muat di layar sempit.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: InfoCard(title: 'NPM', content: npm),
                  ),
                  Expanded(
                    child: InfoCard(title: 'Name', content: nama),
                  ),
                  Expanded(
                    child: InfoCard(title: 'Class', content: kelas),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16.0),
            Center(
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 16.0),
                    child: Text(
                      'Selamat datang di MyPortfolio Mobile!',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18.0,
                      ),
                    ),
                  ),
                  GridView.extent(
                    // Scroll ditangani oleh SingleChildScrollView di atas.
                    // GridView tidak boleh memakai PrimaryScrollController
                    // yang sama dan tidak perlu scroll sendiri.
                    primary: false,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    // Jumlah kolom menyesuaikan lebar layar: setiap kartu
                    // maksimal 200 px, sehingga ponsel menampilkan 2 kolom
                    // (2 x 2) dan layar lebar menampilkan 4 kolom (1 baris).
                    maxCrossAxisExtent: 200,
                    shrinkWrap: true,
                    children: items.map((ItemHomepage item) {
                      return ItemCard(item);
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu informasi yang menampilkan satu pasang judul dan isi,
/// misalnya `NPM` dan nomor NPM pemilik portofolio.
class InfoCard extends StatelessWidget {
  /// Label informasi yang ditampilkan dengan huruf tebal, misalnya `Name`.
  final String title;

  /// Nilai informasi yang ditampilkan di bawah [title].
  final String content;

  const InfoCard({super.key, required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2.0,
      child: Padding(
        // Padding horizontal dibuat lebih kecil agar teks panjang seperti
        // NPM tetap muat dalam satu baris di layar ponsel.
        padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
        child: Column(
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8.0),
            Text(content, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// Model data untuk satu tombol aksi di halaman utama.
///
/// Kelas ini bukan widget; datanya digunakan oleh [ItemCard] untuk
/// menampilkan nama, ikon, dan warna latar tombol.
class ItemHomepage {
  /// Teks yang ditampilkan pada tombol dan pada pesan SnackBar.
  final String name;

  /// Ikon Material yang ditampilkan di atas [name].
  final IconData icon;

  /// Warna latar tombol; setiap tombol memiliki warna yang berbeda.
  final Color color;

  /// Halaman yang dibuka saat tombol ditekan; `null` jika tombol hanya
  /// menampilkan SnackBar.
  final Widget? page;

  /// Jika `true`, [page] hanya dibuka setelah pengguna login.
  final bool requiresLogin;

  /// Jika `true`, tombol ini menjalankan logout.
  final bool isLogout;

  const ItemHomepage(
    this.name,
    this.icon,
    this.color, {
    this.page,
    this.requiresLogin = false,
    this.isLogout = false,
  });
}
