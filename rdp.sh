#!/bin/bash
# ============================================
# ðŸš€ Auto Installer: Windows 11 on Docker + Tailscale (RDP Only)
# ============================================

set -e

echo "=== ðŸ”§ Menjalankan sebagai root ==="
if [ "$EUID" -ne 0 ]; then
  echo "Script ini butuh akses root. Jalankan dengan: sudo bash install-windows11-tailscale-rdp.sh"
  exit 1
fi

echo
echo "=== ðŸ“¦ Update & Install Dependencies ==="
# Install necessary packages for Docker, curl, and gnupg (for Tailscale install)
apt update -y
apt install docker-compose curl gnupg -y

systemctl enable docker
systemctl start docker

echo
echo "=== ðŸ“‚ Membuat direktori kerja dockercom ==="
mkdir -p /root/dockercom
cd /root/dockercom

echo
echo "=== ðŸ§¾ Membuat file windows.yml ==="
cat > windows.yml <<'EOF'
version: "3.9"
services:
  windows:
    image: dockurr/windows
    container_name: windows
    environment:
      VERSION: "11"
      USERNAME: "MASTER"
      PASSWORD: "admin@123"
      RAM_SIZE: "7G"
      CPU_CORES: "4"
    devices:
      - /dev/kvm
      - /dev/net/tun
    cap_add:
      - NET_ADMIN
    # Hanya RDP (3389) yang dipetakan
    ports:
      - "3389:3389/tcp"
      - "3389:3389/udp"
    volumes:
      - /tmp/windows-storage:/storage
    restart: always
    stop_grace_period: 2m

EOF

echo
echo "=== âœ… File windows.yml berhasil dibuat ==="
cat windows.yml

echo
echo "=== ðŸš€ Menjalankan Windows 11 container ==="
docker-compose -f windows.yml up -d

# --- START TAILSCALE INTEGRATION ---
echo
echo "=== â˜† Instalasi Tailscale ==="
# 1. Add Tailscale GPG key and repository for Debian/Ubuntu
curl -fsSL https://pkgs.tailscale.com/stable/ubuntu/jammy.noarmor.gpg | tee /usr/share/keyrings/tailscale-archive-keyring.gpg >/dev/null
curl -fsSL https://pkgs.tailscale.com/stable/ubuntu/jammy.tailscale-keyring.list | tee /etc/apt/sources.list.d/tailscale.list >/dev/null

# 2. Install Tailscale
apt update -y
apt install tailscale -y

echo
echo "=== ðŸ”‘ Menghubungkan ke Tailscale (Autentikasi Diperlukan) ==="
echo "Script akan menampilkan URL. SALIN URL tersebut dan buka di browser Anda untuk login."
echo "Setelah autentikasi selesai, tekan ENTER untuk melanjutkan script."
echo "========================================================================="

# 3. Connect to Tailscale and prompt for interactive login
TAILSCALE_URL=$(tailscale up --qr=false)
echo
echo "ðŸ—ºï¸ URL Autentikasi Tailscale:"
echo "${TAILSCALE_URL}"
echo
echo "TEKAN ENTER SETELAH AUTENTIKASI DI BROWSER SELESAI..."
read

echo "========================================================================="

# 4. Get the Tailscale IP address
TS_IP=$(tailscale ip -4)

# 5. Optional: Set up subnet routing if needed (optional for RDP to container)
# Since the container uses Host Networking (ports mapped to localhost), subnet routing is not strictly needed
# unless you want other Tailscale clients to access other services on the host machine's local network.

echo
echo "=============================================="
echo "ðŸŽ‰ Instalasi Selesai! (Tailscale RDP)"
echo
echo "ðŸ“¥ Status Tailscale:"
tailscale status

echo
if [ -n "$TS_IP" ]; then
  echo "ðŸ–¥ï¸  Remote Desktop (RDP) melalui Tailscale:"
  echo "    IP Host Tailscale Anda: ${TS_IP}"
  echo "    Port RDP: 3389"
  echo "    Anda dapat menghubungkan RDP ke: ${TS_IP}:3389"
  echo "    (Akses ke RDP menggunakan alamat IP ini dari perangkat lain di Tailnet Anda)"
else
  echo "âš ï¸ Gagal mendapatkan IP Tailscale. Pastikan autentikasi berhasil."
fi

echo
echo "ðŸ”‘ Username Windows: MASTER"
echo "ðŸ”’ Password Windows: admin@123"
echo
echo "Untuk melihat status container:"
echo "  docker ps"
echo
echo "Untuk melihat log Windows:"
echo "  docker logs -f windows"
echo
echo "Untuk melihat status dan IP Tailscale:"
echo "  tailscale status"
echo
echo "=== âœ… Windows 11 di Docker siap digunakan via Tailscale RDP! ==="
echo "=============================================="
