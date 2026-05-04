#!/bin/bash
# ==============================================================================
#  install_samba.sh
#  Skrip otomasi instalasi dan konfigurasi Samba Server di Debian/Ubuntu
#  Versi    : 1.0
#  Penulis  : Samba Auto Installer
#  Lisensi  : MIT
# ==============================================================================
# IDEMPOTENT: Skrip ini aman dijalankan berkali-kali tanpa merusak konfigurasi
#             yang sudah ada sebelumnya.
# ==============================================================================

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 0: DEFINISI WARNA TERMINAL
# Menggunakan kode ANSI escape untuk memberi warna pada output terminal
# ──────────────────────────────────────────────────────────────────────────────
RED='\033[0;31m'       # Merah   → digunakan untuk pesan error / gagal
GREEN='\033[0;32m'     # Hijau   → digunakan untuk pesan sukses / berhasil
YELLOW='\033[1;33m'    # Kuning  → digunakan untuk pesan peringatan / info
BLUE='\033[0;34m'      # Biru    → digunakan untuk header / judul bagian
CYAN='\033[0;36m'      # Cyan    → digunakan untuk informasi detail
NC='\033[0m'           # No Color → mereset warna ke default terminal

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 1: FUNGSI-FUNGSI PEMBANTU (HELPER FUNCTIONS)
# ──────────────────────────────────────────────────────────────────────────────

# Fungsi: mencetak pesan sukses berwarna hijau dengan ikon centang
print_success() {
    echo -e "${GREEN}[✔] $1${NC}"
}

# Fungsi: mencetak pesan error berwarna merah dengan ikon silang
print_error() {
    echo -e "${RED}[✘] $1${NC}"
}

# Fungsi: mencetak pesan peringatan berwarna kuning dengan ikon seru
print_warning() {
    echo -e "${YELLOW}[!] $1${NC}"
}

# Fungsi: mencetak pesan informasi berwarna cyan dengan ikon panah
print_info() {
    echo -e "${CYAN}[→] $1${NC}"
}

# Fungsi: mencetak header bagian berwarna biru dengan garis pembatas
print_header() {
    echo ""
    echo -e "${BLUE}══════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}══════════════════════════════════════════════════${NC}"
}

# Fungsi: memeriksa apakah perintah terakhir berhasil (exit code = 0)
# Jika gagal, tampilkan pesan error dan hentikan skrip
check_status() {
    if [ $? -ne 0 ]; then
        print_error "$1"
        exit 1  # Hentikan skrip dengan kode error
    fi
}

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 2: PEMERIKSAAN HAK AKSES ROOT
# Samba memerlukan hak akses root untuk instalasi dan konfigurasi
# ──────────────────────────────────────────────────────────────────────────────
print_header "📋 PEMERIKSAAN PRASYARAT"

# $EUID adalah variabel built-in Bash yang menyimpan Effective User ID
# Nilai 0 berarti root; nilai lain berarti pengguna biasa
if [ "$EUID" -ne 0 ]; then
    print_error "Skrip ini harus dijalankan sebagai ROOT atau dengan SUDO."
    print_info  "Coba jalankan: sudo ./install_samba.sh"
    exit 1  # Keluar dengan kode error
fi

print_success "Hak akses root terverifikasi."

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 3: DEFINISI VARIABEL KONFIGURASI GLOBAL
# Semua path dan nama dapat diubah di bagian ini sesuai kebutuhan
# ──────────────────────────────────────────────────────────────────────────────

# Direktori utama untuk semua folder sharing Samba
SAMBA_BASE_DIR="/home/sambauser/shared"

# Subdirektori untuk share publik (tanpa autentikasi)
SAMBA_PUBLIC_DIR="${SAMBA_BASE_DIR}/public"

# Subdirektori untuk share privat (dengan autentikasi user)
SAMBA_PRIVATE_DIR="${SAMBA_BASE_DIR}/private"

# Path ke file konfigurasi utama Samba
SMB_CONF="/etc/samba/smb.conf"

# Timestamp untuk penamaan file backup (format: YYYYMMDD_HHMMSS)
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")

# Path file backup konfigurasi lama
SMB_CONF_BACKUP="${SMB_CONF}.bak.${TIMESTAMP}"

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 4: UPDATE PACKAGE LIST SISTEM
# Memastikan package manager memiliki data repository terbaru
# ──────────────────────────────────────────────────────────────────────────────
print_header "🔄 LANGKAH 1: UPDATE SISTEM"

print_info "Memperbarui daftar paket (apt update)..."

# apt-get update: memperbarui indeks paket dari semua repository yang dikonfigurasi
# -qq: mode quiet (output minimal) agar terminal tidak terlalu ramai
apt-get update -qq
check_status "Gagal melakukan update package list. Periksa koneksi internet Anda."

print_success "Daftar paket berhasil diperbarui."

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 5: INSTALASI PAKET SAMBA
# Idempotent: apt-get install aman dijalankan ulang; tidak akan reinstall jika sudah ada
# ──────────────────────────────────────────────────────────────────────────────
print_header "📦 LANGKAH 2: INSTALASI SAMBA"

print_info "Menginstal paket samba dan samba-common-bin..."

# apt-get install: menginstal paket beserta dependensinya
# -y: otomatis menjawab "yes" untuk semua konfirmasi
# -qq: mode quiet untuk output minimal
# samba          → paket utama server Samba (smbd, nmbd)
# samba-common-bin → utilitas Samba seperti smbpasswd, testparm, dll.
apt-get install -y -qq samba samba-common-bin
check_status "Gagal menginstal Samba. Periksa koneksi internet dan repository Anda."

print_success "Samba dan samba-common-bin berhasil diinstal."

# Verifikasi instalasi dengan mengecek versi Samba yang terinstal
SAMBA_VERSION=$(smbd --version 2>/dev/null | awk '{print $2}')
print_info "Versi Samba terdeteksi: ${SAMBA_VERSION}"

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 6: BACKUP FILE KONFIGURASI SAMBA ASLI
# Idempotent: hanya backup jika file smb.conf asli belum pernah di-backup
# ──────────────────────────────────────────────────────────────────────────────
print_header "💾 LANGKAH 3: BACKUP KONFIGURASI"

# Periksa apakah file konfigurasi asli ada
if [ -f "$SMB_CONF" ]; then
    # Periksa apakah sudah ada marker konfigurasi kita di smb.conf
    # Ini memastikan kita tidak membackup file yang sudah kita modifikasi
    if ! grep -q "# === AUTO-CONFIGURED BY install_samba.sh ===" "$SMB_CONF" 2>/dev/null; then
        # cp: menyalin file konfigurasi asli ke path backup
        cp "$SMB_CONF" "$SMB_CONF_BACKUP"
        check_status "Gagal membuat backup konfigurasi Samba."
        print_success "Backup konfigurasi asli disimpan di: ${SMB_CONF_BACKUP}"
    else
        print_warning "Konfigurasi sudah pernah dimodifikasi sebelumnya. Backup dilewati."
    fi
else
    print_warning "File smb.conf tidak ditemukan. Akan dibuat konfigurasi baru."
fi

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 7: PEMBUATAN FOLDER SHARING DAN PENGATURAN PERMISSION
# Idempotent: mkdir -p tidak error jika direktori sudah ada
# ──────────────────────────────────────────────────────────────────────────────
print_header "📁 LANGKAH 4: PEMBUATAN FOLDER SHARING"

print_info "Membuat struktur direktori sharing di ${SAMBA_BASE_DIR}..."

# mkdir -p: membuat direktori beserta direktori parent-nya jika belum ada
# Tidak akan error jika direktori sudah ada (idempotent)
mkdir -p "$SAMBA_PUBLIC_DIR"
check_status "Gagal membuat direktori public: ${SAMBA_PUBLIC_DIR}"

mkdir -p "$SAMBA_PRIVATE_DIR"
check_status "Gagal membuat direktori private: ${SAMBA_PRIVATE_DIR}"

print_success "Direktori sharing berhasil dibuat."

# Mengatur permission folder public ke 777 (rwxrwxrwx)
# 777: semua pengguna (owner, group, others) dapat read/write/execute
# Diperlukan agar guest user bisa menulis ke folder public
chmod 777 "$SAMBA_PUBLIC_DIR"
check_status "Gagal mengatur permission folder public."

print_success "Permission folder public diatur ke 777."

# Mengatur permission folder private ke 770 (rwxrwx---)
# 770: hanya owner dan group yang dapat akses (others tidak bisa)
chmod 770 "$SAMBA_PRIVATE_DIR"
check_status "Gagal mengatur permission folder private."

print_success "Permission folder private diatur ke 770."

# Membuat file sambat test di folder public sebagai penanda
# -f: periksa apakah file sudah ada (idempotent)
if [ ! -f "${SAMBA_PUBLIC_DIR}/README_SAMBA.txt" ]; then
    # Menulis konten ke file informasi di folder share publik
    cat > "${SAMBA_PUBLIC_DIR}/README_SAMBA.txt" << 'EOF'
Selamat datang di Samba Share!
================================
Folder ini dapat diakses dan ditulis oleh semua pengguna di jaringan.
Dikonfigurasi secara otomatis oleh install_samba.sh
EOF
    print_success "File README_SAMBA.txt dibuat di folder public."
fi

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 8: KONFIGURASI OTOMATIS smb.conf
# Menambahkan entri share [shared-public] dan [shared-user] ke smb.conf
# Idempotent: cek marker sebelum menambahkan konfigurasi
# ──────────────────────────────────────────────────────────────────────────────
print_header "⚙️  LANGKAH 5: KONFIGURASI smb.conf"

# Periksa apakah konfigurasi kita sudah ada di smb.conf (untuk idempotency)
if grep -q "\[shared-public\]" "$SMB_CONF" 2>/dev/null; then
    print_warning "Konfigurasi share sudah ada di smb.conf. Melewati penulisan ulang."
else
    print_info "Menambahkan konfigurasi share ke ${SMB_CONF}..."

    # Menggunakan here-document (<<) untuk menulis blok konfigurasi ke smb.conf
    # >> : append (menambahkan ke akhir file tanpa menghapus konten sebelumnya)
    # tee -a: menulis ke file sekaligus menampilkan ke stdout
    tee -a "$SMB_CONF" > /dev/null << EOF

# === AUTO-CONFIGURED BY install_samba.sh === $(date)
# ─────────────────────────────────────────────────────
# SHARE PUBLIK: Dapat diakses tanpa username/password (guest)
# ─────────────────────────────────────────────────────
[shared-public]
   comment         = Public Shared Folder (No Password Required)
   path            = ${SAMBA_PUBLIC_DIR}
   browseable      = yes
   writable        = yes
   guest ok        = yes
   read only       = no
   create mask     = 0777
   directory mask  = 0777
   force user      = nobody

# ─────────────────────────────────────────────────────
# SHARE PRIVAT: Hanya dapat diakses dengan username dan password Samba
# ─────────────────────────────────────────────────────
[shared-user]
   comment         = Private Shared Folder (Password Required)
   path            = ${SAMBA_PRIVATE_DIR}
   browseable      = yes
   writable        = yes
   guest ok        = no
   read only       = no
   create mask     = 0770
   directory mask  = 0770
EOF
    check_status "Gagal menulis konfigurasi ke smb.conf."
    print_success "Konfigurasi share berhasil ditambahkan ke smb.conf."
fi

# Validasi konfigurasi dengan testparm (alat bawaan Samba untuk cek sintaks)
# 2>/dev/null: sembunyikan output peringatan ke stderr agar tidak mengganggu
print_info "Memvalidasi sintaks konfigurasi smb.conf dengan testparm..."
testparm -s "$SMB_CONF" > /dev/null 2>&1
check_status "Konfigurasi smb.conf memiliki error. Periksa file konfigurasi secara manual."
print_success "Sintaks konfigurasi smb.conf valid."

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 9: SETUP USER SAMBA SECARA INTERAKTIF
# Meminta input username dan password dari pengguna
# Idempotent: cek apakah user sudah ada sebelum membuat baru
# ──────────────────────────────────────────────────────────────────────────────
print_header "👤 LANGKAH 6: SETUP USER SAMBA"

echo ""
echo -e "${YELLOW}  Anda akan diminta memasukkan username dan password${NC}"
echo -e "${YELLOW}  untuk akun Samba baru. Akun ini digunakan untuk${NC}"
echo -e "${YELLOW}  mengakses folder [shared-user] dari Windows/Client.${NC}"
echo ""

# Meminta input username dari pengguna
# -p: menampilkan prompt teks sebelum menerima input
# -r: menonaktifkan interpretasi backslash (raw input)
read -r -p "$(echo -e ${CYAN}[?]${NC} Masukkan username Samba baru: )" SAMBA_USERNAME

# Validasi: username tidak boleh kosong
if [ -z "$SAMBA_USERNAME" ]; then
    print_error "Username tidak boleh kosong!"
    exit 1
fi

# Validasi: username hanya boleh mengandung karakter alfanumerik dan underscore/hyphen
if ! [[ "$SAMBA_USERNAME" =~ ^[a-zA-Z0-9_-]+$ ]]; then
    print_error "Username hanya boleh mengandung huruf, angka, underscore (_), atau hyphen (-)."
    exit 1
fi

# Periksa apakah user Linux (system user) untuk Samba sudah ada
# id: memeriksa apakah user dengan nama tersebut ada di sistem
if id "$SAMBA_USERNAME" &>/dev/null; then
    print_warning "User Linux '${SAMBA_USERNAME}' sudah ada di sistem. Melewati pembuatan user Linux."
else
    # useradd: membuat user Linux baru
    # -M: jangan buat home directory
    # -s /sbin/nologin: user tidak bisa login ke shell (hanya untuk Samba)
    useradd -M -s /sbin/nologin "$SAMBA_USERNAME"
    check_status "Gagal membuat user Linux: ${SAMBA_USERNAME}"
    print_success "User Linux '${SAMBA_USERNAME}' berhasil dibuat (no-login shell)."
fi

# Periksa apakah user sudah terdaftar di database Samba
# pdbedit -L: menampilkan daftar semua user Samba yang terdaftar
if pdbedit -L 2>/dev/null | grep -q "^${SAMBA_USERNAME}:"; then
    print_warning "User Samba '${SAMBA_USERNAME}' sudah terdaftar. Melewati pembuatan user Samba."
    print_info "Jika ingin reset password, jalankan: sudo smbpasswd ${SAMBA_USERNAME}"
else
    print_info "Mendaftarkan user '${SAMBA_USERNAME}' ke database Samba..."
    echo ""
    echo -e "${YELLOW}  Masukkan password untuk user Samba '${SAMBA_USERNAME}':${NC}"

    # smbpasswd -a: menambahkan user baru ke database Samba dan mengatur passwordnya
    # User akan diminta memasukkan password dua kali (konfirmasi) secara interaktif
    smbpasswd -a "$SAMBA_USERNAME"
    check_status "Gagal mendaftarkan user Samba. Password mungkin tidak cocok atau ada error lain."
    print_success "User Samba '${SAMBA_USERNAME}' berhasil didaftarkan."
fi

# Perbarui konfigurasi smb.conf untuk menambahkan valid users di [shared-user]
# Cek apakah valid users untuk user ini sudah ada di konfigurasi
if ! grep -q "valid users = ${SAMBA_USERNAME}" "$SMB_CONF" 2>/dev/null; then
    # sed: mengganti placeholder atau menambahkan valid users di blok [shared-user]
    # Menambahkan baris valid users setelah baris "guest ok = no" di blok shared-user
    sed -i "/\[shared-user\]/,/^\[/ s/guest ok.*= no/guest ok        = no\n   valid users     = ${SAMBA_USERNAME}/" "$SMB_CONF"
    print_success "User '${SAMBA_USERNAME}' ditambahkan sebagai valid user di [shared-user]."
fi

# Atur kepemilikan folder private ke user Samba yang baru dibuat
# chown: mengubah owner dan group dari direktori
chown -R "${SAMBA_USERNAME}:${SAMBA_USERNAME}" "$SAMBA_PRIVATE_DIR" 2>/dev/null || true
print_info "Kepemilikan folder private diatur ke user: ${SAMBA_USERNAME}"

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 10: KONFIGURASI FIREWALL (OPSIONAL)
# Membuka port Samba di UFW jika firewall aktif
# ──────────────────────────────────────────────────────────────────────────────
print_header "🔥 LANGKAH 7: KONFIGURASI FIREWALL"

# ufw status: memeriksa apakah UFW (Uncomplicated Firewall) aktif atau tidak
UFW_STATUS=$(ufw status 2>/dev/null | head -1)

if echo "$UFW_STATUS" | grep -q "active"; then
    print_info "UFW aktif. Membuka port Samba (445/tcp dan 139/tcp)..."
    # ufw allow: menambahkan aturan izin untuk profil aplikasi Samba
    ufw allow Samba > /dev/null 2>&1
    print_success "Port Samba berhasil dibuka di firewall UFW."
else
    print_warning "UFW tidak aktif atau tidak terinstal. Konfigurasi firewall dilewati."
    print_info "Pastikan port 445 (SMB) dan 139 (NetBIOS) dapat diakses dari jaringan."
fi

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 11: RESTART SERVICE SAMBA
# Menerapkan semua perubahan konfigurasi dengan merestart service smbd dan nmbd
# ──────────────────────────────────────────────────────────────────────────────
print_header "🔁 LANGKAH 8: RESTART SERVICE SAMBA"

print_info "Merestart service smbd (File Sharing Daemon)..."

# systemctl restart: menghentikan lalu memulai ulang service
# smbd: daemon utama Samba untuk melayani koneksi file sharing SMB/CIFS
systemctl restart smbd
check_status "Gagal merestart service smbd."
print_success "Service smbd berhasil direstart."

print_info "Merestart service nmbd (NetBIOS Name Server)..."

# nmbd: daemon Samba untuk resolusi nama NetBIOS (agar komputer terlihat di jaringan)
systemctl restart nmbd
# nmbd mungkin tidak ada di semua instalasi, jadi tidak check_status di sini
if [ $? -eq 0 ]; then
    print_success "Service nmbd berhasil direstart."
else
    print_warning "Service nmbd tidak dapat direstart (mungkin tidak terinstal — ini normal)."
fi

# Aktifkan Samba agar auto-start saat sistem boot
# systemctl enable: membuat symlink service di direktori systemd
systemctl enable smbd > /dev/null 2>&1
print_success "Samba dikonfigurasi untuk start otomatis saat boot."

# ──────────────────────────────────────────────────────────────────────────────
# BAGIAN 12: TAMPILKAN STATUS AKHIR DAN INFORMASI AKSES
# Menampilkan ringkasan hasil instalasi dan cara akses dari Windows/Client
# ──────────────────────────────────────────────────────────────────────────────
print_header "📊 STATUS AKHIR INSTALASI"

# Memeriksa status service smbd menggunakan systemctl is-active
# is-active: mengembalikan "active" jika service berjalan, atau "inactive"/"failed"
SMBD_STATUS=$(systemctl is-active smbd 2>/dev/null)

if [ "$SMBD_STATUS" = "active" ]; then
    print_success "Service smbd sedang BERJALAN (status: ${SMBD_STATUS})"
else
    print_error "Service smbd TIDAK berjalan (status: ${SMBD_STATUS})"
    print_info "Coba periksa log dengan: sudo journalctl -u smbd -n 50"
fi

# Mendapatkan alamat IP server secara otomatis
# hostname -I: menampilkan semua IP yang terikat ke interface jaringan
# awk '{print $1}': mengambil IP pertama dari daftar
SERVER_IP=$(hostname -I 2>/dev/null | awk '{print $1}')

# Jika hostname -I gagal, coba cara alternatif dengan ip command
if [ -z "$SERVER_IP" ]; then
    # ip route get: mendapatkan IP yang digunakan untuk rute ke internet
    SERVER_IP=$(ip route get 8.8.8.8 2>/dev/null | awk '{print $7; exit}')
fi

# Jika masih kosong, tampilkan placeholder
if [ -z "$SERVER_IP" ]; then
    SERVER_IP="<Tidak terdeteksi - jalankan: hostname -I>"
fi

# ──────────────────────────────────────────────────────────────────────────────
# TAMPILAN RINGKASAN AKHIR (SUMMARY BOX)
# ──────────────────────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║        🎉  SAMBA SERVER BERHASIL DIKONFIGURASI  🎉       ║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║${NC}                                                          ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  ${CYAN}📍 Alamat IP Server   :${NC} ${YELLOW}${SERVER_IP}${NC}"
echo -e "${GREEN}║${NC}  ${CYAN}👤 Username Samba     :${NC} ${YELLOW}${SAMBA_USERNAME}${NC}"
echo -e "${GREEN}║${NC}  ${CYAN}⚙️  Status Service     :${NC} ${YELLOW}${SMBD_STATUS}${NC}"
echo -e "${GREEN}║${NC}                                                          ${GREEN}║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║${NC}  ${BLUE}📂 Cara Akses dari Windows Explorer:${NC}                    ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}                                                          ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  ${CYAN}[PUBLIC - Tanpa Password]:${NC}                               ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  ${YELLOW}  \\\\\\\\${SERVER_IP}\\\\shared-public${NC}"
echo -e "${GREEN}║${NC}                                                          ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  ${CYAN}[PRIVATE - Dengan Password]:${NC}                             ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  ${YELLOW}  \\\\\\\\${SERVER_IP}\\\\shared-user${NC}"
echo -e "${GREEN}║${NC}                                                          ${GREEN}║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║${NC}  ${BLUE}📁 Lokasi Folder di Server:${NC}                              ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  Public  → ${CYAN}${SAMBA_PUBLIC_DIR}${NC}"
echo -e "${GREEN}║${NC}  Private → ${CYAN}${SAMBA_PRIVATE_DIR}${NC}"
echo -e "${GREEN}║${NC}                                                          ${GREEN}║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║${NC}  ${BLUE}🔍 Perintah Diagnostik Berguna:${NC}                          ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  ${CYAN}sudo systemctl status smbd${NC}   → Cek status service      ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  ${CYAN}sudo testparm${NC}                → Validasi konfigurasi     ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  ${CYAN}sudo pdbedit -L${NC}              → Daftar user Samba        ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  ${CYAN}sudo smbpasswd ${SAMBA_USERNAME}${NC}   → Ganti password user ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}                                                          ${GREEN}║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""
print_success "Instalasi dan konfigurasi Samba Server selesai!"
echo ""
