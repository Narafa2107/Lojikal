# Aset final Lojikal

Sumber aset visual berada di `sprites/final/` dan `ui/` (tidak ada pemotongan/penimpaan file PNG asli).

Jalankan `scenes/main.tscn` (**F5**) dalam mode **Landscape (`1152×648`)** untuk bermain dan berpindah antara **Area Duduk** dan **Dapur**. (F6 hanya menjalankan preview scene yang sedang dibuka.)

## Layer

- Background landscape berada di belakang elemen dunia (`Landscape/BgLandscapeAreaDuduk` dan `Landscape/BgLandscapeCashier`).
- Barista digambar sebelum panel booth (`z_index 10` di Area Duduk, `z_index 1` di Dapur); mesin kopi dan etalase berada di `z_index 20`.
- Meja, bangku, pilar, dan pelanggan yang duduk atau masuk ke area meja di Area Duduk berada di `Landscape/DuniaLandscape` dengan `y_sort_enabled = true`. Posisi node berada di titik kaki objek; offset sprite mengangkat gambar ke atas titik tersebut.
- Tombol navigasi, status HUD, penghitung koin, dan tombol `Ulangi` berada di `HUD` (`CanvasLayer`) agar terpisah dari dunia game.

## Animasi

Resource `SpriteFrames` di `animations/` memakai `AtlasTexture` langsung dari PNG asli. Margin tiap frame menstabilkan titik kaki; tidak ada gambar asli yang dipotong atau ditimpa.

- `barista.tres`: `idle` (2 frame), `make_drink` (4 frame).
- `pelanggan_duduk.tres`: `sit_front` dan `sit_back` (masing-masing 2 frame).
- `pelanggan.tres`: `idle` dan `walk` untuk arah kanan/depan/belakang serta `sit_front`/`sit_back`. Arah kiri memakai `flip_h`.
- `coin_spin.tres`: `spin` (8 frame) untuk koin tip di atas meja.

Node preview di `DuniaLandscape` (`PelangganBelakang4`, `PelangganDepan3`, `PelangganJalan2`) otomatis disembunyikan oleh `main.gd` saat game dijalankan agar tidak bercampur dengan simulasi.

## Mekanisme Pelanggan

Jalankan project dengan **F5**. Pelanggan datang **secara otomatis setiap 5–7 detik** (acak) selama masih ada kursi yang kosong. Klik/tap pada area dunia maupun tombol navigasi tidak membuat pelanggan baru.

- Satu simulasi `Simulation` (`scripts/game_state.gd`) di `main.tscn` menyimpan seluruh pelanggan, antrean, fase pembuatan kopi, saldo koin, dan reservasi 12 kursi. Sprite pada kedua view adalah representasi pelanggan yang sama.
- Pelanggan datang dari kanan, maju dari antrean ke booth secara FIFO, menunggu barista membuat kopi, lalu berjalan melalui celah meja menuju kursi yang sudah dipesan sejak pelanggan tiba. Beberapa pelanggan dapat datang, mengantre, dan berjalan secara bersamaan; satu barista membuat satu kopi per waktu.
- Area Duduk memakai 3 meja (masing-masing 2 bangku belakang + 2 bangku depan = 12 kursi). Saat seluruh 12 kursi dipesan, kedatangan otomatis dilewati hingga ada kursi yang kosong kembali.
- View Dapur menampilkan antrean dan proses pembuatan kopi yang sama. Pelanggan yang selesai dilayani berjalan ke kiri menuju Area Duduk; pelanggan yang sudah duduk atau keluar tidak digambar di Dapur.
- Kopi langsung dibayar **20 koin** saat selesai dibuat. Setelah duduk selama **5 detik**, pelanggan meninggalkan tip acak **5–10 koin** di kursinya dan berjalan pulang; kursinya langsung bebas dipakai pelanggan berikutnya.
- Tap/klik koin tip yang melayang di atas kursi di Area Duduk untuk mengklaim tip (jika beberapa tip menumpuk di kursi yang sama, tiap klik mengambil satu tip).
- `HUD/CoinCounter` membesar (`pulse`) setiap kali kopi dibayar atau tip diambil. Tombol **Ulangi** mereset sesi ke saldo 0 dan seluruh kursi kosong.
- Durasi fase dapat diatur lewat node `Simulation` di Inspector: `arrival_interval_min`, `arrival_interval_max`, `arrival_seconds`, `approach_seconds`, `coffee_seconds`, `seat_walk_seconds`, dan `drinking_seconds`.
- Titik jalur berada di `Landscape/JalurPelanggan` pada masing-masing scene (`Masuk`, `Booth`, `Lorong`, `KeMeja` di Dapur; `Meja1Celah`–`Meja3Celah` dan `Meja1Kursi1`–`Meja3Kursi4` di Area Duduk).

## Verifikasi

Jalankan skrip verifikasi headless dari folder project (ganti `godot` dengan path executable console Godot):

- `godot --headless --path . --script res://tests/verify_assets.gd` — memeriksa pemuatan scene landscape, resource `SpriteFrames`, 12 marker kursi, `y_sort_enabled`, dan navigasi.
- `godot --headless --path . --script res://tests/verify_landscape_walk.gd` — memeriksa batas gerak sprite preview jalan pada 3 skala.
- `godot --headless --path . --script res://tests/verify_gameplay.gd` — memeriksa siklus lengkap pelanggan, FIFO barista, kapasitas 12 kursi unik, rute celah meja, pembayaran kopi, tip 5–10 koin, dan reset.
- `godot --headless --path . --script res://tests/verify_auto_arrivals.gd` — memeriksa kedatangan otomatis 5–7 detik, sinkronisasi kedua view, perilaku saat penuh, dan resume saat kursi kosong.
- `godot --headless --path . --script res://tests/verify_gameplay_input.gd` — memeriksa input mouse/touch pada tip coin, klik world/navigasi tidak spawn pelanggan, dan animasi pulse `CoinCounter`.
