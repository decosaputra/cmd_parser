# Command Parser (RTL sampai GDSII)

Tugas Mandiri Aplikasi Sistem Digital - subsistem UART Command Interface
Deco Zahraan Saputra - 101032400150 - TK4805

## Perintah (diakhiri CR/LF)
| Perintah | Fungsi |
|---|---|
| Phh | period 00..FF |
| Dhhh | duty 000..100 |
| E0 / E1 | matikan / hidupkan |

## Isi
`src/` RTL, `tb/` testbench, `quartus/` proyek FPGA, `openlane/` konfigurasi LibreLane, `gds/` layout.
