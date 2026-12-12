# Thôn Đội Trưởng iOS (Native SwiftUI)

Ứng dụng iOS thuần (SwiftUI, iOS 16+), không dùng WebView, kết nối trực tiếp máy chủ `https://dqtv.vankhanh2001.io.vn`.

## Cách đẩy lên GitHub và Build ra file `.ipa` tự động

1. Giải nén file `ThonDoiTruong-iOS.zip`.
2. Khởi tạo repo Git và đẩy toàn bộ thư mục lên GitHub:
   ```bash
   cd ThonDoiTruong-iOS
   git init
   git add .
   git commit -m "Initial iOS native app"
   git branch -M main
   git remote add origin <URL_REPO_GITHUB_CUA_BAN>
   git push -u origin main
   ```
3. Vào tab **Actions** trên GitHub → chọn workflow **Build iOS IPA** → đợi build hoàn tất trên máy chủ `macos-14`.
4. Tải file **ThonDoiTruong-iOS-IPA** trong mục **Artifacts** và cài lên iPhone bằng TrollStore, AltStore, SideStore hoặc Sideloadly (hoặc mở trực tiếp bằng Xcode sau khi chạy `xcodegen generate`).
