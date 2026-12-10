# Install Isleline

[Tiếng Việt](#tiếng-việt)

Isleline runs on macOS 14 or later. The DMG and ZIP contain the same Universal app for Apple silicon and Intel.

## Download and verify

1. Open the [latest GitHub release](https://github.com/nts-sixblack/Isleline/releases/latest) and download `Isleline-x.y.z.dmg` and `SHA256SUMS.txt` from that release.
2. In Terminal, run `shasum -a 256 ~/Downloads/Isleline-x.y.z.dmg`, substituting the downloaded file name and location. Compare the printed hash with the line for that DMG in `SHA256SUMS.txt`. If they differ, delete the download and get a fresh copy from the release.
3. Open the DMG, drag **Isleline** to the **Applications** shortcut, then eject the disk image. If you downloaded the ZIP instead, verify its corresponding hash, extract it, and move Isleline.app to Applications.

## Open for the first time

1. Open **Isleline** from Applications. The GitHub build is ad hoc signed and has no Apple notarization, so macOS may block the first launch.
2. If macOS says it cannot verify the developer, close the alert, open **System Settings → Privacy & Security**, then select **Open Anyway** for Isleline and confirm. [Apple’s instructions](https://support.apple.com/en-us/102445)
3. The dashboard opens on the first launch. Click the island at the top of the display to expand it. On a display without a notch, look just below the menu bar.

If **Open Anyway** is missing, try opening the copy in Applications again and check Privacy & Security immediately. On a managed Mac, the administrator may control this setting. If macOS still says the app is damaged after a verified fresh download, include the exact message, macOS version, and Isleline version in a [bug report](https://github.com/nts-sixblack/Isleline/issues/new/choose).

## Update or uninstall

- **Update.** Quit Isleline from the island’s **…** menu, download and verify the newer DMG, then replace the copy in Applications. GitHub builds use the same app container when the bundle identifier stays the same.
- **Uninstall.** Turn off **Settings → Open at login** if enabled, quit Isleline, and move it from Applications to the Trash. If you also want to delete app data, export any Shelf copies you want to keep first. The GitHub build stores its data in `~/Library/Containers/com.isleline.mac`. In Finder, use **Go → Go to Folder** and move that container to the Trash to remove local imports and settings.

[User guide](USAGE.md) · [Privacy policy](PRIVACY.md)

## Tiếng Việt

Isleline chạy trên macOS 14 trở lên. DMG và ZIP chứa cùng bản Universal dành cho Apple silicon và Intel.

### Tải và kiểm tra tệp

1. Mở [bản phát hành mới nhất trên GitHub](https://github.com/nts-sixblack/Isleline/releases/latest) rồi tải `Isleline-x.y.z.dmg` và `SHA256SUMS.txt` của cùng bản phát hành.
2. Trong Terminal, chạy `shasum -a 256 ~/Downloads/Isleline-x.y.z.dmg` và thay tên tệp, đường dẫn theo tệp vừa tải. So sánh mã in ra với dòng tương ứng trong `SHA256SUMS.txt`. Nếu hai mã khác nhau, xóa tệp vừa tải và tải lại từ GitHub Releases.
3. Mở DMG, kéo **Isleline** vào **Applications (Ứng dụng)** rồi đẩy ảnh đĩa ra. Nếu dùng ZIP, hãy đối chiếu mã SHA-256 của ZIP, giải nén và chuyển Isleline.app vào thư mục Ứng dụng.

### Mở lần đầu

1. Mở **Isleline** từ thư mục Ứng dụng. Bản GitHub được ký ad hoc và chưa được Apple công chứng, nên macOS có thể chặn lần mở đầu tiên.
2. Nếu macOS báo không xác minh được nhà phát triển, đóng thông báo, vào **Cài đặt hệ thống → Quyền riêng tư & Bảo mật**, chọn **Vẫn mở** cho Isleline rồi xác nhận. [Hướng dẫn của Apple](https://support.apple.com/en-us/102445)
3. Bảng điều khiển hiện khi mở lần đầu. Bấm đảo ở mép trên màn hình để mở rộng. Trên màn hình phẳng, đảo nằm ngay dưới thanh menu.

Nếu chưa thấy nút **Vẫn mở**, thử mở lại bản trong thư mục Ứng dụng rồi kiểm tra ngay mục Quyền riêng tư & Bảo mật. Với máy do cơ quan quản lý, thiết lập này có thể do quản trị viên kiểm soát. Nếu tải lại và đối chiếu đúng SHA-256 mà macOS vẫn báo ứng dụng bị hỏng, hãy gửi nội dung thông báo, phiên bản macOS và Isleline trong [báo cáo lỗi](https://github.com/nts-sixblack/Isleline/issues/new/choose).

### Cập nhật hoặc gỡ cài đặt

- **Cập nhật.** Thoát Isleline bằng menu **…** trên đảo, tải và kiểm tra DMG mới rồi thay bản cũ trong thư mục Ứng dụng. Các bản GitHub dùng cùng vùng dữ liệu nếu Bundle ID giữ nguyên.
- **Gỡ cài đặt.** Tắt **Cài đặt → Mở khi đăng nhập** nếu đã bật, thoát Isleline rồi chuyển ứng dụng từ thư mục Ứng dụng vào Thùng rác. Để xóa cả dữ liệu, hãy lưu những bản sao muốn giữ từ Khay tệp trước. Trong Finder, dùng **Đi → Đi tới thư mục** rồi chuyển `~/Library/Containers/com.isleline.mac` vào Thùng rác để xóa tệp đã nhập và thiết lập của bản GitHub.

[Hướng dẫn sử dụng](USAGE.md#tiếng-việt) · [Chính sách quyền riêng tư](PRIVACY.md#tiếng-việt)
