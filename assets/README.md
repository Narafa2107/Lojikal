# Aset final Lojikal

Sumber: `/home/nara/Documents/Komgraf/final assets/`. Seluruh 13 PNG disalin tanpa perubahan ke `sprites/final/`.

Jalankan `scenes/main.tscn` (F5) untuk berpindah Area Duduk dan Dapur. F6 menjalankan scene yang sedang dibuka.

## Layer

- Background berada pada z_index -100.
- Barista digambar sebelum PanelBooth (z_index 10); mesin dan etalase di z_index 20.
- Meja, empat bangku (2 × 2), dan pelanggan Area Duduk berada di Dunia dengan y_sort_enabled. Posisi node berada di kaki objek; offset sprite mengangkat gambar ke atas titik tersebut.
- Menu Dapur adalah dekorasi dinding. Meja panjang dan dua kursi adalah tiga objek terpisah.
- Dua pilar depan memakai `sprites/final/pillar.png` dari paket `assets/lojikal_v3/props/pillar.png`. Node PilarKiri dan PilarKanan ikut y-sort dengan titik di dasar pilar. Pilar belakang dan tangga tetap bagian background final.
- Tombol navigasi berada di CanvasLayer agar terpisah dari dunia.

## Animasi

Resource SpriteFrames di `animations/` memakai AtlasTexture langsung dari PNG asli. Margin tiap frame menstabilkan titik kaki; tidak ada gambar asli yang dipotong atau ditimpa.

- `barista.tres`: idle (2 frame), make_drink (4 frame).
- `pelanggan_duduk.tres`: sit_front dan sit_back (masing-masing 2 frame).
- `pelanggan.tres`: idle dan walk untuk arah kanan/depan/belakang serta sit_front/sit_back. Arah kiri memakai flip_h.

Barista dan pelanggan duduk otomatis beranimasi sebagai preview visual. PelangganJalan berjalan bolak-balik di jalur bawah pada Y=550, dengan animasi empat frame dan flip_h saat berbalik. Pilih Dunia/PelangganJalan untuk mengatur Speed, Left Limit, Right Limit lewat Inspector; Position Y mengubah tinggi jalurnya. Posisi, skala, dan animasi bisa diubah lewat Inspector.

Mekanisme tap, antrean kopi, dan reservasi 12 kursi sekarang aktif saat menjalankan Main (F5). Saldo bertambah 20 koin saat kopi selesai dibuat. Setelah duduk selama 5 detik, pelanggan meninggalkan tip dan berjalan keluar.

## Verifikasi

Jalankan `godot --headless --path . --script res://tests/verify_assets.gd` dari folder project (atau ganti `godot` dengan lokasi executable). Memeriksa pemuatan scene, resource frame, empat bangku, layer booth, navigasi bolak-balik, keberadaan pilar, serta arah dan batas gerak pelanggan.


## Mekanisme pelanggan (30 November 2026)

Jalankan project dengan **F5**. Klik kiri atau tap area game untuk satu pelanggan baru. Tombol navigasi tidak membuat pelanggan baru.

- Satu simulasi `Simulation` di `main.tscn` menyimpan pelanggan, antrean, fase kopi, dan reservasi kursi. Sprite pada kedua view adalah representasi pelanggan yang sama.
- Pelanggan datang dari kanan, maju dari antrean ke booth, menunggu barista membuat kopi, lalu berjalan ke kursi yang dipesan. Beberapa pelanggan dapat datang, mengantre, dan berjalan ke meja secara bersamaan; satu barista membuat satu kopi setiap saat.
- Area Duduk memakai tiga meja yang ada, dengan dua tempat duduk di bangku belakang dan dua di bangku depan tiap meja. Kursi dipesan sejak pelanggan dibuat sehingga tap cepat tidak menyebabkan kursi ganda. Saat 12 kursi dipesan, pelanggan berikutnya bisa masuk begitu satu kursi kosong.
- View Dapur menampilkan antrean dan kopi yang sama. Pelanggan yang selesai dilayani berjalan ke kiri menuju Area Duduk; pelanggan yang sudah duduk tidak digambar di Dapur karena meja Area Duduk berada di luar kamera Dapur.
- Setiap pelanggan duduk 5 detik sejak tiba di kursi. Saat ia beranjak pulang, kursinya bisa dipakai lagi. Tap koin yang melayang di atas meja di Area Duduk untuk menerima tip acak 5–10 koin. Jika beberapa tip tertinggal di kursi yang sama, setiap tap mengambil satu tip.
- Panel saldo di kedua view memakai versi sprite siap game dari `placeholderCoin.png` dan `coinAnimation.png`. Ikon di dalam panel membesar dan kembali ke ukuran semula setiap kali kopi dibayar atau tip diambil. Tombol **Ulangi** memulai sesi baru dengan saldo nol dan kursi kosong.
- Durasi dapat diubah lewat node Simulation di Inspector: Arrival Seconds, Approach Seconds, Coffee Seconds, Seat Walk Seconds, dan Drinking Seconds.
- Titik jalur dapat diubah di `Landscape/JalurPelanggan` pada masing-masing scene: Masuk, Booth, Lorong, KeMeja (Dapur), serta Meja1Kursi1 sampai Meja3Kursi4 (Area Duduk). Marker kursi adalah posisi kaki pelanggan duduk.
- Scene Area Duduk/Dapur menyimpan layout aset; Main menyiapkan rendering dan simulasi. F6 pada scene dekor saja tidak menjalankan mekanisme pelanggan.

Verifikasi mekanisme: `godot --headless --path . --script res://tests/verify_gameplay.gd`. Memeriksa tap, pencegahan input sentuh ganda, paralel antar fase, sinkronisasi view, FIFO kopi, 12 reservasi unik, semua rute sampai duduk, dan reset.
