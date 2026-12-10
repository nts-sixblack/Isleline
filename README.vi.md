<p align="center">
  <img src="Release/site/assets/icon.png" width="112" height="112" alt="Biểu tượng Isleline">
</p>

<h1 align="center">Isleline</h1>

<p align="center">Xem pin, điều khiển âm thanh, hẹn giờ tập trung và cất tệp ngay ở mép trên màn hình Mac.</p>

<p align="center">
  <a href="https://github.com/nts-sixblack/Isleline/releases/latest"><strong>Tải cho macOS</strong></a> ·
  <a href="docs/INSTALL.md#ti%E1%BA%BFng-vi%E1%BB%87t">Cài đặt</a> ·
  <a href="docs/USAGE.md#ti%E1%BA%BFng-vi%E1%BB%87t">Cách sử dụng</a> ·
  <a href="README.md" lang="en">English</a>
</p>

![Đảo đang mở cùng trang Hôm nay, hiển thị pin và điều khiển đầu ra âm thanh](Release/site/assets/01-today.webp)

Isleline là tiện ích mã nguồn mở cho macOS. Trên MacBook có tai thỏ, đảo ôm quanh camera. Trên màn hình phẳng, đảo xuất hiện ngay bên dưới thanh menu. Bấm vào đảo để dùng các điều khiển nhanh hoặc mở bảng điều khiển để xem rộng hơn. Giao diện có tiếng Anh và tiếng Việt.

## Tính năng

| Mục | Bạn có thể làm gì |
| --- | --- |
| **Hôm nay** | Xem giờ, ngày, mức pin và nguồn điện. Chỉnh hoặc tắt âm lượng nếu thiết bị đầu ra hỗ trợ. |
| **Âm thanh** | Thêm tệp âm thanh, phát, tạm dừng, tua và chuyển bài. Bạn cũng có thể kết nối Spotify hoặc YouTube để xem tiêu đề và phát/tạm dừng từ đảo. |
| **Tập trung** | Hẹn phiên làm việc hoặc nghỉ, ghi chú nhanh và bật thông báo tùy chọn. Hẹn giờ giữ mốc kết thúc khi Mac ngủ. |
| **Khay tệp** | Thả tệp từ Finder, mở bản sao đã nhập, hoặc kéo hay lưu bản sao sang nơi khác. |
| **Cài đặt** | Chọn màn hình, mở rộng khi rê chuột, hiển thị trong chế độ toàn màn hình, chọn hoạt động hiện trên đảo và mở khi đăng nhập. |

| Âm thanh | Tập trung | Khay tệp |
| --- | --- | --- |
| ![Thư viện âm thanh và các nút điều khiển](Release/site/assets/02-audio.webp) | ![Hẹn giờ tập trung và ghi chú nhanh](Release/site/assets/03-focus.webp) | ![Khay tệp với các bản sao mẫu](Release/site/assets/04-shelf.webp) |

[Ảnh độ phân giải gốc](Release/Screenshots/)

## Cài đặt và sử dụng

1. Tải DMG từ [GitHub Releases](https://github.com/nts-sixblack/Isleline/releases/latest). Bản Universal chạy trên macOS 14 trở lên, hỗ trợ Apple silicon và Intel.
2. Mở DMG và kéo **Isleline** vào **Applications (Ứng dụng)**. Bản GitHub được ký ad hoc và chưa được Apple công chứng. Xem [hướng dẫn cài đặt](docs/INSTALL.md#tiếng-việt) để kiểm tra tệp tải về và xử lý yêu cầu xác nhận của macOS.
3. Mở Isleline. Bảng điều khiển hiện ở lần đầu. Menu **…** trên đảo có lối vào bảng điều khiển, Cài đặt và lệnh thoát.

Để dùng Spotify desktop hoặc YouTube trong Chrome hay Safari, mở **Cài đặt → Spotify và YouTube**, kết nối từng nguồn và cấp quyền Tự động hóa. Xem [cách kết nối và xử lý lỗi](docs/USAGE.md#spotify-và-youtube).

## Quyền riêng tư

Isleline lưu tệp đã nhập, ghi chú, hẹn giờ và thiết lập trên máy Mac. Ứng dụng dùng App Sandbox, không có tài khoản, quảng cáo, phân tích hành vi hay mua hàng trong ứng dụng. Kết nối Spotify và YouTube là tùy chọn và dùng Apple Events ngay trên máy. [Chính sách quyền riêng tư](docs/PRIVACY.md#tiếng-việt)

## Build và đóng góp

Dùng **Xcode 26.2 trở lên**, mở `Isleline.xcodeproj` và chọn **Run**. Chạy `Scripts/check.sh` để kiểm tra và `Scripts/build-release.sh` để đóng gói DMG, ZIP và SHA-256. [Hướng dẫn build và đóng góp](CONTRIBUTING.md)

[Báo lỗi hoặc góp ý](https://github.com/nts-sixblack/Isleline/issues) · [Lịch sử phiên bản](CHANGELOG.md) · [Hồ sơ Mac App Store](Release/SUBMISSION.md) · [Giấy phép MIT](LICENSE)
