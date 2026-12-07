# MatchNhac

MXH ghép đôi bằng nhạc — Cùng nghe 1 vs 1. Bản này đã chạy thật: đăng ký/đăng nhập thật, lời mời & phòng nghe lưu trên máy chủ, nhạc thật (Audius), 2 máy nghe cùng 1 bài.

## Có gì thật rồi
- Đăng ký / đăng nhập (mật khẩu băm scrypt, token ký HMAC, chống dò mật khẩu).
- Lời mời, vào nghe, thoát, đổi bài 2 chiều: luật 1 acc 1 lời mời, 1 phòng 1 vs 1 được máy chủ kiểm tra. Máy nào cũng tự đồng bộ (hỏi máy chủ mỗi 2 giây) và tự phát đúng bài, đúng đoạn.
- Nhạc thật từ Audius: tìm bài, nghe thử, BXH thịnh hành tuần.

## Chưa có
Nhắn tin, bài đăng/newfeed kiểu mạng xã hội, kết bạn/theo dõi, phát nhạc khi khóa màn hình ổn định.
Audius chủ yếu là nhạc độc lập/điện tử, **không có** nhạc thương mại (Sơn Tùng, BTS...).

## Cách ra APK (không cần cài gì trên máy)

### 1. Chạy máy chủ (backend)
App cần 1 máy chủ công khai. Cách nhanh: Render (hoặc host Node.js nào cũng được, chỉ cần Node >= 18, không cần `npm install`).
1. Đưa toàn bộ thư mục này lên 1 repo GitHub.
2. Vào render.com > New > Blueprint > chọn repo (file `render.yaml` có sẵn) > Deploy.
3. Xong sẽ có địa chỉ dạng `https://matchnhac-server-xxxx.onrender.com`. Mở `địa-chỉ/health` thấy `{"ok":true}` là chạy.

Lưu ý gói miễn phí: máy chủ thường tự ngủ khi lâu không dùng (lần mở đầu chờ ~1 phút) và có thể không giữ dữ liệu lâu dài (tài khoản mất khi khởi động lại). Muốn bền: gắn ổ đĩa lưu trữ rồi đặt biến `DATA_FILE` trỏ vào đó.

### 2. Build APK
1. Trên GitHub: Settings > Secrets and variables > Actions > tab **Variables** > New variable: tên `API_URL`, giá trị là địa chỉ máy chủ ở bước 1. (Bỏ qua cũng được, lúc đăng nhập nhập địa chỉ trong app.)
2. Tab **Actions** > "Build APK" > Run workflow (hoặc cứ push code là tự chạy). Chờ ~5-10 phút.
3. Vào mục **Releases** của repo, tải `app-release.apk` bằng chính điện thoại Android, mở file, cho phép "cài từ nguồn không xác định" rồi cài.

### 3. Dùng thử
Dùng 2 điện thoại (hoặc nhờ bạn): mỗi máy đăng ký 1 tài khoản, máy A bấm "Mời nghe cùng" > chọn bài, máy B bấm "Vào nghe". Cả 2 sẽ nghe cùng bài; ai đổi bài thì máy kia đổi theo.

## Chạy thử trên máy tính
```
cd backend && node server.js      # máy chủ ở cổng 3000
node test.js                      # chạy bộ test tự động của máy chủ
flutter create --platforms=android . && flutter run --dart-define=API_URL=http://10.0.2.2:3000
```
(`10.0.2.2` là địa chỉ máy tính nhìn từ máy ảo Android. Thêm quyền INTERNET vào `android/app/src/main/AndroidManifest.xml` như bước "Cấu hình Android" trong `.github/workflows/build-apk.yml`.)
