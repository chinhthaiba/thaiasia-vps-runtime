# Hướng dẫn chạy Altare bằng Docker Image (bỏ PRoot, xem trên điện thoại)

Bộ file này tạo **Docker Image nền sạch** (chỉ gồm Ubuntu 24.04, múi giờ Đức `Europe/Berlin`, thư viện đồ họa Electron 45, màn hình ảo `Xvnc 1280×720`, `noVNC HTTPS`). **Không chứa** code nghiệp vụ, mật khẩu, cookie hay token GitHub của quán.

> **Lưu ý an toàn:** Không bật xử lý đơn thật trên Altare cùng lúc với Google Cloud hoặc máy Windows 7.

## Bước 1 — Tạo kho GitHub Public để tự đóng gói (không cần cài Docker trên máy Windows)

1. Đăng nhập GitHub → bấm **New repository**.
2. Đặt tên ví dụ: `thaiasia-vps-runtime`, chọn **Public** → bấm **Create repository**.
3. Tải toàn bộ file trong thư mục `F:\App Done\dist\Altare-Docker\` lên kho đó (nhớ giữ đúng cấu trúc thư mục `.github/workflows/build-docker.yml`).
   - Có thể bỏ qua file `test-docker-files.cjs` và `HUONG-DAN-DOCKER.md` nếu không muốn đưa lên.

## Bước 2 — Chờ GitHub đóng gói và mở gói sang Public

1. Mở tab **Actions** trong kho vừa tạo → chờ quy trình **Build Altare Docker Image** chạy xong hiện **dấu tích xanh** (khoảng 3–5 phút).
2. Bấm vào ảnh đại diện GitHub (góc trên phải) → **Your profile** → tab **Packages** → mở gói `thaiasia-vps-runtime`.
3. Vào **Package settings** → kéo xuống **Danger Zone** → đổi hiển thị sang **Public** (để Altare tải image miễn phí không cần mật khẩu).

## Bước 3 — Đặt mật khẩu VNC trên Altare (bắt buộc)

1. Trên Altare vào mục **Dateisystem** (gốc `/home/container`).
2. Tạo file mới tên: **`vnc-password.txt`**.
3. Nhập **1 dòng mật khẩu tự chọn** (tối thiểu **8 ký tự**), lưu lại.
   - Khi khởi động, hệ thống sẽ tự mã hóa mật khẩu và **xóa ngay file chữ thuần `vnc-password.txt`**.

## Bước 4 — Chuyển Altare sang Docker Image

1. Vào **Start → Befehl & Bild**.
2. Tại ô **Docker-Image**: chọn **`Benutzerdefiniertes Bild...`** → dán:
   ```text
   ghcr.io/<ten-github-chu-thuong>/thaiasia-vps-runtime:latest
   ```
   *(Thay `<ten-github-chu-thuong>` bằng tên tài khoản GitHub của Sếp, viết **chữ thường hết**.)*
3. Tại ô **Startbefehl**: dán:
   ```text
   /usr/local/bin/start-docker.sh
   ```
4. Bấm lưu → sang **Übersicht → Energie → Restart**.
5. Mở **Konsole** xem dòng `SAN SANG! Mo tren dien thoai hoac may tinh:` hiện ra.
   - Lần đầu khởi động, hệ thống sẽ tự **sao chép** bộ `ThaiAsiaApp-Portable` và dữ liệu đăng nhập từ Sandbox cũ (nếu có) sang ổ `/home/container` — bản cũ vẫn được giữ nguyên để có đường lùi.

## Bước 5 — Mở trên điện thoại (iPhone / Android) hoặc máy tính

1. Mở trình duyệt vào đường dẫn:
   ```text
   https://nl-ams06.altare.global:26039/vnc.html?resize=scale
   ```
2. Vì dùng chứng chỉ HTTPS tự ký, lần đầu trình duyệt sẽ cảnh báo → bấm **Nâng cao (Advanced)** → **Tiếp tục truy cập**.
3. Nhập mật khẩu VNC đã đặt ở Bước 3.
4. Trên điện thoại: chọn **Thêm vào Màn hình chính** để lần sau mở 1 chạm như Google Remote Desktop.

> Bảo mật: gõ sai mật khẩu VNC quá 5 lần sẽ tự khóa IP đó trong 10 phút.

## Bước 6 — Đo lại CPU để so sánh trước / sau

Sau khi vào được màn hình trên Altare (thấy app mở bình thường), kiểm tra tab **Statistiken** (hoặc trong **Konsole** gõ `top -b -n 1 | head -n 20`) để xác nhận:
- **Không còn tiến trình `proot`** ăn 40% CPU nữa.
- Tổng CPU giảm xuống dưới ngưỡng bóp `125%` và thao tác noVNC mượt hơn.

## Đường lùi 5 giây (nếu muốn quay về như cũ)

1. Vào **Start → Befehl & Bild**.
2. Đổi lại **Docker-Image** về **`Sandbox`**.
3. Đổi lại **Startbefehl** về **`./.sandbox/start.sh`**.
4. Bấm lưu → **Restart**. Toàn bộ dữ liệu Sandbox cũ vẫn còn nguyên.
