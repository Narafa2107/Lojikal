<div align="center">

<img src="icon.png" alt="Lojikal Icon" width="112" />

# Lojikal

**Game simulasi manajemen kafe bergaya *pixel-art* 2D.**

![Godot Engine](https://img.shields.io/badge/Godot-4.7+-478CBF?style=flat-square&logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Language-GDScript-355570?style=flat-square)
![Genre](https://img.shields.io/badge/Genre-Cafe%20Tycoon-C67C4E?style=flat-square)

</div>

---

## Tentang Game

**Lojikal** menempatkan pemain sebagai pengelola kedai kopi kampus yang dimulai dari kondisi sederhana—1 meja dan 1 menu (*Americano*). Layani pelanggan yang datang, percepat produksi di dapur dengan *tap-tap* layar, kumpulkan koin serta tip di meja, lalu kembangkan kedai hingga ramai dan lengkap.

## Fitur Utama

- **2 Tampilan Interaktif**
  - **Area Duduk:** Pantau pelanggan yang datang, antre, duduk menikmati pesanan, dan klaim koin tip di meja.
  - **Dapur:** Percepat pembuatan minuman dan pemanasan makanan secara aktif dengan *tap-tap* layar.
- **11 Menu Minuman & Makanan**
  - **6 Minuman:** *Americano*, *Cappuccino*, *Latte*, *Matcha*, *Red Velvet*, *Hazelnut Cokelat*.
  - **5 Makanan:** *Cookies Cokelat*, *Cookies Red Velvet*, *Cookies Marshmallow*, *Sourdough Cokelat*, *Sourdough Cranberry*.
  - Setiap menu punya harga, waktu produksi berbeda, syarat buka bertahap, dan upgrade hingga Lv. 5.
- **Siklus Hari & Mood Pelanggan**
  - Pencahayaan berganti dari pagi, sore, hingga malam dengan mekanisme *soft closing* (menunggu pelanggan tersisa pulang sebelum laporan laba harian muncul).
  - Indikator mood (*senang*, *biasa*, *kesal*) mengikuti sisa kesabaran pelanggan saat mengantre.

## Sistem Upgrade

| Kategori | Fungsi |
| :--- | :--- |
| **Menu Minuman & Makanan** | Membuka menu baru dan menaikkan harga jual (Lv. 1–5) |
| **Mesin Kopi** | Memangkas waktu pembuatan **minuman** (hingga `-60%`) & menaikkan *tap boost* |
| **Microwave / Oven** | Memangkas waktu pemanasan **makanan** (hingga `-60%`) & menaikkan *tap boost* |
| **Tambah Meja** | Memperluas kapasitas kedai dari 1 meja (4 kursi) hingga 3 meja (12 kursi) |
| **Promo** | Mempercepat interval kedatangan pelanggan |
| **Tip & Kenyamanan** | Meningkatkan persentase tip dan durasi kesabaran antrean pelanggan |
| **Staf** | Mengklaim koin tip di meja secara otomatis |

## Cara Menjalankan

1. Buka **Godot Engine 4.7+** (*GL Compatibility*).
2. Import atau buka file `project.godot`.
3. Tekan **F5** untuk menjalankan dari scene utama (`scenes/loading_screen.tscn` yang otomatis masuk ke `scenes/main.tscn`).

## Struktur Proyek

```text
Lojikal/
├── assets/    # Sprite karakter, peralatan, menu, animasi, audio, shader, dan UI pixel-art
├── scenes/    # Scene Godot (loading_screen, main, area_duduk, dapur, popup upgrade)
├── scripts/   # Simulasi game_state, kontrol main, audio_manager, save_manager, tema UI, dan popup
├── tests/     # Skrip verifikasi otomatis (headless)
└── icon.png   # Ikon aplikasi game
```
