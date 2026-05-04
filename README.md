# 🖧 Samba Server Auto-Installer untuk Debian (VM)

Repositori ini menyediakan script otomasi Bash untuk menginstal dan mengonfigurasi **Samba Server** secara lengkap di sistem Debian/Ubuntu. Cocok digunakan pada lingkungan Virtual Machine (VirtualBox, VMware, dll.) untuk berbagi file antara Linux dan Windows/Client lain di jaringan lokal.

---

## ✨ Fitur Utama

- ✅ Update system otomatis sebelum instalasi
- ✅ Instalasi paket `samba` dan `samba-common-bin`
- ✅ Backup otomatis file konfigurasi `smb.conf` asli
- ✅ Pembuatan folder sharing dengan permission yang sesuai
- ✅ Konfigurasi share publik (guest) **dan** share berbasis user
- ✅ Pembuatan Samba user secara interaktif
- ✅ Restart service otomatis setelah konfigurasi
- ✅ Output berwarna (hijau = sukses, merah = error)
- ✅ **Idempotent** — aman dijalankan berkali-kali

---

## 📋 Prasyarat

| Syarat | Keterangan |
|--------|------------|
| **OS** | Debian 10/11/12 atau Ubuntu 20.04+ |
| **Hak Akses** | Harus dijalankan sebagai **root** atau menggunakan `sudo` |
| **Koneksi Internet** | Diperlukan untuk mengunduh paket dari repository |
| **Git** | Terinstal di sistem (`apt install git`) |

> ⚠️ **PENTING:** Script ini **wajib** dijalankan dengan hak akses root/sudo. Tanpa hak akses tersebut, instalasi dan konfigurasi tidak dapat dilakukan.

---

## 🚀 Cara Penggunaan

### Langkah 1 — Clone Repositori

```bash
git clone https://github.com/username/samba-auto-debian.git
```

### Langkah 2 — Masuk ke Direktori Proyek

```bash
cd samba-auto-debian
```

### Langkah 3 — Berikan Izin Eksekusi pada Script

```bash
chmod +x install_samba.sh
```

### Langkah 4 — Jalankan Script sebagai Root / dengan Sudo

```bash
# Opsi A: Jalankan langsung sebagai root
sudo ./install_samba.sh

# Opsi B: Jika sudah login sebagai root
./install_samba.sh
```

### Langkah 5 — Ikuti Prompt Interaktif

Script akan meminta Anda untuk memasukkan:
- **Username** Samba baru
- **Password** untuk user tersebut

### Langkah 6 — Akses dari Windows / Client

Setelah selesai, script menampilkan alamat IP server. Gunakan alamat tersebut di Windows Explorer:

```
\\<IP_SERVER>\shared-public    ← Akses tanpa password (guest)
\\<IP_SERVER>\shared-user      ← Akses dengan username & password
```

---

## 📁 Struktur Repositori

```
samba-auto-debian/
├── README.md           # Dokumentasi ini
└── install_samba.sh    # Script utama instalasi & konfigurasi
```

---

## 🗂️ Folder yang Dibuat oleh Script

| Folder | Keterangan |
|--------|------------|
| `/home/sambauser/shared/public` | Folder share publik (dapat diakses tanpa password) |
| `/home/sambauser/shared/private` | Folder share privat (memerlukan autentikasi user) |

---

## 🔧 Konfigurasi yang Diterapkan

Script secara otomatis menambahkan dua entri share ke `/etc/samba/smb.conf`:

```ini
[shared-public]
   path = /home/sambauser/shared/public
   browseable = yes
   writable = yes
   guest ok = yes
   read only = no

[shared-user]
   path = /home/sambauser/shared/private
   browseable = yes
   writable = yes
   guest ok = no
   valid users = <username_yang_anda_buat>
   read only = no
```

---

## 🛡️ Catatan Keamanan

- Folder `public` menggunakan permission `777` dan dapat diakses oleh siapa saja di jaringan. **Jangan gunakan di jaringan publik/produksi.**
- Folder `private` hanya bisa diakses oleh user Samba yang terdaftar.
- Backup konfigurasi asli disimpan di `/etc/samba/smb.conf.bak.<timestamp>`.

---

## 📝 Lisensi

MIT License — bebas digunakan dan dimodifikasi untuk keperluan pribadi maupun edukasi.
