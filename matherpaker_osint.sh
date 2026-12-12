#!/usr/bin/env bash
# MATHERPAKER OSINT v3.0
# Original Bash interface; integrates maintained third-party CLI tools.
# Use only for accounts/domains you own or are authorized to assess.

set -u

APP="MATHERPAKER OSINT"
VERSION="4.0"
REPORT_DIR="${MATHERPAKER_REPORT_DIR:-reports}"
mkdir -p "$REPORT_DIR" || {
  printf 'Cannot create report directory: %s\n' "$REPORT_DIR" >&2
  exit 1
}

if [[ -t 1 ]]; then
  R='\033[0;31m'; G='\033[0;32m'; Y='\033[1;33m'
  B='\033[0;34m'; C='\033[0;36m'; W='\033[1;37m'; D='\033[0m'
else
  R=''; G=''; Y=''; B=''; C=''; W=''; D=''
fi

have() { command -v "$1" >/dev/null 2>&1; }
pause() { printf '\n'; read -r -p 'Tekan Enter untuk kembali ke menu... ' _ || true; }
rule() { printf '%s\n' '============================================================'; }
timestamp() { date '+%Y%m%d_%H%M%S' 2>/dev/null || printf 'unknown-time'; }
sayc() { local color="$1"; shift; printf '%b' "$color"; printf '%s' "$*"; printf '%b\n' "$D"; }
ask() {
  local prompt="$1" answer=""
  read -r -p "$prompt" answer || true
  REPLY="$answer"
}

loading_screen() {
  # Animated terminal line: a moving lightning-shaped zigzag, no emoji/stickers.
  local frames=(
    '───────────────/\/──────────────'
    '──────────────/\/───────────────'
    '─────────────/\/────────────────'
    '────────────/\/─────────────────'
    '───────────/\/──────────────────'
    '──────────/\/───────────────────'
    '─────────/\/────────────────────'
    '────────/\/─────────────────────'
  )
  local frame
  printf '\n%b' "$Y"
  for frame in "${frames[@]}"; do
    printf '\r  [%s]  INITIALIZING MATHERPAKER' "$frame"
    sleep 0.09
  done
  printf '\r  [================================]  SYSTEM READY\n%b' "$G"
  sleep 0.15
  printf '%b' "$D"
}

banner() {
  clear 2>/dev/null || true
  printf '%b' "$C"
  cat <<'ART'
 __  __    _    _____ _   _ _____ ____  ____  ____  ___
|  \/  |  / \  |_   _| | | | ____|  _ \|  _ \|  _ \|_ _|
| |\/| | / _ \   | | | |_| |  _| | |_) | |_) | |_) || |
| |  | |/ ___ \  | | |  _  | |___|  __/|  __/|  _ < | |
|_|  |_/_/   \_\ |_| |_| |_|_____|_|   |_|   |_| \_\___|
ART
  printf '%b' "$D"
  printf '%b  PUBLIC FOOTPRINT TOOL  %b v%s\n' "$W" "$Y" "$VERSION"
  printf '%s\n' '  Developer: ./A***z%^$ka'
  rule
}
valid_username() {
  [[ "$1" =~ ^[A-Za-z0-9._-]{1,50}$ ]]
}

valid_domain() {
  local d="$1"
  [[ ${#d} -le 253 && "$d" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?\.[A-Za-z]{2,63}$ &&
     "$d" != *..* && "$d" != -* && "$d" != *.-* && "$d" != *-.*
  ]]
}

safe_name() {
  printf '%s' "$1" | tr -c 'A-Za-z0-9._-' '_'
}

need_python() {
  if have python3; then PYTHON_BIN="python3"
  elif have python; then PYTHON_BIN="python"
  else
    sayc "$R" 'Python 3 tidak ditemukan. Install Python 3 terlebih dahulu.'
    return 1
  fi
}

show_status() {
  banner
  printf '%bDEPENDENCY STATUS%b\n' "$C" "$D"
  for cmd in bash python3 python pip curl dig nslookup whois openssl maigret sherlock; do
    if have "$cmd"; then
      printf '  %-12s %bFOUND%b  %s\n' "$cmd" "$G" "$D" "$(command -v "$cmd")"
    else
      printf '  %-12s %bMISSING%b\n' "$cmd" "$Y" "$D"
    fi
  done
  printf '\nReport folder: %s\n' "$REPORT_DIR"
  printf 'Shell: %s\n' "${BASH_VERSION:-unknown}"
  printf 'Platform: %s\n' "$(uname -s 2>/dev/null || printf unknown)"
}

run_maigret() {
  local mode="$1" username="$2" out safe rc
  if ! valid_username "$username"; then
    sayc "$R" 'Username tidak valid. Gunakan 1-50 karakter: huruf, angka, titik, _ atau -.'
    return 1
  fi
  if ! have maigret; then
    sayc "$Y" 'Maigret belum terpasang. Pilih menu Install engines.'
    return 1
  fi
  safe="$(safe_name "$username")"
  out="$REPORT_DIR/maigret_${safe}_$(timestamp)"
  mkdir -p "$out"
  printf '\n%bMaigret scan%b\nUsername : %s\nMode     : %s\nOutput   : %s\n\n' "$C" "$D" "$username" "$mode" "$out"
  if [[ "$mode" == "all" ]]; then
    maigret "$username" -a --html --json ndjson -fo "$out" --no-color
  else
    maigret "$username" --html --json ndjson -fo "$out" --no-color
  fi
  rc=$?
  rule
  if [[ $rc -eq 0 ]]; then
    sayc "$G" "Selesai. Periksa laporan di: $out"
  else
    sayc "$Y" "Maigret selesai dengan status $rc. Situs dapat membatasi request atau berubah."
  fi
  printf '%s\n' 'Catatan: kecocokan username bukan bukti bahwa semua akun dimiliki orang yang sama.'
  return 0
}

run_sherlock() {
  local username="$1" safe out rc
  if ! valid_username "$username"; then
    sayc "$R" 'Username tidak valid.'
    return 1
  fi
  if ! have sherlock; then
    sayc "$Y" 'Sherlock belum terpasang. Pilih menu Install engines.'
    return 1
  fi
  safe="$(safe_name "$username")"
  out="$REPORT_DIR/sherlock_${safe}_$(timestamp).txt"
  printf '\n%bSherlock scan%b\nUsername: %s\nOutput  : %s\n\n' "$C" "$D" "$username" "$out"
  sherlock "$username" --print-found --timeout 15 --output "$out"
  rc=$?
  printf '\nOutput file: %s\nExit status: %s\n' "$out" "$rc"
  printf '%s\n' 'Catatan: hasil perlu diverifikasi manual; false positive dapat terjadi.'
}

email_check() {
  local email domain
  ask 'Email: '; email="$REPLY"
  if [[ ! "$email" =~ ^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$ ]]; then
    sayc "$R" 'Format email tidak valid.'
    return
  fi
  domain="${email##*@}"
  printf '\n%bEMAIL DOMAIN CHECK%b\nEmail syntax : valid\nDomain       : %s\n' "$C" "$D" "$domain"
  if have dig; then
    printf '\nMX records:\n'; dig +time=3 +tries=1 +short MX "$domain"
    printf '\nA records:\n'; dig +time=3 +tries=1 +short A "$domain"
  elif have nslookup; then
    nslookup -type=MX "$domain" 2>&1
    nslookup -type=A "$domain" 2>&1
  else
    sayc "$Y" 'Perlu dig atau nslookup untuk memeriksa DNS.'
  fi
  printf '\nPemeriksaan ini TIDAK membuktikan inbox aktif, kepemilikan email, atau pendaftaran akun.'
}

normalize_domain() {
  local d="$1"
  d="${d#https://}"; d="${d#http://}"; d="${d%%/*}"; d="${d%%:*}"
  d="${d%.}"
  printf '%s' "$d"
}

domain_audit() {
  local input domain safe out url
  ask 'Domain milik sendiri/yang diizinkan (contoh: example.com): '
  input="$REPLY"
  domain="$(normalize_domain "$input")"
  if ! valid_domain "$domain"; then
    sayc "$R" 'Domain tidak valid.'
    return
  fi
  safe="$(safe_name "$domain")"
  out="$REPORT_DIR/domain_${safe}_$(timestamp).txt"
  url="https://$domain"
  {
    printf 'MATHERPAKER DOMAIN AUDIT\nDomain: %s\nDate: %s\n' "$domain" "$(date 2>/dev/null)"
    rule
    printf '\n[DNS A / AAAA / MX / NS / TXT]\n'
    if have dig; then
      for type in A AAAA MX NS TXT; do
        printf '\n-- %s --\n' "$type"
        dig +time=3 +tries=1 +short "$domain" "$type"
      done
    elif have nslookup; then
      nslookup "$domain"
      nslookup -type=MX "$domain"
    else
      printf 'Neither dig nor nslookup is installed.\n'
    fi
    printf '\n[WHOIS]\n'
    if have whois; then whois "$domain" 2>&1 | head -n 45
    else printf 'whois not installed.\n'; fi
    printf '\n[HTTPS RESPONSE HEADERS]\n'
    if have curl; then curl -sSIL --max-time 15 "$url" 2>&1 | head -n 35
    else printf 'curl not installed.\n'; fi
    printf '\n[TLS CERTIFICATE SUMMARY]\n'
    if have openssl; then
      timeout 10 openssl s_client -connect "$domain:443" -servername "$domain" </dev/null 2>/dev/null |
        openssl x509 -noout -subject -issuer -dates 2>&1
    else printf 'openssl not installed.\n'; fi
    printf '\n[PUBLIC POLICY FILES]\n'
    if have curl; then
      for path in /robots.txt /.well-known/security.txt; do
        printf '\n-- %s --\n' "$path"
        curl -fsSL --max-time 8 "$url$path" 2>&1 | head -n 30 || true
      done
    fi
  } 2>&1 | tee "$out"
  printf '\n%bSaved report:%b %s\n' "$G" "$D" "$out"
  printf '%s\n' 'Audit ini hanya memeriksa informasi teknis publik; tidak melakukan eksploitasi atau port scanning.'
}

maps_link() {
  local place encoded url choice
  while true; do
    banner
    printf '%bGOOGLE MAPS LINK BUILDER%b\n' "$C" "$D"
    printf 'Masukkan nama tempat umum/alamat yang memang sudah diketahui.\n'
    printf 'Contoh: Monas Jakarta, Museum Nasional Indonesia\n\n'
    ask 'Nama tempat (kosong = kembali): '
    place="$REPLY"
    if [[ -z "$place" ]]; then
      return 0
    fi
    if ! need_python; then pause; continue; fi
    encoded="$("$PYTHON_BIN" -c 'import sys,urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$place")"
    url="https://www.google.com/maps/search/?api=1&query=$encoded"
    printf '\n%bLINK BERHASIL DIBUAT%b\n' "$G" "$D"
    printf '%s\n' "$url"
    if have termux-clipboard-set; then
      if printf '%s' "$url" | termux-clipboard-set 2>/dev/null; then
        sayc "$G" 'Link disalin ke clipboard.'
      fi
    elif have xclip; then
      printf '%s' "$url" | xclip -selection clipboard 2>/dev/null || true
    fi
    printf '\n[1] Buka link di browser\n[2] Cari tempat lain\n[0] Kembali ke menu utama\n'
    ask 'Pilihan > '
    choice="$REPLY"
    case "$choice" in
      1)
        if have termux-open-url; then
          termux-open-url "$url" >/dev/null 2>&1 || sayc "$Y" 'Tidak dapat membuka browser otomatis; salin link di atas.'
        elif have xdg-open; then
          xdg-open "$url" >/dev/null 2>&1 || sayc "$Y" 'Tidak dapat membuka browser otomatis; salin link di atas.'
        else
          sayc "$Y" 'termux-open-url tidak tersedia. Link dapat dibuka manual.'
        fi
        pause
        ;;
      2) continue ;;
      0) return 0 ;;
      *) sayc "$Y" 'Pilihan tidak dikenal.'; pause ;;
    esac
  done
}

rdap_lookup() {
  local raw domain url out
  ask 'Domain untuk RDAP (domain milik sendiri/yang diizinkan): '
  raw="$REPLY"; domain="$(normalize_domain "$raw")"
  if ! valid_domain "$domain"; then sayc "$R" 'Domain tidak valid.'; return; fi
  if ! have curl; then sayc "$R" 'curl belum terpasang.'; return; fi
  url="https://rdap.org/domain/$domain"
  out="$REPORT_DIR/rdap_${domain}_$(timestamp).json"
  printf '\nMengambil data registrasi publik RDAP...\n'
  curl -fsSL --max-time 20 "$url" -o "$out" || {
    sayc "$Y" 'RDAP tidak tersedia atau server membatasi permintaan.'
    rm -f "$out"; return
  }
  if have python3; then
    python3 -m json.tool "$out" 2>/dev/null | head -n 100
  else
    cat "$out"
  fi
  printf '\nSaved: %s\n' "$out"
}

passive_subdomains() {
  local raw domain url out
  ask 'Domain milik sendiri/yang diizinkan: '
  raw="$REPLY"; domain="$(normalize_domain "$raw")"
  if ! valid_domain "$domain"; then sayc "$R" 'Domain tidak valid.'; return; fi
  if ! have curl; then sayc "$R" 'curl belum terpasang.'; return; fi
  url="https://crt.sh/?q=%25.${domain}&output=json"
  out="$REPORT_DIR/certnames_${domain}_$(timestamp).txt"
  printf '\nMengambil nama host dari Certificate Transparency publik...\n'
  curl -fsSL --max-time 25 "$url" |
    python3 -c 'import json,sys
try:
 data=json.load(sys.stdin)
 names=set()
 for row in data:
  for name in row.get("name_value","").splitlines():
   name=name.strip().lower()
   if name and "*" not in name and name.endswith("."+sys.argv[1]):
    names.add(name)
 for name in sorted(names): print(name)
except Exception as e:
 print("Gagal membaca respons JSON:",e,file=sys.stderr)
 sys.exit(1)' "$domain" | tee "$out"
  if [[ ! -s "$out" ]]; then
    sayc "$Y" 'Tidak ada hasil atau layanan CT tidak merespons.'
  else
    printf '\nSaved: %s\n' "$out"
  fi
  printf '%s\n' 'Data CT adalah petunjuk hostname dari sertifikat publik, bukan bukti host aktif.'
}

url_header_check() {
  local raw url host out
  ask 'URL HTTPS/HTTP situs milik sendiri: '
  raw="$REPLY"
  if [[ "$raw" != http://* && "$raw" != https://* ]]; then raw="https://$raw"; fi
  host="${raw#http://}"; host="${host#https://}"; host="${host%%/*}"
  if ! valid_domain "$host"; then sayc "$R" 'Host/domain tidak valid.'; return; fi
  if ! have curl; then sayc "$R" 'curl belum terpasang.'; return; fi
  out="$REPORT_DIR/headers_$(safe_name "$host")_$(timestamp).txt"
  printf '\nHTTP response headers:\n'
  curl -sSIL --max-time 15 "$raw" 2>&1 | tee "$out"
  printf '\nSaved: %s\n' "$out"
}

quick_domain_report() {
  local raw domain out
  ask 'Domain milik sendiri/yang diizinkan: '
  raw="$REPLY"; domain="$(normalize_domain "$raw")"
  if ! valid_domain "$domain"; then sayc "$R" 'Domain tidak valid.'; return; fi
  out="$REPORT_DIR/quick_domain_${domain}_$(timestamp).txt"
  {
    printf 'MATHERPAKER QUICK DOMAIN REPORT\nDomain: %s\n\n' "$domain"
    for type in A AAAA MX NS TXT; do
      printf '[%s]\n' "$type"
      if have dig; then dig +time=3 +tries=1 +short "$domain" "$type"
      elif have nslookup; then nslookup -type="$type" "$domain" 2>&1
      else printf 'Install dig or nslookup.\n'; fi
      printf '\n'
    done
    printf '[HTTPS]\n'
    if have curl; then curl -sSIL --max-time 15 "https://$domain" 2>&1 | head -n 30
    else printf 'curl missing\n'; fi
    printf '\n[RDAP]\n'
    if have curl; then curl -fsSL --max-time 15 "https://rdap.org/domain/$domain" 2>&1 | head -c 5000
    else printf 'curl missing\n'; fi
  } 2>&1 | tee "$out"
  printf '\nSaved: %s\n' "$out"
}

show_about() {
  banner
  printf '%bABOUT / DESIGN NOTES%b\n' "$C" "$D"
  printf 'Menu dirancang terpisah per modul agar setiap fitur kembali ke menu utama.\n'
  printf 'Laporan lokal disimpan di: %s\n' "$REPORT_DIR"
  printf 'Semua pemeriksaan domain dibatasi pada data publik dan aset berizin.\n'
  printf 'Username match tidak mengonfirmasi identitas atau kepemilikan akun.\n'
  rule
}

install_engines() {
  need_python || return
  printf '\nPaket yang akan dipasang: Maigret dan Sherlock Project.\n'
  printf 'Sumber: PyPI; instalasi dapat memerlukan waktu dan ruang penyimpanan.\n'
  ask 'Lanjutkan instalasi? [y/N]: '
  case "$REPLY" in
    y|Y|yes|YES) "$PYTHON_BIN" -m pip install --user --upgrade maigret sherlock-project ;;
    *) printf 'Dibatalkan.\n' ;;
  esac
  printf '\nJika command belum ditemukan, tutup dan buka ulang Termux atau periksa PATH Python.'
}

open_reports() {
  printf '\nReport folder: %s\n' "$REPORT_DIR"
  if have termux-open; then termux-open "$REPORT_DIR" >/dev/null 2>&1
  elif have xdg-open; then xdg-open "$REPORT_DIR" >/dev/null 2>&1
  else find "$REPORT_DIR" -maxdepth 2 -type f -print 2>/dev/null | head -n 100
  fi
}

help_screen() {
  banner
  printf '%bPANDUAN%b\n' "$C" "$D"
  printf '1/2  Maigret: pencarian username pada situs publik; mode 2 memakai seluruh database.\n'
  printf '3    Sherlock: pencarian username lintas situs publik.\n'
  printf '4    Validasi format email dan pemeriksaan DNS domain email (bukan verifikasi inbox).\n'
  printf '5    Audit domain: DNS, WHOIS, HTTP headers, TLS, robots.txt, security.txt.\n'
  printf '6    Google Maps builder dengan opsi buka, cari lagi, dan kembali.\n'
  printf '7    Lookup registrasi domain melalui RDAP publik.\n'
  printf '8    Petunjuk subdomain pasif dari Certificate Transparency.\n'
  printf '9    Pemeriksaan HTTP response headers.\n'
  printf '10   Laporan cepat DNS + HTTPS + RDAP.\n'
  printf '11   Membuka/menampilkan laporan.\n'
  printf '12   Memasang Maigret dan Sherlock.\n'
  printf '13   Diagnostik dependency.\n'
  printf '\nBatasan: username match bukan bukti identitas; jangan masukkan NIK, password, OTP,\n'
  printf 'atau data privat. Gunakan hanya akun/domain milik sendiri atau dengan izin.\n'
  rule
}

loading_screen

while true; do
  banner
  printf '%b  [01]%b Username scan — Maigret (popular sites)\n' "$W" "$D"
  printf '%b  [02]%b Username scan — Maigret (all sites)\n' "$W" "$D"
  printf '%b  [03]%b Username scan — Sherlock\n' "$W" "$D"
  printf '%b  [04]%b Email format + public DNS check\n' "$W" "$D"
  printf '%b  [05]%b Full domain audit + report\n' "$W" "$D"
  printf '%b  [06]%b Google Maps link builder\n' "$W" "$D"
  printf '%b  [07]%b RDAP domain registration lookup\n' "$W" "$D"
  printf '%b  [08]%b Passive subdomain hints (Certificate Transparency)\n' "$W" "$D"
  printf '%b  [09]%b HTTP response headers check\n' "$W" "$D"
  printf '%b  [10]%b Quick domain report (DNS + HTTPS + RDAP)\n' "$W" "$D"
  printf '%b  [11]%b Open/list saved reports\n' "$W" "$D"
  printf '%b  [12]%b Install/update Maigret + Sherlock\n' "$W" "$D"
  printf '%b  [13]%b Dependency diagnostics\n' "$W" "$D"
  printf '%b  [14]%b Help / usage details\n' "$W" "$D"
  printf '%b  [15]%b About / tool information\n' "$W" "$D"
  printf '%b  [00]%b Exit\n' "$W" "$D"
  rule
  ask 'matherpaker > '
  case "$REPLY" in
    1|01) ask 'Username: '; run_maigret top "$REPLY"; pause ;;
    2|02) ask 'Username: '; run_maigret all "$REPLY"; pause ;;
    3|03) ask 'Username: '; run_sherlock "$REPLY"; pause ;;
    4|04) email_check; pause ;;
    5|05) domain_audit; pause ;;
    6|06) maps_link ;;
    7|07) rdap_lookup; pause ;;
    8|08) passive_subdomains; pause ;;
    9|09) url_header_check; pause ;;
    10) quick_domain_report; pause ;;
    11) open_reports; pause ;;
    12) install_engines; pause ;;
    13) show_status; pause ;;
    14) help_screen; pause ;;
    15) show_about; pause ;;
    0|00) printf 'Closing %s.\n' "$APP"; exit 0 ;;
    *) sayc "$R" 'Pilihan tidak dikenal.'; pause ;;
  esac
done
