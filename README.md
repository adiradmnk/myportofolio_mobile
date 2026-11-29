# MyPortfolio Mobile

Aplikasi mobile Flutter untuk portofolio pribadi milik **Adriana Ainurrahmah Damanik** (NPM 2506656375, kelas PBP E). Aplikasi ini adalah perluasan dari website portofolio Django ([`adiradmnk/myportofolio`](https://github.com/adiradmnk/myportofolio)) ke ranah mobile, dikerjakan untuk mata kuliah Pemrograman Berbasis Platform (PBP) Fasilkom UI, Gasal 2026/2027. Sejak Tutorial 10 dan Tugas 9, aplikasi membaca dan menulis data **Project** dan **Experience** ke REST API Django: baca bersifat publik, sedangkan tulis membutuhkan autentikasi token.

- Backend Django: [`adiradmnk/myportofolio`](https://github.com/adiradmnk/myportofolio)
- API yang di-deploy: `https://adriana-ainurrahmah-myportofolio.pws.cs.ui.ac.id/api/v1/` (`projects/`, `experience/`, `auth/token/`, `auth/logout/`)

[![CI](https://github.com/adiradmnk/myportofolio_mobile/actions/workflows/main.yaml/badge.svg)](https://github.com/adiradmnk/myportofolio_mobile/actions/workflows/main.yaml)

## Fitur Saat Ini

**Halaman utama (`MyHomePage`, `lib/screens/menu.dart`)**
- Tiga `InfoCard` berisi NPM, Name, dan Class. Lebarnya dibagi rata dengan `Expanded` dan tingginya disamakan dengan `IntrinsicHeight`, jadi tetap muat di layar ponsel.
- Lima `ItemCard` dalam `GridView` dengan warna latar berbeda yang disimpan di model `ItemHomepage` (`name`, `icon`, `color`, `destination`, `requiresLogin`, `action`):
  - **Lihat Proyek** (`Icons.folder`, biru): membuka `ProjectListScreen` (tanpa login).
  - **Tambah Proyek** (`Icons.add_circle`, hijau): meminta login jika belum, lalu membuka `ProjectFormPage` dengan `Navigator.push()`.
  - **Lihat Pengalaman** (`Icons.work_history`, teal): membuka `ExperienceListScreen` (tanpa login).
  - **Tambah Pengalaman** (`Icons.work`, ungu): meminta login jika belum, lalu membuka `ExperienceFormPage` dengan `Navigator.push()`.
  - **Logout** (`Icons.logout`, merah): mencabut token (`POST /api/v1/auth/logout/`) jika sudah login.
- Setiap tombol menampilkan SnackBar "Kamu telah menekan tombol [Nama Tombol]!".

**Drawer (`LeftDrawer`, `lib/widgets/left_drawer.dart`)**
- Opsi **Home**, **Project List**, **Add Project**, **Experience List**, **Add Experience**, serta **Login** atau **Logout** (bergantian sesuai status login lewat `context.watch<AuthState>()`). Drawer yang sama dipakai di semua halaman.
- Add Project dan Add Experience dilindungi `ensureLoggedIn()`. Jika pengguna logout dari halaman formulir, ia dikembalikan ke Home.
- Berpindah halaman memakai `Navigator.pushReplacement()`. Opsi halaman yang sedang aktif disorot (`selected`), dan jika ditekan hanya menutup drawer tanpa membuat halaman baru.

**Integrasi backend (Tutorial 10)**
- `ApiClient` (`lib/services/api_client.dart`) membungkus `http.Client` untuk `GET`/`POST /api/v1/projects/`, `POST /api/v1/auth/token/`, dan `POST /api/v1/auth/logout/`. Status non-2xx dilempar sebagai `ApiException`, yang punya `userMessage` ramah pengguna sehingga body error mentah (mis. halaman HTML saat `DEBUG=True`) tidak ditampilkan.
- `AuthState` (`ChangeNotifier`, `lib/services/auth_state.dart`) menyimpan token di memori. Saat logout, token lokal tetap dihapus walaupun server menolak atau tidak terjangkau.
- `MultiProvider` di `main.dart` menyisipkan `ApiClient` dan `AuthState` ke widget tree. `ApiClient` diterima dari luar (`MyApp(apiClient: ...)`) agar bisa diganti `MockClient` saat test.
- Model `Project` (`lib/models/project.dart`) memakai `@JsonSerializable(fieldRename: FieldRename.snake)` dan mengikuti `ProjectSerializer` milikku (`id`, `title`, `role`, `description`, `link`, `star_count`). Field read-only (`id`, `star_count`) tidak dikirim saat POST, dan `link` yang `null` menjadi `''`.
- `ProjectListScreen` memakai `FutureBuilder` (Future dibuat di `initState`) dan `RefreshIndicator` (pull-to-refresh, termasuk saat daftar kosong), serta tombol Coba Lagi jika gagal. Kartu proyek membuka `ProjectDetailScreen`.
- `LoginScreen` dan `ensureLoggedIn()` (`lib/widgets/auth_guard.dart`) sebagai route guard.
- `lib/config.dart`: URL backend diatur lewat `--dart-define=API_BASE_URL=...` (default `http://10.0.2.2:8000` untuk emulator Android).
- `AndroidManifest.xml`: izin `INTERNET` dan `usesCleartextTraffic` untuk HTTP lokal.

**Integrasi Experience (Tugas 9)**

| Operasi | Endpoint | Autentikasi | Di aplikasi |
| --- | --- | --- | --- |
| Daftar | `GET /api/v1/experience/` | Publik | `ExperienceListScreen` |
| Tambah | `POST /api/v1/experience/` | `Authorization: Token <key>` (superuser) | `ExperienceFormPage` |
| Edit | `PATCH /api/v1/experience/<id>/` | Token (superuser/grup Editor) | Tombol Edit di `ExperienceDetailScreen` |
| Hapus | `DELETE /api/v1/experience/<id>/` | Token (superuser) | Tombol Hapus di `ExperienceDetailScreen` |

- **Model `Experience`** (`lib/models/experience.dart`) mengikuti `ExperienceSerializer`: `title`, `category`, `description`, `thumbnail`, dan `ended_at` dikirim ke server. Field read-only (`id`, `category_display`, `started_at`, `is_ongoing`, `star_count`, `starred_by_names`) diberi `@JsonKey(includeToJson: false)`. Field opsional punya default: `category` `'full-time'`, `thumbnail` `null` menjadi `''`, `is_ongoing` `true`, dan `star_count` `0`. `ended_at` dikirim sebagai tanggal UTC (`2026-10-31T00:00:00.000Z`) agar tidak menjadi datetime naive di Django.
- **`ExperienceListScreen`** memakai `FutureBuilder` (Future dibuat di `initState`) dan `RefreshIndicator`, dengan kondisi loading, error + tombol **Coba Lagi**, dan kosong ("Belum ada pengalaman."). Tiap kartu menampilkan judul, kategori, periode (mis. `Agu 2026 – Sekarang`), dan deskripsi. Tombol **Tambah** (FAB) meminta login lalu membuka formulir; setelah berhasil, daftar dimuat ulang.
- **`ExperienceDetailScreen`** menampilkan seluruh field: gambar thumbnail (hanya jika URL tidak kosong, dengan `errorBuilder` jika gagal dimuat), judul, kategori, status, deskripsi, tanggal mulai, tanggal selesai, URL thumbnail, dan jumlah bintang beserta nama pemberinya. Tombol Edit dan Hapus (dengan konfirmasi) butuh login.
- **`ExperienceFormPage`** mengirim `POST` (tambah) atau `PATCH` (edit, field terisi data lama) memakai token dari `AuthState`. Dialog sukses punya tombol **Tambah Lagi** (formulir dikosongkan) dan **Lihat Daftar** (kembali ke daftar yang sudah dimuat ulang). Error ditangani: 401 → sesi dihapus lalu diminta login ulang; 400/403/500 atau tidak ada koneksi → SnackBar.

**Formulir Tambah Proyek (`ProjectFormPage`, `lib/screens/project_form.dart`)**
- Field mengikuti `ProjectSerializer` milikku (bukan contoh Burhan): Nama Proyek (`title`), Peran / Posisi (`role`), Deskripsi Proyek (`description`), dan Link Proyek (`link`). Field Kategori dan Teknologi dari Tutorial 09 dihapus karena tidak ada di serializer.
- Validasi: Nama Proyek dan Peran wajib diisi, maks. 255 karakter (`CharField(max_length=255)`). Deskripsi wajib diisi (`TextField`). Link opsional, tetapi jika diisi harus URL `http`/`https` dan maks. 200 karakter (`URLField`).
- Simpan: validasi → `ensureLoggedIn()` → `createProject()` dengan header `Authorization: Token <key>` → dialog berisi data yang dikembalikan server (201). Respons 401 membuat aplikasi logout lalu meminta login ulang; error lain (400/403/500, tidak ada koneksi) tampil sebagai SnackBar. Tombol Simpan menampilkan loading dan dinonaktifkan selama request berjalan.

**Formulir Tambah Pengalaman (`ExperienceFormPage`, `lib/screens/experience_form.dart`)**

Field dan aturannya mengikuti model `Experience` dan `ExperienceForm` di repositori Django [`myportofolio`](https://github.com/adiradmnk/myportofolio) (`main/models.py`, `main/forms.py`):

| Field Flutter | Field model | Input | Validasi |
| --- | --- | --- | --- |
| Judul Pengalaman | `title` (`CharField(max_length=255)`) | `TextFormField` | Wajib, tidak boleh hanya spasi, maks. 255 karakter |
| Kategori | `category` (`EXPERIENCE_CHOICES`, default `full-time`) | `DropdownButtonFormField` | Pilihan sama dengan model: Internship, Research, Volunteer, Part-Time, Full-Time, Freelance |
| Deskripsi | `description` (`TextField`) | `TextFormField` multiline | Wajib, tidak boleh hanya spasi |
| URL Thumbnail / Logo | `thumbnail` (`URLField(blank=True)`) | `TextFormField` + keyboard URL | Opsional; jika diisi harus URL `http`/`https`, maks. 200 karakter |
| Masih berlangsung + Tanggal Selesai | `ended_at` (`blank=True`, kosong = `is_ongoing`) | `SwitchListTile` + `showDatePicker()` | Wajib dipilih jika tidak sedang berlangsung, tidak boleh di masa depan |

`started_at` tidak dimasukkan ke formulir karena di model diisi otomatis (`auto_now_add=True`); nilainya ditampilkan di halaman detail.

**Perilaku formulir**
- Isian kosong atau yang hanya berisi spasi ditolak, dan pesan kesalahan tampil di bawah kolom terkait.
- Tombol **Simpan** memanggil `FormState.validate()`. Ringkasan isian tampil dalam `AlertDialog` (lewat `showDialog()`) hanya jika semua input valid dan server membalas sukses (201 untuk tambah, 200 untuk edit).
- Pada formulir proyek, tombol **OK** menutup dialog dan formulir dikosongkan. Pada formulir pengalaman, pengguna memilih **Tambah Lagi** atau **Lihat Daftar**.
- Seluruh isi formulir dibungkus `SingleChildScrollView`, jadi semua input dan tombol Simpan tetap bisa dijangkau di layar sempit atau saat keyboard tampil.

**Tambahan di luar checklist**
- Validator dipisah ke `lib/utils/validators.dart` dan diuji dengan unit test.
- Tombol Simpan (`SaveButton`) dan dialog ringkasan (`showSummaryDialog`) dipakai bersama oleh kedua formulir (`lib/widgets/form_widgets.dart`).
- Penghitung karakter (`maxLength`), keyboard URL untuk field tautan dan thumbnail, serta `textInputAction: next`.
- Widget test mensimulasikan layar ponsel 390×844 dan menguji alur kartu, drawer, tombol kembali perangkat, input valid/tidak valid, dan dialog.
- Test integrasi tanpa server: `test/helpers/fake_backend.dart` meniru endpoint DRF (`projects/`, `experience/` termasuk `PATCH`/`DELETE`, `auth/token/`, `auth/logout/`) dengan `MockClient`, lengkap dengan token valid/dicabut dan status 400/401/404/500. Dipakai oleh `api_client_test.dart` (model JSON, setiap metode `ApiClient`, `AuthState`) dan `widget_test.dart` (alur layar). Total 43 test.
- `PATCH` dan `DELETE` terautentikasi untuk Experience (di luar checklist Tugas 9).
- CI/CD GitHub Actions (`.github/workflows/main.yaml`): job `build` (very_good_workflows: build_runner, format, analyze, test + coverage) dan job `build_apk` yang mengunggah artefak `app-release-apk`.
- Perbaikan overflow di layar sempit pada `InfoCard`, `ItemCard` (dengan `FittedBox`), dan header drawer.

## Struktur Proyek

```
lib/
├── main.dart                     # MyApp: MultiProvider + MaterialApp
├── config.dart                   # apiBaseUrl (--dart-define=API_BASE_URL)
├── models/
│   ├── project.dart              # Project (@JsonSerializable) -> project.g.dart
│   └── experience.dart           # Experience (@JsonSerializable) -> experience.g.dart
├── services/
│   ├── api_client.dart           # ApiClient + ApiException
│   └── auth_state.dart           # AuthState (ChangeNotifier)
├── screens/
│   ├── menu.dart                 # MyHomePage (halaman utama)
│   ├── project_list_screen.dart  # ProjectListScreen (FutureBuilder)
│   ├── project_detail_screen.dart# ProjectDetailScreen
│   ├── project_form.dart         # ProjectFormPage (POST ke API)
│   ├── experience_list_screen.dart   # ExperienceListScreen (FutureBuilder)
│   ├── experience_detail_screen.dart # ExperienceDetailScreen (Edit/Hapus)
│   ├── experience_form.dart      # ExperienceFormPage (POST/PATCH ke API)
│   └── login_screen.dart         # LoginScreen
├── widgets/
│   ├── info_card.dart            # InfoCard
│   ├── project_card.dart         # ItemHomepage (model) + ItemCard
│   ├── left_drawer.dart          # LeftDrawer + enum DrawerPage
│   ├── auth_guard.dart           # ensureLoggedIn()
│   └── form_widgets.dart         # SaveButton + showSummaryDialog
└── utils/
    ├── validators.dart           # Validators (logika validasi formulir)
    └── formatters.dart           # formatDate / formatMonthYear
test/
├── helpers/fake_backend.dart     # backend DRF palsu (MockClient)
├── api_client_test.dart          # model JSON, ApiClient (project + experience), AuthState
├── widget_test.dart              # UI, navigasi, login, formulir
└── validators_test.dart          # unit test validator
.github/workflows/main.yaml       # CI (analyze + test) dan CD (APK)
```

`*.g.dart` tidak di-commit (ada di `.gitignore`) dan dibuat ulang dengan `build_runner`.

## Cara Menjalankan

Membutuhkan Flutter 3.50 atau lebih baru (proyek memakai paket `material_ui`).

```bash
git clone https://github.com/adiradmnk/myportofolio_mobile.git
cd myportofolio_mobile
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

Jalankan backend Django (`adiradmnk/myportofolio`) di terminal lain:

```bash
python manage.py migrate
python manage.py runserver
```

Lalu jalankan aplikasi sesuai target:

| Target | Perintah |
| --- | --- |
| Emulator Android | `flutter run` (default `http://10.0.2.2:8000`) |
| Chrome | `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000` |
| HP Android (USB) | `adb reverse tcp:8000 tcp:8000` lalu `flutter run --dart-define=API_BASE_URL=http://localhost:8000` |
| Backend PWS | `flutter run --dart-define=API_BASE_URL=https://adriana-ainurrahmah-myportofolio.pws.cs.ui.ac.id` |

Login memakai akun Django. Menambah proyek/pengalaman dan menghapus pengalaman butuh superuser; mengedit pengalaman juga bisa oleh anggota grup Editor.

### Verifikasi end-to-end (untuk asisten dosen)

1. Jalankan backend lokal (`python manage.py runserver`) atau pakai backend PWS di atas, lalu jalankan aplikasi dengan `API_BASE_URL` yang sesuai.
2. Buka **Lihat Pengalaman** tanpa login → daftar tampil dari `GET /api/v1/experience/`.
3. Tekan **Tambah** → diarahkan ke layar Login → setelah login, isi formulir lalu Simpan → pilih **Lihat Daftar**; entri baru langsung muncul. Cek juga di halaman web Django.
4. Uji 401: login di aplikasi, hapus token pengguna lewat Django Admin (**Auth Token › Tokens**) atau `python manage.py shell -c "from rest_framework.authtoken.models import Token; Token.objects.all().delete()"`, lalu kirim formulir → sesi dihapus dan layar Login muncul.
5. Logout lewat drawer atau kartu **Logout** → token dicabut di server (`POST /api/v1/auth/logout/` → 204).

Pemeriksaan kualitas kode dan test (sama seperti CI):

```bash
dart run build_runner build --delete-conflicting-outputs
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

APK release terbaru bisa diunduh dari artefak `app-release-apk` di tab [Actions](https://github.com/adiradmnk/myportofolio_mobile/actions/workflows/main.yaml). APK ini mengarah ke backend PWS, atau ke variabel repositori `API_BASE_URL` jika diisi.

## Progres Mingguan

| Minggu | Tugas | Progres |
| --- | --- | --- |
| Tutorial 08 | Basic Flutter | Inisialisasi proyek, pemisahan `menu.dart`, `MyHomePage` menjadi `StatelessWidget`, `InfoCard` & `ItemCard`, SnackBar |
| Tugas 7 | Basic Flutter | Data profil asli, warna unik per tombol via atribut `color` di `ItemHomepage`, dokumentasi kode, README & jawaban reflektif |
| Tutorial 09 | Navigation, Layouts, Forms | Migrasi ke `material_ui`, `LeftDrawer`, `ProjectFormPage` dengan dialog ringkasan, navigasi kartu, refactor ke `screens/` dan `widgets/` |
| Tugas 8 | Navigation, Layouts, Forms | `ExperienceFormPage` sesuai model `Experience` (date picker, switch masih berlangsung, validasi panjang/URL/tanggal), field `role` di formulir proyek sesuai model `Project`, opsi drawer Add Experience, validator terpisah dan teruji, perbaikan layout layar sempit |
| Tutorial 10 | Backend Integration, Auth, CI/CD | Token auth + CORS + endpoint login/logout di Django, model `Project` json_serializable, `ApiClient`, `AuthState` + `MultiProvider`, daftar/detail proyek dengan `FutureBuilder`, `LoginScreen` + route guard, POST proyek bertoken, test dengan `MockClient`, GitHub Actions CI/CD |
| Tugas 9 | Backend Integration, Auth, CI/CD | Model `Experience` json_serializable, `GET`/`POST`/`PATCH`/`DELETE` experience di `ApiClient`, `ExperienceListScreen` + `ExperienceDetailScreen`, formulir pengalaman terhubung API (tambah & edit) dengan penanganan 401, kartu & drawer Experience List, `FakeBackend` diperluas (43 test), panduan verifikasi end-to-end |

## AI Disclosure

- **Tools:** Claude (Anthropic).
- **Bagian yang dibantu:**
  - Tugas 7: menambahkan atribut `color` pada `ItemHomepage` dan memakainya di `ItemCard`, serta komentar dokumentasi (`///`) pada class.
  - Tutorial 09 & Tugas 8: refactor ke `lib/screens/` dan `lib/widgets/`, migrasi impor ke `material_ui`, `LeftDrawer`, `ProjectFormPage`, `ExperienceFormPage`, `Validators`, `SaveButton`/`showSummaryDialog`, serta unit test dan widget test.
  - Tutorial 10 (Django): `TokenAuthentication`, `django-cors-headers`, endpoint `auth/token/` dan `auth/logout/`, penyesuaian test API (403 → 401 untuk tamu), dan test baru untuk token.
  - Tutorial 10 (Flutter): model `Project`, `ApiClient`, `AuthState`, `LoginScreen`, `ensureLoggedIn`, daftar/detail proyek, POST bertoken, `FakeBackend` + test, dan workflow GitHub Actions.
  - Tugas 9: model `Experience`, metode experience di `ApiClient`, `ExperienceListScreen`, `ExperienceDetailScreen` (Edit/Hapus), refactor `ExperienceFormPage` ke API, `formatters.dart`, perluasan `FakeBackend`, dan test baru.
  - Menyusun draf README, termasuk draf jawaban pertanyaan reflektif Tugas 7, Tugas 8, dan Assignment 9.
- **Strategi prompting:** Saya memberikan seluruh teks tugas (checklist, petunjuk, rubrik, pertanyaan reflektif) dan teks Tutorial 09, lalu meminta agar implementasi mengikuti pola tutorial (nama field, `pushReplacement` di drawer, `push` di kartu, struktur folder), agar isi README sesuai dengan kode yang ada, dan agar fitur diuji di layar selebar ponsel.
- **Log prompting (ringkas):**
  1. "Kerjakan Tugas 7 sesuai checklist ini; README harus sesuai dengan kode." → warna per tombol + README.
  2. "Apakah ini sudah memenuhi Tugas 8? Aku ingin nilai 4." → AI mengonfirmasi bahwa Tutorial 09 dan Tugas 8 belum dikerjakan, lalu membuat drawer dan kedua formulir.
  3. Saya menempelkan teks Tutorial 09 → AI menyesuaikan diri: impor diganti ke `material_ui`, `item_card.dart` diganti nama menjadi `project_card.dart`, dan field formulir proyek disamakan dengan tutorial.
  4. "Apakah sudah mengikuti repo `myportofolio` aku?" → AI membaca `main/models.py` dan `main/forms.py`, lalu menemukan bahwa tidak ada model Education. Formulir Edukasi diganti menjadi Formulir Pengalaman (`Experience`), formulir proyek ditambahi field `role`, dan batas validasi disesuaikan dengan model.
  5. Saya menempelkan teks Tutorial 10 → AI mengerjakan bagian Django dan Flutter. Field model disesuaikan dengan `ProjectSerializer` milikku, bukan contoh di tutorial.
  6. Saya menempelkan teks Assignment 9 → AI memilih bagian **Experience** (satu-satunya bagian selain Project yang punya endpoint `/api/v1/experience/` dan formulir di Tugas 8), membaca `ExperienceSerializer` untuk menentukan field read-only, lalu menambahkan `PATCH`/`DELETE` untuk mengejar nilai 4.
- **Keterbatasan AI & perbaikan manual/iteratif:**
  - Versi pertama AI masih memakai `package:flutter/material.dart`, sehingga `flutter analyze` di Flutter 3.50 memberi peringatan deprecated. Masalah ini baru diperbaiki setelah saya memberikan teks Tutorial 09 yang menjelaskan migrasi ke `material_ui`. Pelajarannya, AI tidak selalu tahu perubahan SDK terbaru.
  - Kesalahan terbesar: AI awalnya membuat formulir **Edukasi** dengan field umum (institusi, jenjang, IPK) tanpa mengecek repositori Django-ku, padahal di sana tidak ada model Education. Hal ini baru ketahuan setelah saya bertanya apakah formulirnya sudah mengikuti repo `myportofolio`. Formulir lalu diganti menjadi **Pengalaman** sesuai model `Experience`. Pelajarannya, AI cenderung mengarang struktur data yang masuk akal kalau tidak diberi sumber yang sebenarnya, jadi model data harus selalu dicek ke kode aslinya.
  - Tutorial 10 memakai field contoh Burhan (`tech_stack`, `project_url`, `project_image_url`), padahal `ProjectSerializer` milikku berisi `title`, `role`, `description`, `link`. Model Flutter dan formulir disesuaikan dengan serializer milikku sesuai prinsip tutorial ("sesuaikan klien dengan skema backend"). Karena serializer-ku tidak punya field gambar, layar detail tidak menampilkan gambar proyek.
  - Tugas 9: tombol **Tambah Lagi** awalnya tidak mengosongkan formulir. Penyebabnya, `initialValue` field teks diambil dari state yang baru disimpan, sehingga `FormState.reset()` mengembalikan isian lama. Bug ini tertangkap widget test dan diperbaiki dengan mengambil `initialValue` dari `widget.initial`. Ada juga test yang keliru: test mengira formulir belum kosong karena menemukan teks "Software Engineer Intern", padahal itu `hintText`. Test diubah agar memeriksa isi `controller`.
  - Tugas 9: test palsu dengan `MockClient` tidak membuktikan backend sungguhan menerima format yang sama. Karena itu, request yang persis sama dengan `Experience.toJson()` saya kirim ke Django asli (`APIClient` DRF). Hasilnya: GET tanpa login 200, POST tanpa token 401, POST dengan token 201 (`ended_at` UTC dan `thumbnail` kosong diterima), PATCH 200, DELETE 204, dan token yang sudah di-logout ditolak 401.
  - Saat menulis `showSummaryDialog<T>` generik, nilai default `const {'OK': null}` membuat `T` disimpulkan sebagai `Never` sehingga kompilasi gagal. Parameter diubah menjadi nullable dengan default di dalam fungsi.
  - Setelah `TokenAuthentication` menjadi kelas autentikasi pertama, 4 test API Django lama gagal karena tamu kini mendapat 401 (bukan 403). Test tersebut disesuaikan: tamu → 401, pengguna biasa yang login → 403.
  - Widget test menemukan bug: indikator loading tombol Simpan terus berputar selama dialog sukses terbuka. Loading kini dimatikan sebelum dialog tampil.
  - Field formulir proyek versi awal buatan AI (judul, URL, switch unggulan) tidak sama dengan tutorial, jadi saya minta disesuaikan.
  - Widget test di layar 390×844 menemukan overflow yang tidak terlihat dari kode saja: `InfoCard` yang memakai lebar tetap `width / 3.5` (sudah ada sejak Tugas 7), teks `ItemCard`, dan `DrawerHeader` yang tingginya tetap. Ketiganya diperbaiki dengan `Expanded`, `FittedBox`, dan `Container`.
  - Test awal buatan AI gagal karena mengira formulir memiliki tombol back di AppBar, padahal AppBar menampilkan ikon drawer. Test diubah agar mensimulasikan tombol kembali perangkat (`handlePopRoute`).
  - Saya mengecek bahwa nama tombol, field, batasan validasi, dan struktur folder di README cocok dengan kode, lalu menjalankan `flutter analyze` (No issues found) dan `flutter test`. Jawaban reflektif saya baca ulang dan sesuaikan dengan pemahaman saya sendiri.

## Pertanyaan Reflektif

### Tugas 7

> Catatan: jawaban ini ditulis berdasarkan kode saat Tugas 7. Sejak Tutorial 09, `menu.dart` dipindah ke `lib/screens/`, dan `InfoCard` tidak lagi memakai `Container` dengan lebar `MediaQuery` melainkan dibungkus `Expanded`.

1. **Widget tree dan hubungan parent-child.**
   Di Flutter, seluruh UI disusun dari widget yang saling bersarang membentuk struktur pohon (widget tree). Setiap widget bisa memiliki satu anak (`child`) atau banyak anak (`children`). Parent menentukan konteks dan batasan (constraints) bagi anaknya, misalnya ukuran maksimal, posisi, padding, atau tema; anak kemudian menentukan ukurannya sendiri di dalam batasan itu lalu melaporkannya ke parent ("constraints go down, sizes go up, parent sets position"). Data seperti `Theme` dan `ScaffoldMessenger` juga diwariskan dari atas ke bawah sehingga dapat diakses oleh widget keturunan. Di proyek ini pohonnya kira-kira: `MyApp` → `MaterialApp` → `MyHomePage` → `Scaffold` → (`AppBar`, `Padding` → `Column` → (`Row` berisi 3 `InfoCard`, `SizedBox`, `Center` → `Column` → (`Text`, `GridView` berisi 3 `ItemCard`))).

2. **Widget yang digunakan beserta fungsinya.**
   - `MyApp` (StatelessWidget buatan sendiri): root aplikasi yang mengembalikan `MaterialApp`.
   - `MaterialApp`: menyediakan tema, navigasi, dan konfigurasi Material Design untuk seluruh aplikasi.
   - `MyHomePage` (StatelessWidget buatan sendiri): halaman utama yang menyusun seluruh tampilan menu.
   - `Scaffold`: kerangka halaman Material, menyediakan slot `appBar` dan `body` serta tempat SnackBar muncul.
   - `AppBar`: bilah judul di atas halaman berisi teks "MyPortfolio" dengan warna primary tema.
   - `Text`: menampilkan teks (judul, isi kartu, nama tombol, pesan SnackBar).
   - `Padding`: memberi jarak di sekitar child.
   - `Column`: menyusun child secara vertikal.
   - `Row`: menyusun tiga `InfoCard` secara horizontal dengan `spaceEvenly`.
   - `SizedBox`: memberi jarak kosong dengan ukuran tetap.
   - `Center`: menempatkan child di tengah.
   - `GridView.count`: menampilkan `ItemCard` dalam grid 3 kolom (`shrinkWrap: true` agar bisa berada di dalam `Column`).
   - `InfoCard` (StatelessWidget buatan sendiri): kartu berisi judul dan isi informasi profil.
   - `Card`: kontainer bergaya Material dengan elevasi/bayangan, dipakai di `InfoCard`.
   - `Container`: mengatur lebar (sepertiga layar via `MediaQuery`) dan padding isi kartu.
   - `ItemCard` (StatelessWidget buatan sendiri): kartu tombol aksi yang berwarna sesuai `item.color`.
   - `Material`: memberi warna latar dan sudut membulat pada `ItemCard`, sekaligus permukaan untuk efek ripple.
   - `InkWell`: membuat area kartu bisa ditekan (`onTap`) dengan efek ripple.
   - `Icon`: menampilkan ikon tombol (`folder`, `add_circle`, `logout`).
   - `SnackBar`: pesan singkat di bawah layar, ditampilkan lewat `ScaffoldMessenger.of(context)`.
   - `ItemHomepage` bukan widget, melainkan class model berisi `name`, `icon`, dan `color`.

3. **Fungsi `MaterialApp` dan alasan dipakai sebagai root.**
   `MaterialApp` adalah widget pembungkus yang menyiapkan semua hal yang dibutuhkan aplikasi bergaya Material Design: `ThemeData` (di proyek ini `ColorScheme.fromSeed` dengan seed indigo dan `useMaterial3: true`), `Navigator` dan routing, `title` aplikasi, `home` sebagai halaman awal, lokalisasi, serta `ScaffoldMessenger` tingkat atas. Ia dipakai sebagai root karena widget Material lain seperti `Scaffold`, `AppBar`, `Card`, `InkWell`, dan `SnackBar` bergantung pada data yang diwariskan `MaterialApp` lewat widget tree (tema, arah teks, media query, navigator). Dengan meletakkannya di root, seluruh widget di bawahnya bisa mengakses data tersebut melalui `BuildContext`, misalnya `Theme.of(context)` yang dipakai di `AppBar` halaman ini.

4. **`StatelessWidget` vs `StatefulWidget`.**
   `StatelessWidget` tidak memiliki state internal yang dapat berubah; tampilannya hanya bergantung pada konfigurasi (atribut `final`) dari parent, sehingga ia hanya dibangun ulang jika parent memberi data baru. `StatefulWidget` berpasangan dengan objek `State` yang menyimpan data yang bisa berubah selama widget hidup; memanggil `setState()` akan memicu `build` ulang agar UI mengikuti perubahan. Pilih `StatelessWidget` jika tampilan statis atau seluruh datanya berasal dari luar, seperti `MyHomePage`, `InfoCard`, dan `ItemCard` di proyek ini (SnackBar tidak membutuhkan state karena dikelola oleh `ScaffoldMessenger`). Gunakan `StatefulWidget` jika widget harus mengingat dan mengubah data sendiri, misalnya counter, input form, checkbox, animasi, atau data yang diambil secara asinkron.

5. **`BuildContext`.**
   `BuildContext` adalah referensi ke posisi sebuah widget di dalam widget tree (secara teknis, element milik widget tersebut). Ia penting karena menjadi cara widget "melihat ke atas" untuk mengambil data yang disediakan ancestor-nya. Di metode `build(BuildContext context)`, context dipakai untuk memanggil fungsi `.of(context)`. Di proyek ini: `Theme.of(context).colorScheme.primary` untuk warna `AppBar` di `MyHomePage`, `MediaQuery.of(context).size.width` untuk menghitung lebar `InfoCard`, dan `ScaffoldMessenger.of(context)` di `ItemCard` untuk menampilkan `SnackBar`. Karena context menunjuk posisi widget, context yang dipakai harus berada di bawah ancestor yang dicari (misalnya harus di bawah `MaterialApp`/`Scaffold`).

6. **Hot reload vs hot restart.**
   Hot reload menyuntikkan kode Dart yang telah diubah ke Dart VM yang sedang berjalan lalu membangun ulang widget tree, sehingga perubahan UI terlihat dalam hitungan detik **tanpa menghapus state** (misalnya isi form atau nilai counter tetap). Hot restart memuat ulang seluruh kode dan menjalankan aplikasi dari awal (`main()` dipanggil lagi), sehingga **state hilang**, tetapi masih lebih cepat daripada build ulang penuh. Hot reload tidak cukup ketika perubahan tidak tercermin lewat `build` ulang, misalnya: mengubah `main()` atau `initState()`, mengubah inisialisasi variabel global/static, mengganti `StatelessWidget` menjadi `StatefulWidget` (atau sebaliknya), mengubah tipe generic atau mengubah class menjadi enum; pada kasus ini perlu hot restart. Full restart (stop lalu `flutter run` lagi) diperlukan saat mengubah kode native (Android/iOS), menambah dependency/plugin di `pubspec.yaml`, atau mengubah aset dan konfigurasi platform.

### Tugas 8

1. **`push()`, `pushReplacement()`, dan `pop()`.**
   `Navigator` menyimpan halaman (route) sebagai stack. `Navigator.push()` menaruh route baru di atas stack, sehingga halaman lama tetap ada di bawahnya dan pengguna bisa kembali. `Navigator.pushReplacement()` mengganti route paling atas dengan route baru, sehingga halaman lama dibuang dan tidak bisa dikunjungi lagi dengan tombol kembali. `Navigator.pop()` membuang route paling atas sehingga halaman di bawahnya tampil lagi; di proyek ini `pop` juga dipakai untuk menutup drawer dan menutup `AlertDialog`, karena keduanya juga berupa route. Kartu **Tambah Proyek** dan **Tambah Pengalaman** memakai `Navigator.push()` (di `ItemCard`, berdasarkan atribut `destination` milik `ItemHomepage`), sehingga stack berisi `[MyHomePage, Form]` dan tombol kembali perangkat/browser membawa pengguna ke menu. Opsi **Home** di `LeftDrawer` pertama-tama memanggil `Navigator.pop(context)` untuk menutup drawer, lalu `Navigator.pushReplacement()` dengan `MyHomePage()`, sehingga halaman formulir yang sedang terbuka diganti oleh halaman utama. Jika pengguna sudah berada di halaman tersebut (dicek dengan enum `DrawerPage`), drawer hanya ditutup agar tidak membuat halaman duplikat.

2. **Konsistensi lewat `Scaffold`, `AppBar`, dan `Drawer`.**
   `Scaffold` memberi kerangka yang sama untuk setiap halaman: slot `appBar` di atas, `drawer` di kiri, dan `body` untuk konten. Ketiga halaman (`MyHomePage`, `ProjectFormPage`, `ExperienceFormPage`) memakai susunan yang sama: `AppBar` dengan judul putih tebal dan ikon putih, serta widget `LeftDrawer` yang sama (hanya parameter `current` yang berbeda). Karena drawer berupa satu widget di `lib/widgets/left_drawer.dart`, menambah opsi baru (seperti Add Experience) cukup dilakukan sekali dan langsung muncul di semua halaman. Contoh warna tema: `Theme.of(context).colorScheme.primary`, yang berasal dari `ColorScheme.fromSeed(seedColor: Colors.indigo)` di `main.dart`, dipakai sebagai `backgroundColor` `AppBar` di ketiga halaman, sebagai latar header drawer, dan sebagai warna tombol Simpan (`SaveButton`) di kedua formulir. Jika seed color diganti, semua bagian itu ikut berubah.

3. **Pemilihan tata letak formulir.**
   Formulir disusun dalam satu `Column` vertikal dengan `crossAxisAlignment: CrossAxisAlignment.stretch`, sehingga setiap input dan tombol Simpan selebar layar. Urutan field mengikuti cara orang membaca dari atas ke bawah, dan tombol Simpan diletakkan paling bawah setelah semua isian, yang paling mudah dijangkau di ponsel. `SizedBox(height: 12)` di antara field memberi jarak yang konsisten agar input tidak berdempetan, sedangkan `padding: EdgeInsets.all(16)` pada `SingleChildScrollView` memberi jarak dari tepi layar. `SingleChildScrollView` menjadi kunci di layar sempit: `Column` sendiri tidak bisa digulir, sehingga saat keyboard muncul dan tinggi layar yang tersisa mengecil, isi formulir akan overflow. Dengan penggulir, pengguna tetap bisa menggulir sampai Simpan. Formulir pengalaman bisa bertambah panjang karena field Tanggal Selesai muncul jika switch "Masih berlangsung" dimatikan, dan penggulir menampung perubahan itu. Hal ini diuji di `test/widget_test.dart` dengan ukuran layar 390×844 dan `ensureVisible` pada tombol Simpan.

4. **`GlobalKey<FormState>`, `validator`, dan `validate()`.**
   `GlobalKey<FormState>` (`_formKey`) dipasang pada widget `Form` sehingga state formulir bisa diakses dari luar field, misalnya dari tombol Simpan, lewat `_formKey.currentState`. Setiap `TextFormField` memiliki `validator` yang mengembalikan `null` jika valid atau sebuah pesan kesalahan. Saat Simpan ditekan, `_formKey.currentState!.validate()` menjalankan semua validator sekaligus, menampilkan pesan kesalahan di bawah field yang gagal, dan mengembalikan `true` hanya jika semuanya lolos. Setelah itu `save()` memanggil `onSaved` tiap field untuk menyimpan nilai yang sudah di-`trim()`, lalu `showSummaryDialog()` menampilkan `AlertDialog`. Contoh nilai yang ditolak: `github.com/adiradmnk` di field URL Thumbnail / Logo. Walaupun field ini memakai `TextInputType.url`, keyboard hanya sekadar saran tampilan (misalnya menampilkan tombol `/` dan `.com`). Keyboard tidak memaksa adanya `https://`, dan di browser atau dengan keyboard fisik pengguna tetap bisa mengetik atau menempel teks apa saja. Contoh lainnya: isian `   ` (hanya spasi) di Judul Pengalaman yang secara teknis tidak kosong, atau judul lebih dari 255 karakter yang tidak akan muat di `CharField(max_length=255)` milik model Django. Begitu juga date picker: ia memang membatasi pilihan tanggal, tetapi aturan "wajib diisi kecuali masih berlangsung" tetap harus dicek oleh validator. Aturan seperti ini hanya bisa ditegakkan oleh `validator` (di proyek ini dipusatkan di `Validators`).

### Assignment 9

1. **`@JsonSerializable(fieldRename: FieldRename.snake)` dan `@JsonKey(includeToJson: false)` dibanding `Map` mentah.**
   Dengan `Map<String, dynamic>` mentah, setiap widget harus mengetik sendiri nama key JSON sebagai string (`'ended_at'`, `'category_display'`), melakukan cast tipe sendiri, dan mengingat field mana yang tidak boleh dikirim. Salah ketik baru ketahuan saat runtime, biasanya sebagai `null` diam-diam atau error 400 dari DRF. Dengan model `Experience`, nama dan tipe field dicek compiler, `fieldRename: FieldRename.snake` memetakan `endedAt` ↔ `ended_at` dan `categoryDisplay` ↔ `category_display` secara otomatis, dan kode `fromJson`/`toJson` dibuat oleh `build_runner`, jadi konsisten di semua layar (list, detail, form, test). `@JsonKey(includeToJson: false)` menandai field yang dimiliki server. Contoh bug yang dicegah di model pengalamanku: saat mengedit, objek `Experience` hasil `GET` berisi `id`, `started_at`, `is_ongoing`, `category_display`, dan `star_count`. Kalau `Map` hasil GET itu langsung dikirim ulang lewat `PATCH`, klien akan ikut mengirim field read-only, misalnya `is_ongoing: true` dan `star_count: 1`. Field ini diabaikan DRF dan menyesatkan, karena pengguna mengira statusnya ikut berubah. Lebih berbahaya lagi kalau suatu saat field itu tidak read-only di serializer, misalnya `started_at` ikut tertimpa. Dengan `includeToJson: false`, `toJson()` hanya menghasilkan `title`, `category`, `description`, `thumbnail`, dan `ended_at` (diuji di `test/api_client_test.dart`). Selain itu, `@JsonKey(defaultValue: '')` pada `thumbnail` mencegah crash `type 'Null' is not a subtype of type 'String'` karena `URLField(null=True)` di Django bisa membalas `null`. Custom `toJson` pada `ended_at` mengirim tanggal sebagai UTC sehingga Django tidak menerima datetime naive.

2. **`Future` di `initState()` dan `ApiException` alih-alih `null`.**
   `build()` bisa dipanggil berkali-kali: setiap `setState`, perubahan `MediaQuery` (mis. keyboard muncul atau layar diputar), atau saat provider yang di-`watch` berubah (mis. `AuthState` setelah login). Jika `getExperiences()` dipanggil di dalam `build()`, setiap rebuild membuat `Future` baru. Akibatnya request HTTP terkirim berulang, `FutureBuilder` kembali ke state loading (layar berkedip), dan bisa terjadi loop: data datang → rebuild → request lagi. Dengan membuat `Future` sekali di `initState()` dan menyimpannya di field `_experiencesFuture`, `FutureBuilder` selalu mengamati Future yang sama. Request baru hanya dibuat secara sengaja lewat `_reload()` (pull-to-refresh, tombol Coba Lagi, atau setelah tambah/edit/hapus). Melempar `ApiException` lebih baik daripada mengembalikan `null` karena tiga hal. (a) Tipe kembalian tetap kuat (`Future<List<Experience>>`, bukan `List<Experience>?`), sehingga pemanggil tidak bisa lupa mengecek `null`. (b) `null` tidak membawa informasi apa pun, sedangkan `ApiException.statusCode` membedakan 401 (hapus sesi dan login ulang), 403 (bukan pemilik), 400 (data tidak valid), dan 500. (c) Exception otomatis diteruskan ke `FutureBuilder` sebagai `snapshot.hasError` dan ke blok `try/on ApiException` di formulir, sehingga UI error, tombol Coba Lagi, dan SnackBar muncul tanpa kode tambahan. Kalau `null` dikembalikan, daftar akan terlihat "kosong" padahal server sedang error, dan pengguna tidak bisa membedakan "belum ada pengalaman" dengan "gagal memuat".

3. **`SessionAuthentication` vs `TokenAuthentication`.**
   `SessionAuthentication` menyimpan status login di server (tabel session) dan mengandalkan cookie `sessionid` yang dikirim otomatis oleh browser. Karena cookie terkirim otomatis, request yang mengubah data juga harus membawa token CSRF untuk mencegah serangan CSRF. Cara ini cocok untuk halaman web Django (template, AJAX di Tutorial 04/07). `TokenAuthentication` bersifat stateless dari sisi klien: setelah `POST /api/v1/auth/token/`, klien menyimpan token dan mengirimkannya secara eksplisit di header `Authorization: Token <key>` pada setiap request. Tidak ada cookie dan tidak perlu CSRF, karena token tidak pernah dilampirkan otomatis oleh browser. Aplikasi Flutter (Android maupun web) tidak punya cookie jar dan alur CSRF seperti browser, dan mengelola cookie serta CSRF secara manual di `http.Client` itu rumit, jadi token adalah pilihan yang wajar. Token juga bisa dicabut per perangkat (`api_logout` menghapus `request.auth`), dan tamu tanpa token mendapat 401 yang jelas sehingga `AuthState` tahu harus meminta login ulang. `SessionAuthentication` tetap diaktifkan (diletakkan setelah `TokenAuthentication` di `DEFAULT_AUTHENTICATION_CLASSES`) karena backend yang sama juga melayani website Django: halaman web dan AJAX-nya (mis. tombol star dan form di halaman Experience) memakai login session. Dengan keduanya aktif, DRF mencoba token dulu lalu session, jadi klien mobile dan web memakai endpoint `/api/v1/` yang sama tanpa duplikasi.

4. **Job `build` dan `build_apk`, serta `*.g.dart` di `.gitignore`.**
   Job `build` memanggil reusable workflow `VeryGoodOpenSource/very_good_workflows/.../flutter_package.yml@v2`. Dari log run di repo ini, langkah-langkahnya:
   - Setup Flutter (channel stable).
   - Install Dependencies (`flutter pub get`).
   - Run Setup, berisi perintah dari input `setup`, yaitu `dart run build_runner build --delete-conflicting-outputs` untuk membuat `*.g.dart`.
   - Check Formatting (`dart format --set-exit-if-changed`, gagal jika ada berkas yang belum diformat).
   - Analyze (`flutter analyze`).
   - Run Tests (`flutter test --coverage`), lalu pengecekan cakupan terhadap `min_coverage` (di sini 0) dengan mengecualikan `**/*.g.dart` lewat `coverage_excludes`.

   Langkah opsional seperti Bloc Lint dan Cognitive Complexity dilewati karena tidak diaktifkan. Job ini memastikan setiap push ke `main` (dan setiap pull request) terformat, bebas isu analyzer, dan lulus 43 test. Job `build_apk` punya `needs: build`, jadi hanya berjalan jika `build` hijau. Isinya:
   - Menyiapkan Java 17 dan Flutter.
   - `flutter pub get` dan `build_runner`.
   - `flutter build apk --release --dart-define=API_BASE_URL=...` (variabel repositori `vars.API_BASE_URL`, atau URL PWS jika kosong).
   - Mengunggah `build/app/outputs/flutter-apk/app-release.apk` sebagai artefak `app-release-apk` dengan `actions/upload-artifact@v4`.

   Inilah bagian CD-nya: setiap commit yang lolos CI menghasilkan APK yang bisa langsung diunduh dan dipasang. Job ini sempat gagal di run pertama karena versi Android Gradle Plugin terlalu lama, dan itulah gunanya CD menjalankan build sungguhan, bukan hanya analyze. `*.g.dart` tetap dimasukkan ke `.gitignore` karena berkas itu hasil turunan dari `project.dart`/`experience.dart`, bukan sumber yang ditulis manusia. Sumber kebenarannya adalah anotasi di model, dan CI membuat ulang berkas itu secara deterministik lewat `build_runner` sebelum analyze, test, dan build. Kalau di-commit, berkas generated bisa tidak sinkron dengan model (lupa menjalankan ulang `build_runner` setelah menambah field), memicu konflik merge yang tidak perlu, dan membuat diff penuh kode boilerplate yang menyulitkan review. Dengan meng-generate ulang di CI, build juga sekaligus membuktikan bahwa model bisa di-generate dari nol.
