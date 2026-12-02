# Website Cây Cảnh

Website bán cây cảnh, nhận thiết kế/thi công cảnh quan và hợp đồng chăm sóc cây, kèm trang quản trị.

| Thành phần | Công nghệ |
|---|---|
| Backend | Laravel 13 (PHP ≥ 8.3, khuyến nghị 8.4) |
| Giao diện khách | Inertia v3 + Vue 3 + Tailwind CSS 4 (Vite 8), có SSR |
| Trang quản trị | Filament 5 tại `/admin` |
| Database | MySQL 8 (utf8mb4) |
| Cache / session / queue | Redis |
| Ảnh | spatie/laravel-medialibrary, lưu ở `storage/app/public` |
| Sao lưu | spatie/laravel-backup (local + S3 tuỳ chọn) |

## Cấu trúc repo

```
.
├── web/                    # Ứng dụng Laravel (mọi lệnh chạy trong thư mục này)
│   ├── app/                # Model, Controller, Filament resource, Notification…
│   ├── resources/js/       # Trang Vue (Inertia) – Pages, Components, Layouts
│   ├── database/
│   │   ├── migrations/     # Cấu trúc bảng
│   │   ├── seeders/        # Vai trò + tài khoản admin (+ dữ liệu demo khi APP_ENV=local)
│   │   └── dump/           # DỮ LIỆU BÀN GIAO: caycanh.sql + media/ (ảnh)
│   ├── deploy/             # Hướng dẫn & script triển khai VPS, nginx, supervisor
│   └── docker-compose.yml  # MySQL + Redis cho máy dev
├── gardener/               # Mẫu HTML gốc tham khảo giao diện
└── docs/                   # Tài liệu thiết kế / kế hoạch
```

## Cài đặt trên máy dev

Cần: PHP 8.4 (ext: pdo_mysql, mbstring, intl, gd, exif, zip, bcmath), Composer 2, Node 20+ (khuyến nghị 22), Docker (hoặc MySQL 8 + Redis tự cài), client `mysql`.

```bash
git clone https://github.com/theluu/CayCanh.git caycanh
cd caycanh/web

cp .env.example .env
# Sửa .env: DB_PASSWORD=secret (khớp docker-compose), giữ DB_HOST=127.0.0.1, DB_DATABASE=caycanh

docker compose up -d                # MySQL (3306) + Redis (6379)

composer install
php artisan key:generate
npm install
```

Sau đó chọn **một** trong hai cách lấy dữ liệu:

### Cách A – Dùng dữ liệu bàn giao (khuyến nghị)

Có sẵn toàn bộ nội dung đang có: sản phẩm, danh mục, dịch vụ, dự án, bài viết, banner, FAQ, cài đặt chung, tài khoản, và ảnh.

```bash
./deploy/restore-data.sh            # nạp database/dump/caycanh.sql + chép ảnh vào storage/app/public
php artisan migrate --force         # chạy các migration mới hơn bản dump (nếu có)
```

### Cách B – Database trống + dữ liệu demo

```bash
php artisan migrate --seed          # APP_ENV=local sẽ sinh dữ liệu demo bằng factory
php artisan storage:link
```

### Chạy

```bash
composer run dev                    # web server + Vite + queue + log
```

- Website: http://localhost:8000
- Quản trị: http://localhost:8000/admin

Nếu không dùng `composer run dev`: `php artisan serve` + `npm run dev` + `php artisan queue:work`.
Ở chế độ dev, SSR chạy qua Vite, không cần tiến trình SSR riêng.

### Tài khoản trong dữ liệu bàn giao (chỉ dùng cho máy dev)

| Vai trò | Email | Mật khẩu | Quyền |
|---|---|---|---|
| Quản trị viên | admin@caycanh.test | password | Toàn bộ, gồm người dùng và Cài đặt chung |
| Biên tập viên | bientap@caycanh.test | password | Sản phẩm, cây nghệ thuật, dịch vụ, dự án, tin tức, banner, FAQ |
| Kinh doanh | kinhdoanh@caycanh.test | password | Đơn hàng, liên hệ / báo giá, giữ cây, hợp đồng chăm sóc |
| Kỹ thuật viên | kythuat@caycanh.test | password | Chỉ các lượt chăm sóc được giao cho mình |

> ⚠️ Khi đưa dữ liệu này lên server thật, **đổi mật khẩu tất cả tài khoản ngay** (Admin → Người dùng), hoặc dùng Cách B với `ADMIN_EMAIL`/`ADMIN_PASSWORD` trong `.env`. Mật khẩu server dev/production không lưu trong repo – bàn giao riêng.

## Triển khai lên server (VPS Ubuntu)

Xem chi tiết: [`web/deploy/README.md`](web/deploy/README.md) – cài phần mềm, database, Nginx + SSL, Supervisor (queue + SSR), cron, cập nhật bằng `./deploy/deploy.sh`.

Để server có sẵn dữ liệu hiện tại: làm tới bước `php artisan migrate --force` trong hướng dẫn đó, **thay** `db:seed` bằng:

```bash
./deploy/restore-data.sh
php artisan migrate --force
sudo chown -R www-data:www-data storage bootstrap/cache
```

Rồi cập nhật thông tin thật (hotline, email, địa chỉ, mạng xã hội, Telegram chat ID…) trong Admin → Cài đặt chung.

## Dữ liệu bàn giao (`web/database/dump`)

| File | Nội dung |
|---|---|
| `caycanh.sql` | Dump MySQL đầy đủ cấu trúc + dữ liệu (kể cả bảng `migrations`). Bảng cache/session/jobs chỉ có cấu trúc. |
| `media/` | Ảnh gốc + ảnh thu nhỏ của media library; tương ứng bảng `media` trong dump. |

Tạo lại bản dump mới từ máy đang chạy (MySQL trong Docker `caycanh-mysql`):

```bash
cd web
docker exec caycanh-mysql sh -c 'mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --no-tablespaces \
  --default-character-set=utf8mb4 --skip-dump-date caycanh' > database/dump/caycanh.sql
rsync -a --delete --exclude=.gitignore storage/app/public/ database/dump/media/
```

Lưu ý: repo đang **public** – không đưa dữ liệu khách hàng thật hoặc mật khẩu thật vào dump. Trên production dùng sao lưu tự động (`php artisan backup:run`) thay cho dump trong git.

## Biến môi trường

Danh sách đầy đủ trong `web/.env.example`; ý nghĩa từng biến bắt buộc / tuỳ chọn xem [`web/deploy/README.md`](web/deploy/README.md#3-lấy-mã-nguồn-và-cấu-hình).

## Lệnh hay dùng

```bash
php artisan test --compact          # chạy test (Pest)
vendor/bin/pint                     # format code PHP
npm run build                       # build client + SSR
php artisan sitemap:generate        # tạo sitemap.xml
php artisan schedule:list           # các tác vụ định kỳ
php artisan backup:run --only-db    # sao lưu database
```
