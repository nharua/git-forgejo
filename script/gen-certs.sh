#!/bin/bash

# --- CẤU HÌNH ---
DOMAIN="forgejo.git-serv.local"
CERT_DIR="./nginx/certs"
KEY_FILE="$CERT_DIR/forgejo.key"
CRT_FILE="$CERT_DIR/forgejo.crt"
DAYS=3650  # 10 năm sử dụng cho môi trường local/dev

echo "=== [1/3] Đang chuẩn bị thư mục chứa chứng chỉ... ==="
# Đảm bảo thư mục chứa cert tồn tại
mkdir -p "$CERT_DIR"

echo "=== [2/3] Đang khởi tạo SSL Certificate tự ký cho $DOMAIN... ==="
# Sử dụng openssl để sinh private key và self-signed certificate có đầy đủ SAN (Subject Alternative Name)
# để tránh các cảnh báo lỗi SAN từ các trình duyệt hiện đại.
openssl req -x509 -nodes -days $DAYS -newkey rsa:2048 \
  -keyout "$KEY_FILE" \
  -out "$CRT_FILE" \
  -subj "/C=VN/ST=Hanoi/L=Hanoi/O=GitServ/OU=IT/CN=$DOMAIN" \
  -addext "subjectAltName=DNS:$DOMAIN,DNS:localhost,IP:127.0.0.1" 2>/dev/null

if [ $? -eq 0 ]; then
  echo "=== [3/3] Phân quyền cho file chứng chỉ bảo mật... ==="
  # Cấp quyền đọc/ghi cho chủ sở hữu, ngăn chặn truy cập trái phép từ bên ngoài
  chmod 600 "$KEY_FILE"
  chmod 644 "$CRT_FILE"
  
  echo "========================================================="
  echo " KHỞI TẠO CHỨNG CHỈ SSL THÀNH CÔNG!"
  echo " - Private Key: $KEY_FILE"
  echo " - Certificate: $CRT_FILE"
  echo " - Tên miền (CN): $DOMAIN"
  echo " - Hạn dùng: $DAYS ngày (~10 năm)"
  echo "========================================================="
else
  echo "❌ LỖI: Không thể khởi tạo chứng chỉ SSL. Vui lòng kiểm tra xem 'openssl' đã được cài đặt chưa."
  exit 1
fi
