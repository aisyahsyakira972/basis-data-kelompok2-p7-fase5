-- ============================================================================
-- SKRIP SQL FINAL (14 TABEL) - PROYEK BASIS DATA UMKM XYZ (FASE 5)
-- Kelompok 2 - Parallel Praktikum 7
-- Revisi Final:
--   1. Penghapusan tabel, data, index, dan query STOCK_MOVEMENT (15 -> 14 tabel)
--   2. Perbaikan constraint rekursif CHECK menggunakan operator <> (bukan >)
--   3. Penyeragaman tipe data STOCK.terakhir_update menjadi DATETIME NOT NULL
--   4. FK rekursif STAFF.supervisor_id dan CATEGORY.parent_category_id memakai
--      ON UPDATE RESTRICT (bukan CASCADE) agar CHECK 'tidak boleh merujuk diri
--      sendiri' dapat dibuat di MariaDB/MySQL (error #1901 / #3823 bila CASCADE)
-- ============================================================================

CREATE DATABASE IF NOT EXISTS db_umkm_xyz
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE db_umkm_xyz;
SET NAMES utf8mb4;

-- ============================================================================
-- 0. PEMBERSIHAN TABEL LAMA (Urutan anak -> induk agar aman saat import ulang)
-- ============================================================================
DROP TABLE IF EXISTS STOCK_MOVEMENT;
DROP TABLE IF EXISTS PAYMENT;
DROP TABLE IF EXISTS SALES_ORDER_DETAIL;
DROP TABLE IF EXISTS SALES_ORDER;
DROP TABLE IF EXISTS PURCHASE_ORDER_DETAIL;
DROP TABLE IF EXISTS PURCHASE_ORDER;
DROP TABLE IF EXISTS STOCK;
DROP TABLE IF EXISTS WAREHOUSE_STAFF;
DROP TABLE IF EXISTS SALES_STAFF;
DROP TABLE IF EXISTS PRODUCT;
DROP TABLE IF EXISTS CATEGORY;
DROP TABLE IF EXISTS CUSTOMER;
DROP TABLE IF EXISTS SUPPLIER;
DROP TABLE IF EXISTS WAREHOUSE;
DROP TABLE IF EXISTS STAFF;

-- ============================================================================
-- 1. DATA DEFINITION LANGUAGE (DDL) - 14 TABEL FINAL
-- ============================================================================

-- 1. Tabel STAFF (Superclass + FK rekursif supervisor)
CREATE TABLE STAFF (
    staff_id      VARCHAR(10)   NOT NULL,
    nama          VARCHAR(100)  NOT NULL,
    posisi        VARCHAR(40),
    gaji          DECIMAL(12,2),
    tanggal_masuk DATE,
    supervisor_id VARCHAR(10),
    PRIMARY KEY (staff_id),
    CONSTRAINT fk_staff_supervisor FOREIGN KEY (supervisor_id)
        REFERENCES STAFF(staff_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_staff_gaji CHECK (gaji >= 0),
    CONSTRAINT chk_staff_supervisor CHECK (supervisor_id <> staff_id)
);

-- 2. Tabel WAREHOUSE
CREATE TABLE WAREHOUSE (
    warehouse_id VARCHAR(10)  NOT NULL,
    lokasi       VARCHAR(150) NOT NULL,
    kapasitas    INT          NOT NULL,
    PRIMARY KEY (warehouse_id),
    CONSTRAINT chk_warehouse_kapasitas CHECK (kapasitas > 0)
);

-- 3. Tabel WAREHOUSE_STAFF (Subclass dari STAFF)
CREATE TABLE WAREHOUSE_STAFF (
    staff_id     VARCHAR(10) NOT NULL,
    warehouse_id VARCHAR(10) NOT NULL,
    jadwal_shift VARCHAR(30) NOT NULL,
    PRIMARY KEY (staff_id),
    CONSTRAINT fk_ws_staff FOREIGN KEY (staff_id)
        REFERENCES STAFF(staff_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_ws_warehouse FOREIGN KEY (warehouse_id)
        REFERENCES WAREHOUSE(warehouse_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- 4. Tabel SALES_STAFF (Subclass dari STAFF)
CREATE TABLE SALES_STAFF (
    staff_id         VARCHAR(10)   NOT NULL,
    target_penjualan DECIMAL(14,2),
    komisi           DECIMAL(12,2),
    PRIMARY KEY (staff_id),
    CONSTRAINT fk_ss_staff FOREIGN KEY (staff_id)
        REFERENCES STAFF(staff_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_ss_target CHECK (target_penjualan >= 0),
    CONSTRAINT chk_ss_komisi CHECK (komisi >= 0)
);

-- 5. Tabel SUPPLIER
CREATE TABLE SUPPLIER (
    supplier_id VARCHAR(10)  NOT NULL,
    nama        VARCHAR(100) NOT NULL,
    alamat      VARCHAR(255),
    telepon     VARCHAR(20),
    email       VARCHAR(254),
    PRIMARY KEY (supplier_id),
    CONSTRAINT uq_supplier_email UNIQUE (email)
);

-- 6. Tabel CATEGORY (FK rekursif hierarki kategori)
CREATE TABLE CATEGORY (
    category_id        VARCHAR(10) NOT NULL,
    nama_kategori      VARCHAR(80) NOT NULL,
    parent_category_id VARCHAR(10),
    PRIMARY KEY (category_id),
    CONSTRAINT fk_category_parent FOREIGN KEY (parent_category_id)
        REFERENCES CATEGORY(category_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_category_parent CHECK (parent_category_id <> category_id)
);

-- 7. Tabel PRODUCT
CREATE TABLE PRODUCT (
    product_id  VARCHAR(12)   NOT NULL,
    nama_produk VARCHAR(120)  NOT NULL,
    deskripsi   TEXT,
    harga_jual  DECIMAL(14,2) NOT NULL,
    category_id VARCHAR(10)   NOT NULL,
    PRIMARY KEY (product_id),
    CONSTRAINT fk_product_category FOREIGN KEY (category_id)
        REFERENCES CATEGORY(category_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_product_harga CHECK (harga_jual > 0)
);

-- 8. Tabel STOCK (Entitas lemah penghubung PRODUCT & WAREHOUSE)
CREATE TABLE STOCK (
    product_id      VARCHAR(12) NOT NULL,
    warehouse_id    VARCHAR(10) NOT NULL,
    quantity        INT         NOT NULL,
    terakhir_update DATETIME    NOT NULL,
    PRIMARY KEY (product_id, warehouse_id),
    CONSTRAINT fk_stock_product FOREIGN KEY (product_id)
        REFERENCES PRODUCT(product_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_stock_warehouse FOREIGN KEY (warehouse_id)
        REFERENCES WAREHOUSE(warehouse_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_stock_qty CHECK (quantity >= 0)
);

-- 9. Tabel PURCHASE_ORDER
CREATE TABLE PURCHASE_ORDER (
    po_number     VARCHAR(15) NOT NULL,
    tanggal_order DATE        NOT NULL,
    status        VARCHAR(20) NOT NULL,
    supplier_id   VARCHAR(10) NOT NULL,
    staff_id      VARCHAR(10) NOT NULL,
    PRIMARY KEY (po_number),
    CONSTRAINT fk_po_supplier FOREIGN KEY (supplier_id)
        REFERENCES SUPPLIER(supplier_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_po_staff FOREIGN KEY (staff_id)
        REFERENCES STAFF(staff_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_po_status CHECK (status IN ('Draft', 'Dipesan', 'Diterima', 'Selesai'))
);

-- 10. Tabel PURCHASE_ORDER_DETAIL (Entitas lemah, komposisi CASCADE)
CREATE TABLE PURCHASE_ORDER_DETAIL (
    po_number    VARCHAR(15)   NOT NULL,
    line_no      INT           NOT NULL,
    product_id   VARCHAR(12)   NOT NULL,
    quantity     INT           NOT NULL,
    harga_satuan DECIMAL(14,2) NOT NULL,
    PRIMARY KEY (po_number, line_no),
    CONSTRAINT fk_pod_po FOREIGN KEY (po_number)
        REFERENCES PURCHASE_ORDER(po_number) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_pod_product FOREIGN KEY (product_id)
        REFERENCES PRODUCT(product_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT uq_pod_product UNIQUE (po_number, product_id),
    CONSTRAINT chk_pod_lineno CHECK (line_no > 0),
    CONSTRAINT chk_pod_qty CHECK (quantity > 0),
    CONSTRAINT chk_pod_harga CHECK (harga_satuan > 0)
);

-- 11. Tabel CUSTOMER
CREATE TABLE CUSTOMER (
    customer_id VARCHAR(10)  NOT NULL,
    nama        VARCHAR(100) NOT NULL,
    alamat      VARCHAR(255),
    telepon     VARCHAR(20),
    PRIMARY KEY (customer_id),
    CONSTRAINT uq_customer_telepon UNIQUE (telepon)
);

-- 12. Tabel SALES_ORDER
CREATE TABLE SALES_ORDER (
    sales_order_id VARCHAR(15) NOT NULL,
    tanggal_order  DATE        NOT NULL,
    status         VARCHAR(20) NOT NULL,
    customer_id    VARCHAR(10) NOT NULL,
    staff_id       VARCHAR(10) NOT NULL,
    PRIMARY KEY (sales_order_id),
    CONSTRAINT fk_so_customer FOREIGN KEY (customer_id)
        REFERENCES CUSTOMER(customer_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_so_staff FOREIGN KEY (staff_id)
        REFERENCES SALES_STAFF(staff_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_so_status CHECK (status IN ('Draft', 'Dibayar', 'Dikirim', 'Selesai'))
);

-- 13. Tabel SALES_ORDER_DETAIL (Entitas lemah, komposisi CASCADE)
CREATE TABLE SALES_ORDER_DETAIL (
    sales_order_id VARCHAR(15)   NOT NULL,
    line_no        INT           NOT NULL,
    product_id     VARCHAR(12)   NOT NULL,
    quantity       INT           NOT NULL,
    harga_satuan   DECIMAL(14,2) NOT NULL,
    PRIMARY KEY (sales_order_id, line_no),
    CONSTRAINT fk_sod_so FOREIGN KEY (sales_order_id)
        REFERENCES SALES_ORDER(sales_order_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_sod_product FOREIGN KEY (product_id)
        REFERENCES PRODUCT(product_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT uq_sod_product UNIQUE (sales_order_id, product_id),
    CONSTRAINT chk_sod_lineno CHECK (line_no > 0),
    CONSTRAINT chk_sod_qty CHECK (quantity > 0),
    CONSTRAINT chk_sod_harga CHECK (harga_satuan > 0)
);

-- 14. Tabel PAYMENT
CREATE TABLE PAYMENT (
    payment_id     VARCHAR(15)   NOT NULL,
    sales_order_id VARCHAR(15)   NOT NULL,
    jumlah         DECIMAL(14,2) NOT NULL,
    tanggal_bayar  DATE          NOT NULL,
    metode         VARCHAR(20)   NOT NULL,
    PRIMARY KEY (payment_id),
    CONSTRAINT fk_payment_so FOREIGN KEY (sales_order_id)
        REFERENCES SALES_ORDER(sales_order_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_payment_jumlah CHECK (jumlah > 0),
    CONSTRAINT chk_payment_metode CHECK (metode IN ('Tunai', 'Transfer', 'QRIS'))
);

-- ============================================================================
-- 2. INDEX NON-PK (9 Index, idx_sm_date dihapus)
-- ============================================================================
CREATE INDEX idx_staff_supervisor ON STAFF(supervisor_id);
CREATE INDEX idx_product_category ON PRODUCT(category_id);
CREATE INDEX idx_stock_warehouse  ON STOCK(warehouse_id);
CREATE INDEX idx_po_supplier      ON PURCHASE_ORDER(supplier_id);
CREATE INDEX idx_po_staff         ON PURCHASE_ORDER(staff_id);
CREATE INDEX idx_so_customer      ON SALES_ORDER(customer_id);
CREATE INDEX idx_so_staff         ON SALES_ORDER(staff_id);
CREATE INDEX idx_payment_so       ON PAYMENT(sales_order_id);
CREATE INDEX idx_so_date          ON SALES_ORDER(tanggal_order);

-- ============================================================================
-- 3. DATA MANIPULATION LANGUAGE (DML) - PENGISIAN DATA CONTOH (14 TABEL)
-- ============================================================================

-- 1. STAFF (11 baris)
INSERT INTO STAFF (staff_id, nama, posisi, gaji, tanggal_masuk, supervisor_id) VALUES
('ST001', 'Rudi Hartono',   'Owner/Admin',   12000000, '2023-01-10', NULL),
('ST002', 'Dewi Lestari',   'Kepala Gudang',  7500000, '2023-03-15', 'ST001'),
('ST003', 'Bagas Prasetyo', 'Staf Gudang',    5000000, '2023-08-01', 'ST002'),
('ST004', 'Citra Anindya',  'Staf Gudang',    5000000, '2024-02-12', 'ST002'),
('ST005', 'Eko Saputra',    'Staf Gudang',    4800000, '2024-09-02', 'ST002'),
('ST006', 'Maya Sari',      'Staf Gudang',    4800000, '2025-03-10', 'ST002'),
('ST007', 'Rina Marlina',   'Staf Sales',     5500000, '2023-09-01', 'ST001'),
('ST008', 'Fajar Nugroho',  'Staf Sales',     5500000, '2024-01-20', 'ST001'),
('ST009', 'Salsa Kirana',   'Staf Sales',     5200000, '2024-11-04', 'ST007'),
('ST010', 'Dimas Aryo',     'Staf Sales',     5200000, '2025-01-13', 'ST007'),
('ST011', 'Nadia Putri',    'Staf Sales',     5000000, '2025-06-02', 'ST007');

-- 2. SUPPLIER (5 baris)
INSERT INTO SUPPLIER (supplier_id, nama, alamat, telepon, email) VALUES
('S001', 'PT Sumber Kartu',         'Jl. Gatot Subroto 12, Jakarta', '021-5550101',  'sales@sumberkartu.co.id'),
('S002', 'CV Kartu Nusantara',      'Jl. Darmo 45, Surabaya',        '031-5550202',  'order@kartunusantara.com'),
('S003', 'Toko Hobi Jepang Import', 'Ruko BSD Blok C3, Tangerang',   '081211110303', 'info@hobijepang.id'),
('S004', 'PT Global TCG Indo',      'Jl. Asia Afrika 8, Bandung',    '022-5550404',  'cs@globaltcg.co.id'),
('S005', 'Poke Wholesale ID',       'Jl. Gajah Mada 21, Medan',      '061-5550505',  'wholesale@pokewholesale.id');

-- 3. CATEGORY (6 baris, root diisi terlebih dahulu)
INSERT INTO CATEGORY (category_id, nama_kategori, parent_category_id) VALUES
('CAT01', 'Kartu Pokémon',     NULL),
('CAT04', 'Aksesori',          NULL),
('CAT02', 'Booster Pack',      'CAT01'),
('CAT03', 'Single Card',       'CAT01'),
('CAT06', 'Elite Trainer Box', 'CAT01'),
('CAT05', 'Sleeve & Deck Box', 'CAT04');

-- 4. WAREHOUSE (5 baris)
INSERT INTO WAREHOUSE (warehouse_id, lokasi, kapasitas) VALUES
('W01', 'Gudang Utama Bogor',     5000),
('W02', 'Gudang Depok',           3000),
('W03', 'Gudang Jakarta',         4000),
('W04', 'Gudang Bandung',         2500),
('W05', 'Etalase Direct Selling', 1000);

-- 5. CUSTOMER (6 baris)
INSERT INTO CUSTOMER (customer_id, nama, alamat, telepon) VALUES
('CUS001', 'Budi Santoso',   'Bogor',                 '081234567801'),
('CUS002', 'Sari Wulandari', 'Depok',                 '081234567802'),
('CUS003', 'Andi Wijaya',    'Jakarta Selatan',       '081234567803'),
('CUS004', 'Lina Hartati',   'Bandung',               '081234567804'),
('CUS005', 'Kevin Tanoto',   'Singapura (via eBay)',  '+6581234567'),
('CUS006', 'Tomoko Hayashi', 'Osaka (via eBay)',      '+819012345678');

-- 6. PRODUCT (10 baris)
INSERT INTO PRODUCT (product_id, nama_produk, deskripsi, harga_jual, category_id) VALUES
('P001', 'Booster Pack Temporal Forces',     'Booster pack SV edisi Temporal Forces',     75000,  'CAT02'),
('P002', 'Booster Pack Paradox Rift',        'Booster pack SV edisi Paradox Rift',        70000,  'CAT02'),
('P003', 'Charizard ex Single Card',         'Kartu single Charizard ex, kondisi mint',  450000,  'CAT03'),
('P004', 'Pikachu VMAX Single Card',         'Kartu single Pikachu VMAX',                250000,  'CAT03'),
('P005', 'Mewtwo V Single Card',             'Kartu single Mewtwo V',                    120000,  'CAT03'),
('P006', 'Elite Trainer Box Scarlet Violet', 'ETB lengkap dengan sleeve dan dadu',       650000,  'CAT06'),
('P007', 'Card Sleeve Matte 100 pcs',        'Sleeve matte ukuran standar isi 100',       35000,  'CAT05'),
('P008', 'Deck Box Premium',                 'Deck box magnetik muat 100 kartu',          85000,  'CAT05'),
('P009', 'Playmat Pikachu',                  'Playmat karet motif Pikachu',              150000,  'CAT04'),
('P010', 'Binder Album 9-Pocket',            'Album binder 9 slot, 360 kartu',           120000,  'CAT04');

-- 7. WAREHOUSE_STAFF (5 baris)
INSERT INTO WAREHOUSE_STAFF (staff_id, warehouse_id, jadwal_shift) VALUES
('ST002', 'W01', 'Pagi'),
('ST003', 'W01', 'Siang'),
('ST004', 'W02', 'Pagi'),
('ST005', 'W03', 'Pagi'),
('ST006', 'W02', 'Siang');

-- 8. SALES_STAFF (5 baris)
INSERT INTO SALES_STAFF (staff_id, target_penjualan, komisi) VALUES
('ST007', 50000000, 2.50),
('ST008', 40000000, 2.50),
('ST009', 30000000, 2.00),
('ST010', 30000000, 2.00),
('ST011', 25000000, 1.50);

-- 9. STOCK (14 baris)
INSERT INTO STOCK (product_id, warehouse_id, quantity, terakhir_update) VALUES
('P001', 'W01', 120, '2026-10-03 10:15:00'),
('P001', 'W02',  60, '2026-09-12 09:00:00'),
('P002', 'W01',   8, '2026-10-29 14:30:00'),
('P002', 'W03',  45, '2026-09-10 11:00:00'),
('P003', 'W01',   6, '2026-10-06 13:20:00'),
('P003', 'W05',   3, '2026-10-05 16:45:00'),
('P004', 'W02',  15, '2026-10-21 10:05:00'),
('P005', 'W01',  24, '2026-10-29 14:35:00'),
('P006', 'W03',  13, '2026-10-13 15:10:00'),
('P006', 'W01',   4, '2026-10-13 15:20:00'),
('P007', 'W02', 200, '2026-10-03 10:20:00'),
('P008', 'W03',  40, '2026-10-12 09:40:00'),
('P009', 'W04',  30, '2026-09-28 08:50:00'),
('P010', 'W02',   9, '2026-11-04 11:25:00');

-- 10. PURCHASE_ORDER (6 baris)
INSERT INTO PURCHASE_ORDER (po_number, tanggal_order, status, supplier_id, staff_id) VALUES
('PO-001', '2026-09-05', 'Selesai',  'S001', 'ST001'),
('PO-002', '2026-09-20', 'Selesai',  'S002', 'ST002'),
('PO-003', '2026-10-03', 'Diterima', 'S001', 'ST001'),
('PO-004', '2026-10-18', 'Dipesan',  'S003', 'ST002'),
('PO-005', '2026-11-02', 'Dipesan',  'S004', 'ST001'),
('PO-006', '2026-11-10', 'Draft',    'S005', 'ST001');

-- 11. PURCHASE_ORDER_DETAIL (12 baris)
INSERT INTO PURCHASE_ORDER_DETAIL (po_number, line_no, product_id, quantity, harga_satuan) VALUES
('PO-001', 1, 'P001', 200,  55000),
('PO-001', 2, 'P002', 100,  52000),
('PO-001', 3, 'P007', 300,  22000),
('PO-002', 1, 'P003',  10, 350000),
('PO-002', 2, 'P004',  20, 180000),
('PO-003', 1, 'P006',  15, 520000),
('PO-003', 2, 'P005',  30,  85000),
('PO-004', 1, 'P008',  60,  60000),
('PO-004', 2, 'P009',  40, 105000),
('PO-005', 1, 'P010',  30,  85000),
('PO-005', 2, 'P001', 150,  56000),
('PO-006', 1, 'P002', 100,  53000);

-- 12. SALES_ORDER (8 baris)
INSERT INTO SALES_ORDER (sales_order_id, tanggal_order, status, customer_id, staff_id) VALUES
('SO-001', '2026-10-02', 'Selesai', 'CUS001', 'ST007'),
('SO-002', '2026-10-05', 'Selesai', 'CUS002', 'ST008'),
('SO-003', '2026-10-12', 'Selesai', 'CUS003', 'ST007'),
('SO-004', '2026-10-20', 'Dikirim', 'CUS004', 'ST009'),
('SO-005', '2026-10-28', 'Dibayar', 'CUS005', 'ST010'),
('SO-006', '2026-11-03', 'Selesai', 'CUS001', 'ST008'),
('SO-007', '2026-11-09', 'Dibayar', 'CUS006', 'ST011'),
('SO-008', '2026-11-14', 'Draft',   'CUS002', 'ST009');

-- 13. SALES_ORDER_DETAIL (14 baris)
INSERT INTO SALES_ORDER_DETAIL (sales_order_id, line_no, product_id, quantity, harga_satuan) VALUES
('SO-001', 1, 'P001', 10,  70000),
('SO-001', 2, 'P007',  5,  35000),
('SO-002', 1, 'P003',  1, 450000),
('SO-002', 2, 'P009',  1, 150000),
('SO-003', 1, 'P006',  2, 650000),
('SO-003', 2, 'P008',  2,  85000),
('SO-004', 1, 'P004',  2, 250000),
('SO-005', 1, 'P002', 20,  70000),
('SO-005', 2, 'P005',  1, 120000),
('SO-006', 1, 'P001',  5,  75000),
('SO-006', 2, 'P010',  1, 120000),
('SO-007', 1, 'P003',  1, 450000),
('SO-007', 2, 'P002',  2,  70000),
('SO-008', 1, 'P007', 10,  35000);

-- 14. PAYMENT (8 baris)
INSERT INTO PAYMENT (payment_id, sales_order_id, jumlah, tanggal_bayar, metode) VALUES
('PAY-001', 'SO-001',  875000, '2026-10-02', 'Transfer'),
('PAY-002', 'SO-002',  300000, '2026-10-05', 'QRIS'),
('PAY-003', 'SO-002',  300000, '2026-10-07', 'QRIS'),
('PAY-004', 'SO-003', 1470000, '2026-10-12', 'Transfer'),
('PAY-005', 'SO-004',  500000, '2026-10-20', 'Tunai'),
('PAY-006', 'SO-005', 1520000, '2026-10-29', 'Transfer'),
('PAY-007', 'SO-006',  495000, '2026-11-03', 'Tunai'),
('PAY-008', 'SO-007',  590000, '2026-11-09', 'QRIS');

-- ============================================================================
-- 4. VERIFIKASI JUMLAH RECORD (14 TABEL FINAL, SEMUA >= 5 BARIS)
-- ============================================================================
SELECT 'STAFF'                 AS tabel, COUNT(*) AS jumlah FROM STAFF
UNION ALL SELECT 'WAREHOUSE_STAFF',       COUNT(*) FROM WAREHOUSE_STAFF
UNION ALL SELECT 'SALES_STAFF',           COUNT(*) FROM SALES_STAFF
UNION ALL SELECT 'SUPPLIER',              COUNT(*) FROM SUPPLIER
UNION ALL SELECT 'CATEGORY',              COUNT(*) FROM CATEGORY
UNION ALL SELECT 'PRODUCT',               COUNT(*) FROM PRODUCT
UNION ALL SELECT 'WAREHOUSE',             COUNT(*) FROM WAREHOUSE
UNION ALL SELECT 'STOCK',                 COUNT(*) FROM STOCK
UNION ALL SELECT 'PURCHASE_ORDER',        COUNT(*) FROM PURCHASE_ORDER
UNION ALL SELECT 'PURCHASE_ORDER_DETAIL', COUNT(*) FROM PURCHASE_ORDER_DETAIL
UNION ALL SELECT 'CUSTOMER',              COUNT(*) FROM CUSTOMER
UNION ALL SELECT 'SALES_ORDER',           COUNT(*) FROM SALES_ORDER
UNION ALL SELECT 'SALES_ORDER_DETAIL',    COUNT(*) FROM SALES_ORDER_DETAIL
UNION ALL SELECT 'PAYMENT',               COUNT(*) FROM PAYMENT;

-- ============================================================================
-- 5. QUERY MISSION OBJECTIVES (Q1-Q9, Q11-Q15, Q10 dihapus bersama STOCK_MOVEMENT)
-- ============================================================================

-- Q1. Mengelola/mencari data master: produk beserta kategori dan kategori induk
SELECT
    p.product_id,
    p.nama_produk,
    p.harga_jual,
    c.nama_kategori  AS kategori,
    pc.nama_kategori AS kategori_induk
FROM PRODUCT p
JOIN CATEGORY c ON p.category_id = c.category_id
LEFT JOIN CATEGORY pc ON c.parent_category_id = pc.category_id
ORDER BY p.product_id;

-- Q2. Mencari stok produk tertentu per gudang
SELECT
    p.nama_produk,
    w.lokasi AS gudang,
    s.quantity,
    s.terakhir_update
FROM STOCK s
JOIN PRODUCT p ON s.product_id = p.product_id
JOIN WAREHOUSE w ON s.warehouse_id = w.warehouse_id
WHERE p.nama_produk LIKE '%Charizard%'
ORDER BY w.lokasi;

-- Q3. Stok di bawah 10 unit (dasar keputusan restock)
SELECT
    p.nama_produk,
    w.lokasi AS gudang,
    s.quantity
FROM STOCK s
JOIN PRODUCT p ON s.product_id = p.product_id
JOIN WAREHOUSE w ON s.warehouse_id = w.warehouse_id
WHERE s.quantity < 10
ORDER BY s.quantity ASC;

-- Q4. Melacak PO yang belum selesai beserta supplier dan staf pembuat
SELECT
    po.po_number,
    po.tanggal_order,
    po.status,
    sp.nama AS supplier,
    st.nama AS dibuat_oleh
FROM PURCHASE_ORDER po
JOIN SUPPLIER sp ON po.supplier_id = sp.supplier_id
JOIN STAFF st ON po.staff_id = st.staff_id
WHERE po.status <> 'Selesai'
ORDER BY po.tanggal_order;

-- Q5. Laporan nilai pembelian per supplier (PO selain Draft)
SELECT
    sp.supplier_id,
    sp.nama AS supplier,
    COUNT(DISTINCT po.po_number)     AS jumlah_po,
    SUM(d.quantity * d.harga_satuan) AS total_nilai_pembelian
FROM PURCHASE_ORDER po
JOIN PURCHASE_ORDER_DETAIL d ON po.po_number = d.po_number
JOIN SUPPLIER sp ON po.supplier_id = sp.supplier_id
WHERE po.status <> 'Draft'
GROUP BY sp.supplier_id, sp.nama
ORDER BY total_nilai_pembelian DESC;

-- Q6. Sales order beserta customer dan status (periode Oktober 2026)
SELECT
    so.sales_order_id,
    so.tanggal_order,
    c.nama AS customer,
    so.status
FROM SALES_ORDER so
JOIN CUSTOMER c ON so.customer_id = c.customer_id
WHERE so.tanggal_order >= '2026-10-01'
  AND so.tanggal_order <  '2026-11-01'
ORDER BY so.tanggal_order;

-- Q7a. Pendapatan penjualan Oktober 2026 (hanya SO berstatus Selesai)
SELECT
    SUM(d.quantity * d.harga_satuan) AS pendapatan_okt_2026
FROM SALES_ORDER so
JOIN SALES_ORDER_DETAIL d ON so.sales_order_id = d.sales_order_id
WHERE so.status = 'Selesai'
  AND so.tanggal_order >= '2026-10-01'
  AND so.tanggal_order <  '2026-11-01';

-- Q7b. Nilai penjualan per status
SELECT
    so.status,
    COUNT(DISTINCT so.sales_order_id) AS jumlah_so,
    SUM(d.quantity * d.harga_satuan)  AS nilai_penjualan
FROM SALES_ORDER so
JOIN SALES_ORDER_DETAIL d ON so.sales_order_id = d.sales_order_id
GROUP BY so.status
ORDER BY nilai_penjualan DESC;

-- Q8. Produk terlaris (Top 5)
SELECT
    p.product_id,
    p.nama_produk,
    SUM(d.quantity) AS total_terjual
FROM SALES_ORDER_DETAIL d
JOIN PRODUCT p ON d.product_id = p.product_id
GROUP BY p.product_id, p.nama_produk
ORDER BY total_terjual DESC, p.nama_produk
LIMIT 5;

-- Q9. Pembayaran per sales order: total order vs total dibayar
SELECT
    so.sales_order_id,
    so.status,
    t.total_order,
    COALESCE(pb.jumlah_pembayaran, 0)               AS jumlah_pembayaran,
    COALESCE(pb.total_bayar, 0)                     AS total_bayar,
    t.total_order - COALESCE(pb.total_bayar, 0)     AS sisa_tagihan
FROM SALES_ORDER so
JOIN (
    SELECT
        sales_order_id,
        SUM(quantity * harga_satuan) AS total_order
    FROM SALES_ORDER_DETAIL
    GROUP BY sales_order_id
) t ON so.sales_order_id = t.sales_order_id
LEFT JOIN (
    SELECT
        sales_order_id,
        COUNT(*)    AS jumlah_pembayaran,
        SUM(jumlah) AS total_bayar
    FROM PAYMENT
    GROUP BY sales_order_id
) pb ON so.sales_order_id = pb.sales_order_id
ORDER BY so.sales_order_id;

-- Q11. Jumlah sales order yang ditangani tiap staf sales (termasuk yang 0)
SELECT
    st.staff_id,
    st.nama,
    COUNT(so.sales_order_id) AS jumlah_so
FROM SALES_STAFF ss
JOIN STAFF st ON ss.staff_id = st.staff_id
LEFT JOIN SALES_ORDER so ON ss.staff_id = so.staff_id
GROUP BY st.staff_id, st.nama
ORDER BY jumlah_so DESC, st.nama;

-- Q12. Total nilai persediaan per gudang (stok x harga jual)
SELECT
    w.warehouse_id,
    w.lokasi AS gudang,
    SUM(s.quantity * p.harga_jual) AS nilai_persediaan
FROM STOCK s
JOIN PRODUCT p ON s.product_id = p.product_id
JOIN WAREHOUSE w ON s.warehouse_id = w.warehouse_id
GROUP BY w.warehouse_id, w.lokasi
ORDER BY nilai_persediaan DESC;

-- Q13. Customer dengan pesanan berstatus Selesai pada Oktober 2026
SELECT DISTINCT
    c.customer_id,
    c.nama,
    c.alamat
FROM CUSTOMER c
JOIN SALES_ORDER so ON c.customer_id = so.customer_id
WHERE so.status = 'Selesai'
  AND so.tanggal_order >= '2026-10-01'
  AND so.tanggal_order <  '2026-11-01'
ORDER BY c.customer_id;

-- Q14. Pencarian supplier berdasarkan nama
SELECT
    supplier_id,
    nama,
    telepon,
    email
FROM SUPPLIER
WHERE nama LIKE '%Kartu%';

-- Q15. Rincian satu sales order (subtotal dihitung, tidak disimpan)
SELECT
    d.sales_order_id,
    d.line_no,
    p.nama_produk,
    d.quantity,
    d.harga_satuan,
    d.quantity * d.harga_satuan AS subtotal
FROM SALES_ORDER_DETAIL d
JOIN PRODUCT p ON d.product_id = p.product_id
WHERE d.sales_order_id = 'SO-003'
ORDER BY d.line_no;
