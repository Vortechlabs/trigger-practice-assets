-- ============================================
-- MEMBUAT DATABASE BARU
-- ============================================
DROP DATABASE IF EXISTS plc_trigger_practice;
CREATE DATABASE plc_trigger_practice;
USE plc_trigger_practice;

-- ============================================
-- BAGIAN 1: E-COMMERCE (Stok Barang & Orders)
-- ============================================

-- Tabel products (produk)
CREATE TABLE products (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nama VARCHAR(100) NOT NULL,
    harga DECIMAL(10,2) NOT NULL,
    stok INT DEFAULT 0,
    terjual INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- Tabel orders (pesanan)
CREATE TABLE orders (
    id INT PRIMARY KEY AUTO_INCREMENT,
    product_id INT NOT NULL,
    jumlah INT NOT NULL,
    total_harga DECIMAL(10,2),
    status ENUM('pending', 'paid', 'shipped', 'delivered') DEFAULT 'pending',
    customer_name VARCHAR(100),
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES products(id)
);

-- Tabel log_stok (riwayat perubahan stok)
CREATE TABLE log_stok (
    id INT PRIMARY KEY AUTO_INCREMENT,
    product_id INT,
    stok_sebelum INT,
    stok_sesudah INT,
    perubahan INT,
    keterangan VARCHAR(255),
    waktu TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES products(id)
);

-- Tabel notifikasi (peringatan stok menipis)
CREATE TABLE notifikasi (
    id INT PRIMARY KEY AUTO_INCREMENT,
    pesan VARCHAR(255),
    tipe ENUM('info', 'warning', 'danger') DEFAULT 'info',
    dibaca BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- BAGIAN 2: KARYAWAN (Gaji & Audit Trail)
-- ============================================

-- Tabel karyawan
CREATE TABLE karyawan (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nama VARCHAR(100) NOT NULL,
    gaji DECIMAL(10,2),
    jabatan VARCHAR(50),
    tanggal_lahir DATE,
    departemen VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- Tabel log_gaji (audit trail perubahan gaji)
CREATE TABLE log_gaji (
    id INT PRIMARY KEY AUTO_INCREMENT,
    karyawan_id INT,
    gaji_lama DECIMAL(10,2),
    gaji_baru DECIMAL(10,2),
    waktu DATETIME,
    user VARCHAR(50),
    alasan_perubahan VARCHAR(255),
    FOREIGN KEY (karyawan_id) REFERENCES karyawan(id)
);

-- ============================================
-- BAGIAN 3: PERPUSTAKAAN (Latihan Exercise)
-- ============================================

-- Tabel buku
CREATE TABLE buku (
    id INT PRIMARY KEY AUTO_INCREMENT,
    judul VARCHAR(200) NOT NULL,
    penulis VARCHAR(100),
    stok INT DEFAULT 0,
    dipinjam INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- Tabel peminjaman
CREATE TABLE peminjaman (
    id INT PRIMARY KEY AUTO_INCREMENT,
    buku_id INT NOT NULL,
    anggota VARCHAR(100) NOT NULL,
    tgl_pinjam DATE NOT NULL,
    tgl_kembali DATE,
    status ENUM('dipinjam', 'kembali') DEFAULT 'dipinjam',
    FOREIGN KEY (buku_id) REFERENCES buku(id)
);

-- Tabel log_peminjaman (audit trail perpustakaan)
CREATE TABLE log_peminjaman (
    id INT PRIMARY KEY AUTO_INCREMENT,
    peminjaman_id INT,
    buku_id INT,
    anggota VARCHAR(100),
    aksi VARCHAR(50),
    tgl_aksi TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    keterangan TEXT
);

-- ============================================
-- INSERT DATA DUMMY
-- ============================================

-- Data products (e-commerce)
INSERT INTO products (nama, harga, stok) VALUES
('Laptop Asus ROG', 15000000, 10),
('Mouse Logitech G502', 850000, 25),
('Keyboard Mechanical', 750000, 15),
('Monitor Samsung 24"', 2100000, 8),
('Flashdisk Sandisk 32GB', 120000, 30),
('Headset Gaming', 450000, 12),
('Webcam 1080p', 550000, 7),
('Speaker Bluetooth', 350000, 20);

-- Data karyawan
INSERT INTO karyawan (nama, gaji, jabatan, tanggal_lahir, departemen) VALUES
('Budi Santoso', 8500000, 'Staff IT', '1995-05-15', 'IT'),
('Siti Aminah', 15000000, 'Manager HR', '1990-08-22', 'HR'),
('Ahmad Fauzi', 25000000, 'Direktur', '1985-03-10', 'Executive'),
('Dewi Lestari', 7800000, 'Staff Finance', '1998-11-30', 'Finance'),
('Rudi Hartono', 12000000, 'Manager Marketing', '1992-07-19', 'Marketing'),
('Rina Wijaya', 8200000, 'Staff IT', '1996-09-25', 'IT'),
('Hendra Gunawan', 7500000, 'Staff HR', '2000-01-05', 'HR'),
('Maya Sari', 18000000, 'Manager Finance', '1988-12-12', 'Finance');

-- Data buku (perpustakaan)
INSERT INTO buku (judul, penulis, stok) VALUES
('Pemrograman Web dengan PHP', 'Abdul Kadir', 5),
('Database MySQL untuk Pemula', 'Budi Raharjo', 3),
('JavaScript Modern', 'Rian Abdullah', 4),
('Laravel 10 Framework', 'Sandhika Galih', 2),
('UI/UX Design Principles', 'Wijaya Kusuma', 3),
('Algoritma dan Struktur Data', 'Joko Susilo', 4),
('Python untuk Data Science', 'Dian Nurdiana', 2),
('Machine Learning Dasar', 'Supriyadi', 1);

-- ============================================
-- MEMBUAT SEMUA TRIGGER
-- ============================================

-- ============================================
-- TRIGGER UNTUK E-COMMERCE (Alasan 1 & 5)
-- ============================================

-- TRIGGER 1.1: Cek stok sebelum order (BEFORE INSERT)
DELIMITER $$

CREATE TRIGGER cek_stok_sebelum_order
BEFORE INSERT ON orders
FOR EACH ROW
BEGIN
    DECLARE stok_tersedia INT;
    DECLARE harga_product DECIMAL(10,2);
    
    -- Ambil stok dan harga produk
    SELECT stok, harga INTO stok_tersedia, harga_product
    FROM products
    WHERE id = NEW.product_id;
    
    -- Cek apakah stok cukup
    IF stok_tersedia < NEW.jumlah THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Stok tidak cukup, bro!';
    END IF;
    
    -- Hitung total harga otomatis
    SET NEW.total_harga = harga_product * NEW.jumlah;
END$$

DELIMITER ;

-- TRIGGER 1.2: Kurangi stok saat order (AFTER INSERT)
DELIMITER $$

CREATE TRIGGER kurangi_stok_saat_order
AFTER INSERT ON orders
FOR EACH ROW
BEGIN
    DECLARE stok_lama INT;
    
    -- Ambil stok lama
    SELECT stok INTO stok_lama
    FROM products
    WHERE id = NEW.product_id;
    
    -- Kurangi stok produk dan update terjual
    UPDATE products 
    SET stok = stok - NEW.jumlah,
        terjual = terjual + NEW.jumlah
    WHERE id = NEW.product_id;
    
    -- Catat di log stok
    INSERT INTO log_stok (product_id, stok_sebelum, stok_sesudah, perubahan, keterangan)
    VALUES (
        NEW.product_id,
        stok_lama,
        stok_lama - NEW.jumlah,
        -NEW.jumlah,
        CONCAT('Pengurangan stok karena order #', NEW.id, ' oleh ', NEW.customer_name)
    );
END$$

DELIMITER ;

-- TRIGGER 1.3: Peringatan stok menipis (AFTER UPDATE)
DELIMITER $$

CREATE TRIGGER peringatan_stok_menipis
AFTER UPDATE ON products
FOR EACH ROW
BEGIN
    -- Kalo stok tinggal sedikit (< 5) dan sebelumnya >= 5
    IF NEW.stok < 5 AND OLD.stok >= 5 THEN
        INSERT INTO notifikasi (pesan, tipe, dibaca)
        VALUES (
            CONCAT('⚠️ Stok ', NEW.nama, ' tinggal ', NEW.stok, ' lagi! Segera restok!'),
            'warning',
            FALSE
        );
    END IF;
    
    -- Kalo stok habis (0)
    IF NEW.stok = 0 AND OLD.stok > 0 THEN
        INSERT INTO notifikasi (pesan, tipe, dibaca)
        VALUES (
            CONCAT('❌ Stok ', NEW.nama, ' HABIS!'),
            'danger',
            FALSE
        );
    END IF;
END$$

DELIMITER ;

-- ============================================
-- TRIGGER UNTUK KARYAWAN (Alasan 2 & 3)
-- ============================================

-- TRIGGER 2.1: Validasi sebelum insert karyawan
DELIMITER $$

CREATE TRIGGER cek_karyawan_sebelum_insert
BEFORE INSERT ON karyawan
FOR EACH ROW
BEGIN
    -- Cek: gaji tidak boleh negatif
    IF NEW.gaji < 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Gaji gaboleh minus, mas!';
    END IF;
    
    -- Cek: gaji minimal 4 juta
    IF NEW.gaji < 4000000 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Gaji minimal Rp 4.000.000!';
    END IF;
    
    -- Cek: umur minimal 17 tahun
    IF TIMESTAMPDIFF(YEAR, NEW.tanggal_lahir, CURDATE()) < 17 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Umur minimal 17 tahun!';
    END IF;
END$$

DELIMITER ;

-- TRIGGER 2.2: Validasi gaji sebelum update (Aturan kompleks)
DELIMITER $$

CREATE TRIGGER validasi_gaji_sebelum_update
BEFORE UPDATE ON karyawan
FOR EACH ROW
BEGIN
    DECLARE gaji_direktur DECIMAL(10,2);
    DECLARE max_kenaikan DECIMAL(10,2);
    
    -- Rule 1: Kenaikan gaji maksimal 20%
    SET max_kenaikan = OLD.gaji * 1.2;
    
    IF NEW.gaji > max_kenaikan THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Kenaikan gaji maksimal 20% aja, santuy!';
    END IF;
    
    -- Rule 2: Gaji manager gaboleh lebih besar dari direktur
    IF NEW.jabatan LIKE '%Manager%' AND NEW.jabatan != 'Direktur' THEN
        -- Cari gaji direktur
        SELECT gaji INTO gaji_direktur 
        FROM karyawan 
        WHERE jabatan = 'Direktur'
        LIMIT 1;
        
        -- Jika ketemu dan gaji manager > direktur
        IF gaji_direktur IS NOT NULL AND NEW.gaji > gaji_direktur THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Gaji manager gaboleh lebih gede dari direktur!';
        END IF;
    END IF;
    
    -- Rule 3: Gaji staff maksimal 80% dari manager di departemen yang sama
    IF NEW.jabatan LIKE '%Staff%' THEN
        DECLARE gaji_manager_departemen DECIMAL(10,2);
        
        SELECT AVG(gaji) INTO gaji_manager_departemen
        FROM karyawan 
        WHERE jabatan LIKE '%Manager%' 
        AND departemen = NEW.departemen;
        
        IF gaji_manager_departemen IS NOT NULL AND NEW.gaji > gaji_manager_departemen * 0.8 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Gaji staff maksimal 80% dari gaji manager di departemen yang sama!';
        END IF;
    END IF;
END$$

DELIMITER ;

-- TRIGGER 2.3: Catat perubahan gaji (Audit Trail)
DELIMITER $$

CREATE TRIGGER catat_perubahan_gaji
AFTER UPDATE ON karyawan
FOR EACH ROW
BEGIN
    -- Cuma catat kalo gaji beneran berubah
    IF OLD.gaji != NEW.gaji THEN
        INSERT INTO log_gaji 
        (karyawan_id, gaji_lama, gaji_baru, waktu, user, alasan_perubahan)
        VALUES 
        (NEW.id, OLD.gaji, NEW.gaji, NOW(), USER(), 'Update gaji karyawan');
    END IF;
    
    -- Catat juga kalo jabatan berubah
    IF OLD.jabatan != NEW.jabatan THEN
        INSERT INTO log_gaji 
        (karyawan_id, gaji_lama, gaji_baru, waktu, user, alasan_perubahan)
        VALUES 
        (NEW.id, OLD.gaji, NEW.gaji, NOW(), USER(), 
         CONCAT('Promosi dari ', OLD.jabatan, ' ke ', NEW.jabatan));
    END IF;
END$$

DELIMITER ;

-- ============================================
-- TRIGGER UNTUK PERPUSTAKAAN (Latihan Exercise)
-- ============================================

-- TRIGGER 3.1: Cek stok buku sebelum peminjaman
DELIMITER $$

CREATE TRIGGER cek_stok_buku_sebelum_pinjam
BEFORE INSERT ON peminjaman
FOR EACH ROW
BEGIN
    DECLARE stok_tersedia INT;
    DECLARE judul_buku VARCHAR(200);
    
    -- Ambil stok buku
    SELECT stok, judul INTO stok_tersedia, judul_buku
    FROM buku
    WHERE id = NEW.buku_id;
    
    -- Cek apakah stok cukup
    IF stok_tersedia <= 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Maaf, stok buku sedang kosong!';
    END IF;
    
    -- Set tgl_pinjam otomatis ke hari ini kalo tidak diisi
    IF NEW.tgl_pinjam IS NULL THEN
        SET NEW.tgl_pinjam = CURDATE();
    END IF;
    
    -- Status otomatis 'dipinjam'
    SET NEW.status = 'dipinjam';
END$$

DELIMITER ;

-- TRIGGER 3.2: Kurangi stok buku saat dipinjam
DELIMITER $$

CREATE TRIGGER kurangi_stok_buku_saat_pinjam
AFTER INSERT ON peminjaman
FOR EACH ROW
BEGIN
    DECLARE stok_lama INT;
    
    -- Ambil stok lama
    SELECT stok INTO stok_lama
    FROM buku
    WHERE id = NEW.buku_id;
    
    -- Kurangi stok dan tambah dipinjam
    UPDATE buku 
    SET stok = stok - 1,
        dipinjam = dipinjam + 1
    WHERE id = NEW.buku_id;
    
    -- Catat di log peminjaman
    INSERT INTO log_peminjaman (peminjaman_id, buku_id, anggota, aksi, keterangan)
    VALUES (
        NEW.id,
        NEW.buku_id,
        NEW.anggota,
        'PINJAM',
        CONCAT('Peminjaman buku oleh ', NEW.anggota, ' pada ', NEW.tgl_pinjam)
    );
END$$

DELIMITER ;

-- TRIGGER 3.3: Validasi pengembalian buku
DELIMITER $$

CREATE TRIGGER validasi_pengembalian_buku
BEFORE UPDATE ON peminjaman
FOR EACH ROW
BEGIN
    -- Cek kalo status berubah dari dipinjam ke kembali
    IF NEW.status = 'kembali' AND OLD.status = 'dipinjam' THEN
        -- Set tgl_kembali otomatis ke hari ini
        SET NEW.tgl_kembali = CURDATE();
        
        -- Validasi: tgl kembali tidak boleh < tgl pinjam
        IF NEW.tgl_kembali < OLD.tgl_pinjam THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Tanggal kembali tidak boleh lebih kecil dari tanggal pinjam!';
        END IF;
    END IF;
END$$

DELIMITER ;

-- TRIGGER 3.4: Tambah stok buku saat dikembalikan
DELIMITER $$

CREATE TRIGGER tambah_stok_buku_saat_kembali
AFTER UPDATE ON peminjaman
FOR EACH ROW
BEGIN
    -- Kalo status berubah dari dipinjam ke kembali
    IF NEW.status = 'kembali' AND OLD.status = 'dipinjam' THEN
        -- Tambah stok dan kurangi dipinjam
        UPDATE buku 
        SET stok = stok + 1,
            dipinjam = dipinjam - 1
        WHERE id = NEW.buku_id;
        
        -- Catat di log peminjaman
        INSERT INTO log_peminjaman (peminjaman_id, buku_id, anggota, aksi, keterangan)
        VALUES (
            NEW.id,
            NEW.buku_id,
            NEW.anggota,
            'KEMBALI',
            CONCAT('Pengembalian buku oleh ', NEW.anggota, ' pada ', NEW.tgl_kembali)
        );
    END IF;
END$$

DELIMITER ;

-- ============================================
-- TRIGGER BONUS: Auto-update timestamp (Alasan 4)
-- ============================================
-- Sebenarnya sudah otomatis dengan ON UPDATE CURRENT_TIMESTAMP
-- Tapi untuk demonstrasi:

DELIMITER $$

CREATE TRIGGER update_timestamp_products
BEFORE UPDATE ON products
FOR EACH ROW
BEGIN
    SET NEW.updated_at = NOW();
END$$

DELIMITER ;

-- ============================================
-- MELIHAT DAFTAR TRIGGER
-- ============================================

SELECT 
    TRIGGER_NAME,
    EVENT_MANIPULATION AS 'Event',
    EVENT_OBJECT_TABLE AS 'Table',
    ACTION_TIMING AS 'Timing',
    CREATED
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA = 'plc_trigger_practice'
ORDER BY EVENT_OBJECT_TABLE, ACTION_TIMING;