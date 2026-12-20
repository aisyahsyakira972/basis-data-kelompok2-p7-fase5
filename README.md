# Integrasi Pembelian, Persediaan, dan Penjualan UMKM XYZ

Proyek Basis Data Kelompok 2 (Parallel Praktikum 7), Institut Pertanian Bogor, 2026.

Repositori ini berisi rancangan basis data dan aplikasi CRUD berbasis web untuk UMKM XYZ, usaha perdagangan Pokémon Trading Card Game (TCG) yang berjualan lewat eBay dan penjualan langsung. Repositori ini merupakan pembaruan dari Fase 4 menjadi **Fase 5 (versi final)**.

## Anggota Kelompok

| Nama | NIM |
| --- | --- |
| Aisyah Syakira Aulia | M0401251009 |
| Kiky Adimar Putri | M0401251060 |
| Hasyafia Mujiarto | M0401251094 |

## Latar Belakang Singkat

Pembelian, persediaan, dan penjualan sebelumnya dicatat terpisah di spreadsheet atau catatan manual, sehingga data stok sering tidak konsisten. Proyek ini mengintegrasikan ketiganya dalam satu basis data terpusat (`db_umkm_xyz`).

## Ruang Lingkup

- **Purchasing**: supplier, purchase order, dan rincian barang yang dipesan.
- **Inventory**: produk, kategori, gudang, dan stok per gudang.
- **Sales**: customer, sales order, rincian barang yang dijual, dan pembayaran.

## Basis Data

- DBMS: MySQL / MariaDB (XAMPP)
- Nama database: `db_umkm_xyz` (utf8mb4)
- Jumlah tabel: **14**
- Tabel: `STAFF`, `WAREHOUSE_STAFF`, `SALES_STAFF`, `SUPPLIER`, `CATEGORY`, `PRODUCT`, `WAREHOUSE`, `STOCK`, `PURCHASE_ORDER`, `PURCHASE_ORDER_DETAIL`, `CUSTOMER`, `SALES_ORDER`, `SALES_ORDER_DETAIL`, `PAYMENT`
- Normalisasi sampai 3NF
- Skrip SQL final ada di folder `database/` (`db_umkm_xyz_final.sql`), berisi DDL, 9 index, data contoh, dan query Q1 sampai Q15 (tanpa Q10)

## Aplikasi Web (CRUD Pembelian)

Proses bisnis yang diimplementasikan adalah **pembelian barang** (Purchase Order), dibuat dengan PHP dan ekstensi `mysqli`.

Fitur:

- Menampilkan daftar dan detail purchase order (beserta subtotal dan total)
- Menambah PO beserta barang pertamanya dalam satu transaksi (status awal otomatis `Draft`, nomor PO otomatis)
- Menambah, mengubah, dan menghapus rincian barang pada PO
- Mengubah status PO hanya satu tahap ke depan: Draft → Dipesan → Diterima → Selesai
- Menghapus PO beserta rinciannya (`ON DELETE CASCADE`), dengan konfirmasi
- Rincian barang pada PO berstatus Selesai dikunci
- Query dengan masukan pengguna memakai prepared statement

## Struktur Folder

| Folder / File | Isi |
| --- | --- |
| `index.php` | Halaman utama aplikasi |
| `config/` | Koneksi database (`db.php`) |
| `layout/` | Header dan footer yang dipakai bersama |
| `purchase_order/` | Daftar, tambah, ubah, dan hapus purchase order |
| `po_detail/` | Rincian barang pada purchase order |
| `database/` | Skrip SQL final |
| `dokumentasi/` | Dokumen laporan |
| `presentasi/` | Slide presentasi |
| `screenshot/` | Bukti screenshot implementasi |
| `source_code/` | Source code aplikasi |

## Cara Menjalankan

1. Install dan jalankan **XAMPP** (aktifkan Apache dan MySQL).
2. Buka `http://localhost/phpmyadmin`, lalu **Import** file `database/db_umkm_xyz_final.sql`.
3. Salin folder aplikasi ke `C:\xampp\htdocs\umkm_pembelian`.
4. Cek `config/db.php`. Bawaannya: host `localhost`, user `root`, password kosong, database `db_umkm_xyz`.
5. Buka `http://localhost/umkm_pembelian` di browser.

## Perubahan Fase 5 (berdasarkan feedback presentasi Fase 4)

- Entitas dan tabel `STOCK_MOVEMENT` dihapus beserta atribut, relasi, constraint, data contoh, index, dan query terkait (Q10).
- Jumlah entitas/tabel berubah dari 15 menjadi **14**.
- `STOCK.terakhir_update` diseragamkan menjadi `DATETIME NOT NULL`.
- Constraint rekursif diperbaiki menjadi `supervisor_id <> staff_id` dan `parent_category_id <> category_id`.
- `ON UPDATE` pada FK rekursif diubah dari `CASCADE` menjadi `RESTRICT` (menghindari error 1901 di MariaDB XAMPP).

## Keterbatasan

- Belum ada login dan pembagian hak akses per peran.
- Nomor PO dibuat dengan `MAX+1`, belum aman bila banyak pengguna menambah PO bersamaan.
- Stok pada tabel `STOCK` belum diperbarui otomatis dari penerimaan PO, karena alokasi gudang belum diputuskan.
- Hanya PO dan rinciannya yang memiliki halaman CRUD; supplier, staf, dan produk hanya dibaca untuk daftar pilihan.
- Histori pergerakan stok tidak lagi tersedia setelah `STOCK_MOVEMENT` dihapus.
