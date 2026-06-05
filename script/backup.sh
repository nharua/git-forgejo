#!/bin/bash
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
# Demo update for Isssue #1

# --- CẤU HÌNH ---
BACKUP_DIR="/app/forgejo/backups"
INIT_DIR="/app/forgejo/postgres-init"
TEMP_DIR="/app/forgejo/backup_tmp"
KEEP_DAYS=7
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="forgejo_backup_$TIMESTAMP.tar.gz"

# Cấu hình máy chủ Backup Server để đồng bộ rsync
BCK_SERV="192.168.1.17"
BCK_USER="vbtech"
BCK_DEST="/home/vbtech/backups/git-forgejo/"

# Chuyển vào thư mục chứa dự án để đảm bảo đường dẫn tương đối chạy đúng
cd /app/forgejo

echo "=== [1/5] Đang dump Database Postgres... ==="
# Tạo thư mục postgres-init thuộc sở hữu của user forgejo trước
mkdir -p $INIT_DIR

# Đẩy thẳng dữ liệu dump từ container vào thư mục postgres-init ngoài Host
# Tránh hoàn toàn việc đụng vào thư mục postgres-data đang bị khóa quyền
docker compose exec -T db pg_dumpall -U forgejo > $INIT_DIR/init.sql

echo "=== [2/5] Chuẩn bị thư mục tạm để đóng gói... ==="
# Xóa thư mục tạm cũ nếu có
rm -rf $TEMP_DIR
mkdir -p $TEMP_DIR

# Tạo cấu trúc thư mục tạm tương đương với dự án gốc
mkdir -p $TEMP_DIR/forgejo-data

# Copy các thư mục và file thuộc sở hữu của forgejo sang thư mục tạm
cp -rp /app/forgejo/forgejo-data/git $TEMP_DIR/forgejo-data/
cp -rp /app/forgejo/forgejo-data/gitea $TEMP_DIR/forgejo-data/

# Dùng docker cp để copy thư mục ssh của container (tránh lỗi Permission denied trên host)
docker cp forgejo:/data/ssh $TEMP_DIR/forgejo-data/ssh

# Copy các file và thư mục cấu hình khác
cp -p /app/forgejo/docker-compose.yml $TEMP_DIR/
if [ -f /app/forgejo/.env ]; then
    cp -p /app/forgejo/.env $TEMP_DIR/
fi
if [ -d /app/forgejo/nginx ]; then
    cp -rp /app/forgejo/nginx $TEMP_DIR/
fi
if [ -d /app/forgejo/postgres-init ]; then
    cp -rp /app/forgejo/postgres-init $TEMP_DIR/
fi
if [ -d /app/forgejo/script ]; then
    cp -rp /app/forgejo/script $TEMP_DIR/
fi

echo "=== [3/5] Đang đóng gói dữ liệu và cấu hình... ==="
# Tạo thư mục chứa các file backup nén nếu chưa có
mkdir -p $BACKUP_DIR

# Nén thư mục tạm thành file .tar.gz
# -C $TEMP_DIR .: Chỉ đóng gói các file bên trong thư mục tạm, đảm bảo cấu trúc thư mục giải nén chuẩn
tar -czf $BACKUP_DIR/$BACKUP_NAME -C $TEMP_DIR .

# Xóa thư mục tạm sau khi hoàn tất
rm -rf $TEMP_DIR

echo "=== [4/5] Dọn dẹp các bản backup cũ hơn $KEEP_DAYS ngày... ==="
# Tìm và xóa các file backup đã quá 7 ngày để tiết kiệm dung lượng ổ cứng
find $BACKUP_DIR -type f -name "forgejo_backup_*.tar.gz" -mtime +$KEEP_DAYS -exec rm {} \;

echo "=== [5/5] Đồng bộ hóa dữ liệu sang Backup Server... ==="
# Đồng bộ thư mục backup sang máy chủ dự phòng, tự động xóa file cũ ở đích
rsync -avz --delete $BACKUP_DIR/ $BCK_USER@$BCK_SERV:$BCK_DEST

echo "========================================================="
echo " HOÀN THÀNH BACKUP THÀNH CÔNG!"
echo " File lưu tại: $BACKUP_DIR/$BACKUP_NAME"
echo "========================================================="
