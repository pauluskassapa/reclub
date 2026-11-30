# Alex — Pendaftaran / Ikut Kegiatan

Kerjakan alur pendaftaran atau ikut kegiatan di folder ini. Buat file utama `registration_page.dart` dan simpan komponen buatanmu di subfolder `widgets/`.

Fitur mencakup formulir peserta, pilihan jadwal, pilihan lokasi, informasi pembayaran, ringkasan, dan konfirmasi pendaftaran.

Jangan mengubah `main.dart` atau file fitur anggota lain tanpa koordinasi. Integrasi navigasi dilakukan bersama setelah halaman tersedia.

## Menggunakan halaman

Halaman siap dipanggil dari navigasi aplikasi tanpa mengubah `main.dart`:

```dart
import 'package:reclub/features/alex_registration/registration_page.dart';
import 'package:reclub/features/defrigo_manage_event/models/managed_event.dart';

Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => RegistrationPage(
      event: event,
      hostName: 'Nama penyelenggara',
    ),
  ),
);
```

`event` memakai objek `ManagedEvent` dari kegiatan yang dipilih. Nama, kategori, deskripsi, tanggal, jam mulai-selesai, lokasi, biaya, dan tipe kegiatan dibaca dari objek tersebut. Tipe `public` diperlakukan sebagai fun match, sementara tipe `community` dibatasi untuk anggota komunitas. Status anggota diperiksa dari akun yang sedang login. Fun match berbiaya membuka halaman pembayaran demo; setelah simulasi selesai, peserta dapat mengonfirmasi pendaftaran. Halaman pembayaran belum memproses transaksi nyata.

Saat konfirmasi, nama peserta, kegiatan, kategori, posisi, dan status host disimpan ke tabel Supabase `activity_participants`. Schema yang tersedia belum memiliki kolom email, telepon, jadwal terpilih, lokasi, biaya, atau status pembayaran; data tersebut belum tersimpan ke database.
