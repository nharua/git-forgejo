#!/bin/bash

# --- CẤU HÌNH ---
BACKUP_DIR="/app/forgejo/backups"
INIT_DIR="/app/forgejo/postgres-init"
KEEP_DAYS=7
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="forgejo_backup_$TIMESTAMP.tar.gz"

# Chuyển vào thư mục chứa dự án để đảm bảo đường dẫn tương đối chạy đúng
cd /app/forgejo

echo "=== [1/3] Đang dump Database Postgres... ==="
# Tạo thư mục postgres-init thuộc sở hữu của user forgejo trước
mkdir -p $INIT_DIR

# Đẩy thẳng dữ liệu dump từ container vào thư mục postgres-init ngoài Host
# Tránh hoàn toàn việc đụng vào thư mục postgres-data đang bị khóa quyền
docker compose exec -T db pg_dumpall -U forgejo > $INIT_DIR/init.sql

echo "=== [2/3] Đang đóng gói dữ liệu và cấu hình... ==="
# Tạo thư mục chứa các file backup nén nếu chưa có
mkdir -p $BACKUP_DIR

# Nén toàn bộ thư mục dự án thành file .tar.gz
# --exclude='./backups': Không nén đè chính thư mục chứa các file backup cũ
# --exclude='./postgres-data/*': Chỉ nén vỏ thư mục rỗng, không nén data gốc của Postgres vì đã có file init.sql thay thế
tar --exclude='./backups' --exclude='./postgres-data/*' -czf $BACKUP_DIR/$BACKUP_NAME .

echo "=== [3/3] Dọn dẹp các bản backup cũ hơn $KEEP_DAYS ngày... ==="
# Tìm và xóa các file backup đã quá 7 ngày để tiết kiệm dung lượng ổ cứng
find $BACKUP_DIR -type f -name "forgejo_backup_*.tar.gz" -mtime +$KEEP_DAYS -exec rm {} \;

echo "========================================================="
echo " HOÀN THÀNH BACKUP THÀNH CÔNG!"
echo " File lưu tại: $BACKUP_DIR/$BACKUP_NAME"
echo "========================================================="
