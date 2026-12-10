# Chuẩn bị phát hành Isleline trên Mac App Store

Hồ sơ áp dụng cho Isleline **1.0.1 (build 2)**. Đối chiếu lại phiên bản và số build trong Xcode trước mỗi lần nộp. Bản cài public hiện được phân phối qua [GitHub Releases](https://github.com/nts-sixblack/Isleline/releases/latest).

## Hồ sơ có sẵn

| Mục | Tệp |
| --- | --- |
| Dự án ký và đóng gói | [Isleline.xcodeproj](../Isleline.xcodeproj) |
| Tên, mô tả, từ khóa tiếng Việt và tiếng Anh | [APP-STORE-METADATA.md](APP-STORE-METADATA.md) |
| Luồng thử để gửi App Review | [REVIEW-NOTES.md](REVIEW-NOTES.md) |
| Ảnh Mac 2880 × 1800 | [Screenshots](Screenshots/) |
| Trang giới thiệu, hỗ trợ và quyền riêng tư song ngữ | [site](site/) |
| Privacy manifest và entitlements | [PrivacyInfo.xcprivacy](../Isleline/Resources/PrivacyInfo.xcprivacy), [Isleline.entitlements](../Config/Isleline.entitlements) |
| Cấu hình nhà phát hành | [Publisher.example.xcconfig](../Config/Publisher.example.xcconfig) |

## Ký và chuẩn bị App Store Connect

1. Xác nhận tên hiển thị còn khả dụng trong App Store Connect. Chọn Team có Apple Developer Program, đăng ký Bundle ID cho Isleline và tạo bản ghi app cho macOS. Chọn Utilities, mức giá Free và SKU nội bộ.
2. Đưa cả thư mục `Release/site`, gồm `assets`, lên máy chủ HTTPS công khai. Trang có sẵn liên kết hỗ trợ qua GitHub Issues. Kiểm tra thông tin liên hệ của nhà phát hành đáp ứng yêu cầu ở tài khoản App Store Connect, rồi mở thử trang hỗ trợ và `privacy.html`. [App Review](https://developer.apple.com/app-store/review/)
3. Sao chép `Config/Publisher.example.xcconfig` thành `Config/Publisher.xcconfig`. Điền Team ID, Bundle ID đã đăng ký, bản quyền và hai URL đã xuất bản. Cấu hình này ghi đè đường dẫn hướng dẫn và quyền riêng tư trên GitHub đang dùng mặc định trong mục **Giới thiệu**.
4. Chọn **Product → Archive** với scheme Isleline và đích generic Mac. Từ Organizer, chọn **Distribute App → App Store Connect**. Ký bằng tài khoản của nhà phát hành, xác thực bản build, rồi upload. Bản archive unsigned dùng để kiểm tra cấu trúc và kiến trúc trong workspace. Hãy tạo archive có chữ ký của nhà phát hành trước khi tải lên. [Apple hướng dẫn upload build](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/).
5. Điền metadata, ảnh, các URL, thông tin liên hệ App Review và nội dung trong Review Notes. Chọn **Data Not Collected** theo hành vi của bản build này. Trả lời bảng phân loại độ tuổi theo những gì app làm. App phát các tệp người dùng chọn và không cung cấp kho nội dung trực tuyến. Kiểm tra câu hỏi quyền nội dung, xuất khẩu và tình trạng thương nhân theo tài khoản và thị trường phân phối. [App Privacy](https://developer.apple.com/help/app-store-connect/reference/app-information/app-privacy/).
6. Chọn build trên App Store Connect, hoàn tất kiểm thử bằng TestFlight và gửi App Review. Có thể chọn phát hành thủ công để chủ động thời điểm lên Store. [Submit an app](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app/).

Khai báo và giải thích entitlement `com.apple.security.temporary-exception.apple-events` cho ba nguồn phát tùy chọn trong phần App Sandbox Entitlement Usage Information. Điền mã phản hồi đã gửi Apple khi có. Kiểm thử cả luồng đồng ý và từ chối quyền trong bản được ký để nộp. [Apple App Sandbox Temporary Exception Entitlements](https://developer.apple.com/library/archive/documentation/Miscellaneous/Reference/EntitlementKeyReference/Chapters/AppSandboxTemporaryExceptionEntitlements.html)

## Kiểm thử trước khi nộp

| Kịch bản | Kết quả cần thấy |
| --- | --- |
| MacBook có tai thỏ và màn hình ngoài không có tai thỏ | Island ở đúng mép trên. Bật hoặc tắt rê chuột, ghim bằng cách bấm, thu gọn khi bấm ra ngoài và mở lại bằng cách bấm vào đảo. Kiểm tra menu chuột phải, Cài đặt và mở lại từ Finder khi đảo bị ẩn. |
| Spaces, toàn màn hình, màn hình ngủ và đổi bố trí màn hình | Island di chuyển tới màn hình đã chọn và phản ánh cài đặt toàn màn hình. |
| Loa tích hợp, tai nghe, HDMI hoặc thiết bị âm thanh có mức âm lượng cố định | Tên đầu ra đổi đúng. Slider và tắt tiếng phản ánh khả năng của thiết bị. Thay đổi âm lượng bên ngoài hiện trên island khi bật tùy chọn. |
| Thêm nhiều tệp âm thanh, tua, chuyển bài, kết thúc bài | Trình phát cục bộ mở tệp hợp lệ và xử lý tệp lỗi. |
| Spotify desktop, YouTube trong Chrome và Safari | Chỉ đọc nguồn đã kết nối. Hiển thị đúng tiêu đề và phát/tạm dừng được khi cấp quyền. Từ chối quyền và ngắt kết nối vẫn cho phép phát tệp cục bộ. |
| Hẹn giờ và ghi chú | Tạm dừng, tiếp tục, khởi động lại app và ngủ/thức vẫn cho kết quả đúng. Kiểm tra cả trạng thái chấp thuận và từ chối thông báo. |
| Khay tệp | Thả từ Finder, kéo sang nơi khác, lưu bản sao, ghi đè khi người dùng đã xác nhận và xóa bản sao đã nhập. |
| Bản cài đặt đã ký | Bật và tắt Mở khi đăng nhập, sau đó đăng xuất và đăng nhập lại. Xác thực quyền người dùng, link hỗ trợ và link quyền riêng tư. |
| Tiếng Việt, VoiceOver và bàn phím | Điều hướng đến các nút chính, đọc tên điều khiển, chỉnh hẹn giờ bằng bàn phím và nhập ghi chú. |

[Yêu cầu kích thước ảnh Mac](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications) · [Hướng dẫn đóng gói GitHub](../CONTRIBUTING.md#package-a-github-release)
