# Isleline cho macOS

Isleline biến khu vực quanh tai thỏ thành một bảng điều khiển. Trên màn hình phẳng, ứng dụng hiện dưới thanh menu. Bấm vào đảo để mở hoặc thu gọn. Mở menu **…** trên đảo để vào bảng điều khiển, Cài đặt hoặc thoát.

- **Hôm nay** hiển thị đồng hồ, ngày, trạng thái pin, nguồn sạc và âm lượng. Khi thiết bị âm thanh hỗ trợ, bạn có thể chỉnh âm lượng hoặc tắt tiếng.
- **Âm thanh** phát tệp đã nhập, hiển thị tiêu đề và nghệ sĩ nếu có metadata, hỗ trợ tua, tạm dừng và chuyển bài. Các thiết bị có đầu ra cố định dùng nút chỉnh âm lượng riêng.
- **Tập trung** có phiên làm việc, phiên nghỉ, ghi chú nhanh và thông báo tùy chọn khi hết giờ. Hẹn giờ dựa trên thời điểm kết thúc để giữ đúng tiến độ khi Mac ngủ.
- **Khay tệp** nhận tệp từ Finder hoặc hộp thoại chọn tệp. Kéo bản sao ra ngoài, mở, lưu ở nơi khác hoặc xóa bản sao khỏi ứng dụng.
- **Cài đặt** có vị trí hiển thị, tự mở khi rê chuột, tùy chọn toàn màn hình, thông báo âm lượng và tự chạy khi đăng nhập. Bật **Mở khi đăng nhập** sau khi đặt app trong thư mục Ứng dụng.

Trong **Cài đặt → Hiển thị tự động**, bạn có thể bật hoặc tắt âm thanh đang phát, hiệu ứng đổi âm lượng, thông báo đổi đầu ra và cảnh báo nguồn điện. Đảo hiển thị tên bài khi phát từ thư viện Isleline. Từ macOS 14.2, Isleline cũng có thể hiển thị tên ứng dụng đang xuất âm thanh qua Core Audio.

### Spotify và YouTube trên Dynamic Island

- Mở Spotify desktop, Google Chrome hoặc Safari. Trong **Cài đặt → Spotify và YouTube** của Isleline, chọn **Kết nối** cho nguồn phát rồi cấp quyền Tự động hóa khi macOS hỏi.
- Với YouTube, bật **Allow JavaScript from Apple Events** trong **View → Developer** của Chrome, hoặc **Safari → Settings → Developer**. Safari có thể yêu cầu bật **Show features for web developers** trong **Settings → Advanced** trước.
- Bật **Hiện âm thanh đang phát** để hiện tiêu đề cùng nút phát/tạm dừng. Island giữ bài hoặc video vừa tạm dừng khi nguồn phát vẫn còn mở. Chọn **Ngắt kết nối** để dừng đọc nguồn đó.

Giao diện tiếng Việt và tiếng Anh theo ngôn ngữ ứng dụng trong macOS.

## Cài đặt trên máy Mac

1. Tải DMG từ [GitHub Releases](https://github.com/nts-sixblack/Isleline/releases/latest). Isleline hỗ trợ macOS 14 trở lên trên cả Apple silicon và Intel.
2. Mở DMG và kéo Isleline vào thư mục **Applications**.
3. Bản GitHub được ký ad hoc và chưa được Apple công chứng. Nếu macOS chặn app, hãy đối chiếu SHA-256 của tệp tải về với `SHA256SUMS.txt` trên trang phát hành, rồi chạy lệnh dưới đây và mở Isleline từ **Applications**.

```sh
xattr -dr com.apple.quarantine /Applications/Isleline.app
```

## Build từ mã nguồn

Mở [Isleline.xcodeproj](Isleline.xcodeproj) trong Xcode 26 và chọn **Run**, hoặc chạy từ Terminal.

```sh
xcodebuild -project Isleline.xcodeproj -scheme Isleline -configuration Debug \
  -destination 'platform=macOS' -derivedDataPath DerivedData build
```

Chạy `Scripts/build-release.sh` để tạo DMG, ZIP và tệp SHA-256 trong `Build/dist/`. GitHub Actions đóng gói và tạo bản phát hành khi đẩy tag khớp phiên bản ứng dụng, ví dụ `v1.0.0`.

Isleline dùng App Sandbox và không có SDK bên thứ ba, quảng cáo hay IAP. Xem [hồ sơ Mac App Store](Release/SUBMISSION.md) để ký, điền metadata và nộp duyệt.

Chạy `Scripts/check.sh` từ Terminal trên macOS để kiểm tra hẹn giờ và các thao tác lưu tệp.
