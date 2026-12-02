# Aset final Lojikal

Sumber aset visual berada di `sprites/final/` dan `ui/` (tidak ada pemotongan/penimpaan file PNG asli).

Jalankan proyek (**F5**) dalam mode **Landscape (`1152×648`)** mulai dari `scenes/loading_screen.tscn` yang otomatis bertransisi ke `scenes/main.tscn` untuk bermain dan berpindah antara **Area Duduk** dan **Dapur**. (F6 hanya menjalankan preview scene yang sedang dibuka.)

## Layer

- Background landscape berada di belakang elemen dunia (`Landscape/BgLandscapeAreaDuduk` dan `Landscape/BgLandscapeCashier`).
- Barista digambar sebelum panel booth (`z_index 10` di Area Duduk, `z_index 1` di Dapur); mesin kopi, microwave, dan etalase berada di `z_index 20`.
- Meja, bangku, pilar, dan pelanggan yang duduk atau masuk ke area meja di Area Duduk berada di `Landscape/DuniaLandscape` dengan `y_sort_enabled = true`. Posisi node berada di titik kaki objek; offset sprite mengangkat gambar ke atas titik tersebut.
- Tombol navigasi, status HUD (`SeatPill`, `ClockPill`, `CoinCounter`, `BrewPanel`, `TapHint`), tombol `Menu`, serta `SettingsButton` (Pengaturan Audio & Reset Progress 2 langkah) berada di `HUD` (`CanvasLayer`) agar terpisah dari dunia game.

## Animasi

Resource `SpriteFrames` di `animations/` memakai `AtlasTexture` langsung dari PNG asli. Margin tiap frame menstabilkan titik kaki; tidak ada gambar asli yang dipotong atau ditimpa.

- `barista.tres`: `idle` (2 frame), `make_drink` (4 frame).
- `pelanggan_duduk.tres`: `sit_front` dan `sit_back` (masing-masing 2 frame).
- `pelanggan.tres`: `idle` dan `walk` untuk arah kanan/depan/belakang serta `sit_front`/`sit_back`. Arah kiri memakai `flip_h`.
- `coin_spin.tres`: `spin` (8 frame) untuk koin tip di atas meja.

Node preview di `DuniaLandscape` (`PelangganBelakang4`, `PelangganDepan3`, `PelangganJalan2`) otomatis disembunyikan oleh `main.gd` saat game dijalankan agar tidak bercampur dengan simulasi.

## Mekanisme Pelanggan

Jalankan project dengan **F5**. Pelanggan datang **secara otomatis setiap 8–11 detik** (acak, dapat dipercepat lewat upgrade Promo hingga **2.6–3.8 detik**) selama masih ada kursi yang kosong. Klik/tap pada area dunia maupun tombol navigasi tidak membuat pelanggan baru.

- Satu simulasi `Simulation` (`scripts/game_state.gd`) di `main.tscn` menyimpan seluruh pelanggan, antrean, fase pembuatan pesanan, saldo koin, progres hari, dan reservasi kursi. Sprite pada kedua view adalah representasi pelanggan yang sama.
- Pelanggan datang dari kanan, maju dari antrean ke booth secara FIFO, menunggu barista menyiapkan pesanan dari **11 menu** (6 minuman + 5 makanan, masing-masing Lv. 1–5; di Dapur pemain bisa tap layar untuk mempercepat proses), lalu berjalan melalui celah meja menuju kursi yang sudah dipesan sejak pelanggan tiba.
- Area Duduk memiliki **1–3 meja** bertahap (4 kursi per meja, maksimal 12 kursi). Saat seluruh kursi yang terbuka sedang dipesan, kedatangan otomatis dilewati hingga ada kursi yang kosong kembali.
- View Dapur menampilkan antrean dan proses pembuatan pesanan yang sama. Pelanggan yang selesai dilayani berjalan ke kiri menuju Area Duduk; pelanggan yang sudah duduk atau keluar tidak digambar di Dapur.
- Pesanan langsung dibayar sesuai harga menu saat selesai dibuat. Setelah duduk selama **8 detik**, pelanggan meninggalkan tip berbasis persentase sesuai mood & level Tip (Lv. 1–5: **10%–30%** saat senang, **5%–15%** saat biasa, **0%** saat kesal) di kursinya dan berjalan pulang; kursinya langsung bebas dipakai pelanggan berikutnya.
- Tap/klik koin tip yang melayang di atas meja pada Area Duduk (atau biarkan Staf mengklaim otomatis) untuk mengambil tip; jika beberapa tip menumpuk di kursi yang sama, tiap klik mengambil satu tip.
- `HUD/CoinCounter` membesar (`pulse`) setiap kali pesanan dibayar atau tip diambil. Tombol **Reset Progress** (konfirmasi 2 langkah di menu Pengaturan) menghapus save lokal dan mereset progres dari awal.
- Durasi dasar dapat diatur lewat node `Simulation` di Inspector: `arrival_interval_min`, `arrival_interval_max`, `first_arrival_seconds`, `arrival_seconds`, `approach_seconds`, `seat_walk_seconds`, `drinking_seconds`, `patience_seconds`, `day_duration_seconds`, dan `operating_cost_rate`.
- Titik jalur berada di `Landscape/JalurPelanggan` pada masing-masing scene (`Masuk`, `Booth`, `Lorong`, `KeMeja` di Dapur; `Meja1Celah`–`Meja3Celah` dan `Meja1Kursi1`–`Meja3Kursi4` di Area Duduk).

## Verifikasi

Jalankan skrip verifikasi headless dari folder project (ganti `godot` dengan path executable console Godot):

- `godot --headless --path . -s res://tests/verify_assets.gd` — memeriksa pemuatan scene landscape, resource `SpriteFrames`, 12 marker kursi, `y_sort_enabled`, dan navigasi.
- `godot --headless --path . -s res://tests/verify_landscape_walk.gd` — memeriksa batas gerak sprite preview jalan pada 3 skala.
- `godot --headless --path . -s res://tests/verify_gameplay.gd` — memeriksa siklus lengkap pelanggan, FIFO barista, kapasitas kursi unik, rute celah meja, pembayaran, tip, dan reset.
- `godot --headless --path . -s res://tests/verify_auto_arrivals.gd` — memeriksa kedatangan otomatis, sinkronisasi kedua view, perilaku saat penuh, dan resume saat kursi kosong.
- `godot --headless --path . -s res://tests/verify_gameplay_input.gd` — memeriksa input mouse/touch pada tip coin, klik world/navigasi tidak spawn pelanggan, Pengaturan, dan animasi pulse `CoinCounter`.
- `godot --headless --path . -s res://tests/verify_menu_upgrade.gd` — memeriksa order bubble, tab popup upgrade, soft gating, etalase dinamis, dan reset.
- `godot --headless --path . -s res://tests/verify_progression.gd` — memeriksa upgrade mesin kopi/microwave, tambah meja, mood & kesabaran, soft closing, promo, kenyamanan, staf, pause Pengaturan, dan biaya operasional.
- `godot --headless --path . -s res://tests/verify_audio.gd` — memeriksa stream audio, loop, ambience Dapur/Area Duduk, SFX, slider Pengaturan, dan persistensi audio.
- `godot --headless --path . -s res://tests/verify_save_load.gd` — memeriksa penyimpanan/pemuatan JSON lokal (termasuk tip tertunda & biaya operasional) serta Reset Progress 2 langkah.
- `godot --headless --path . -s res://tests/verify_loading_screen.gd` — memeriksa shader blur 2-pass, progress bar, dan threaded loading ke `main.tscn`.
