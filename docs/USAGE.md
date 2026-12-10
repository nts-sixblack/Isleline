# Use Isleline

[Tiếng Việt](#tiếng-việt) · [Install Isleline](INSTALL.md)

## Open the island

Click the island at the top of the screen to expand or collapse it. Click **…** or right-click the island for **Open Isleline Dashboard**, **Settings** and **Quit Isleline**. The dashboard opens automatically on the first launch. Open Isleline again from Finder or Spotlight to bring the dashboard or settings back if the island is hidden.

In **Settings → Island**, choose the main display, prefer a notched display, or follow the pointer. **Expand on hover** opens the island when you move the pointer over it. Click to keep it open until you click elsewhere. **Show in full-screen Spaces** controls visibility in full-screen apps. Use **Settings → Compact island** to choose whether the app icon and battery percentage appear at rest.

## Today and Audio

- **Today** shows the date, time, battery and current audio output. Some HDMI, USB and other devices manage their own volume. If Isleline shows a fixed output, adjust the volume on the device.
- In **Audio**, choose **Add audio** and select a compatible local file, such as MP3, M4A or WAV. The library copies the files into Isleline’s storage. Select a track to play it, use the slider to seek, and use the playback buttons to pause or skip.
- **Settings → Automatic activity** controls Now Playing and alerts for volume, output changes, charging and low battery. On macOS 14.2 or later, Core Audio can report the name of an app that is currently producing sound. Track titles and playback controls are available for the local player and the supported connections below.

## Spotify and YouTube

1. Open **Spotify desktop**, **Google Chrome**, or **Safari**. For YouTube, open a video on youtube.com and start playback.
2. For Chrome, enable **View → Developer → Allow JavaScript from Apple Events**. For Safari, first enable **Show features for web developers** under **Safari → Settings → Advanced**, then enable **Allow JavaScript from Apple Events** under **Safari → Settings → Developer**.
3. In **Isleline → Settings → Spotify and YouTube**, choose **Connect** for the running source and allow Automation when macOS prompts you. Connect each source you want to use.
4. In **Settings → Automatic activity**, turn on **Show now playing**. The connected title appears while playing, with a play/pause control on the island and in **Audio**. A paused item may remain available while its source stays open.

If connection fails, open **System Settings → Privacy & Security → Automation**, allow Isleline to control the source, then retry. If YouTube still shows no title, check the browser’s JavaScript setting and play the video again. Use **Disconnect** in Isleline to stop polling that source. You can also revoke the permission in macOS and turn off the browser setting.

## Focus and Shelf

- In **Focus**, choose **Focus** or **Break** and start, pause or reset the timer. The default durations are 25 and 5 minutes. Change them in **Settings → Focus timer**, where you can also enable a notification and approve it in macOS. The quick note is saved locally as you type.
- In **Shelf**, drop regular files from Finder or choose **Add files**. Open an imported file from its actions menu, drag out a copy, or choose **Save a copy**. **Remove** deletes the copy inside Isleline. Any source file and any copies you saved separately remain available.

## Startup and keyboard

- Put Isleline in **Applications**, then enable **Settings → Open at login**. If macOS requests approval, use **Open Login Items** in Isleline.
- When Isleline is active, press **⌘0** for the dashboard, **⌘I** for the island, **⌘,** for Settings and **⌘Q** to quit.
- Find the version in the dashboard’s **About** page. For help, include that version, your macOS version and a description of what you tried. [GitHub Issues](https://github.com/nts-sixblack/Isleline/issues)

## Tiếng Việt

[Hướng dẫn cài đặt](INSTALL.md#tiếng-việt)

### Mở đảo

Bấm đảo ở mép trên màn hình để mở rộng hoặc thu gọn. Bấm **…** hoặc bấm chuột phải trên đảo để mở **Bảng điều khiển Isleline**, **Cài đặt** hoặc **Thoát Isleline**. Bảng điều khiển tự mở ở lần đầu. Nếu đã ẩn đảo, mở Isleline lại từ Finder hoặc Spotlight để vào Cài đặt.

Trong **Cài đặt → Đảo**, chọn màn hình chính, ưu tiên màn hình có tai thỏ hoặc theo con trỏ. **Mở rộng khi rê chuột** cho phép mở ngay khi đưa con trỏ lên đảo. Bấm để giữ mở cho tới khi bấm ra ngoài. Dùng **Hiển thị trong không gian toàn màn hình** để chọn có hiện đảo trong app toàn màn hình hay không. Mục **Đảo thu gọn** có tùy chọn biểu tượng Isleline và phần trăm pin.

### Hôm nay và Âm thanh

- **Hôm nay** hiển thị ngày, giờ, pin và đầu ra âm thanh. Một số thiết bị HDMI, USB và các đầu ra khác tự quản lý âm lượng. Khi thấy đầu ra cố định, hãy chỉnh âm lượng trên thiết bị.
- Trong **Âm thanh**, chọn **Thêm âm thanh**, rồi chọn tệp cục bộ tương thích như MP3, M4A hoặc WAV. Isleline sao chép tệp vào thư viện. Chọn bài để phát, kéo thanh tiến độ để tua hoặc dùng nút tạm dừng và chuyển bài.
- **Cài đặt → Hiển thị tự động** có tùy chọn hiển thị âm thanh đang phát và báo thay đổi âm lượng, đầu ra, nguồn sạc hoặc pin yếu. Từ macOS 14.2, Core Audio có thể cho biết tên app đang phát tiếng. Tiêu đề và nút điều khiển có trong trình phát cục bộ và các kết nối hỗ trợ bên dưới.

### Spotify và YouTube

1. Mở **Spotify desktop**, **Google Chrome** hoặc **Safari**. Với YouTube, mở video trên youtube.com và phát video.
2. Với Chrome, bật **View → Developer → Allow JavaScript from Apple Events**. Với Safari, bật **Show features for web developers** trong **Safari → Settings → Advanced**, rồi bật **Allow JavaScript from Apple Events** trong **Safari → Settings → Developer**.
3. Trong **Isleline → Cài đặt → Spotify và YouTube**, bấm **Kết nối** bên cạnh nguồn đang mở rồi cấp quyền **Tự động hóa** khi macOS hỏi. Kết nối từng nguồn bạn muốn dùng.
4. Bật **Cài đặt → Hiển thị tự động → Hiện âm thanh đang phát**. Tiêu đề sẽ hiển thị khi phát, cùng nút phát/tạm dừng trên đảo và trong mục **Âm thanh**. Bài vừa tạm dừng có thể vẫn hiện khi nguồn còn mở.

Nếu kết nối lỗi, cho phép Isleline điều khiển ứng dụng nguồn trong **Cài đặt hệ thống → Quyền riêng tư & Bảo mật → Tự động hóa**, rồi thử lại. Nếu vẫn thiếu tiêu đề YouTube, kiểm tra cài đặt JavaScript trong trình duyệt và phát lại video. Chọn **Ngắt kết nối** để Isleline dừng đọc nguồn. Bạn cũng có thể thu hồi quyền trong macOS và tắt lại tùy chọn trong trình duyệt.

### Tập trung và Khay tệp

- Trong **Tập trung**, chọn **Tập trung** hoặc **Nghỉ**, rồi bắt đầu, tạm dừng hoặc đặt lại. Mặc định là 25 phút làm việc và 5 phút nghỉ. Chỉnh thời lượng và bật thông báo tùy chọn trong **Cài đặt → Hẹn giờ tập trung**. Ghi chú nhanh tự lưu trên máy khi bạn nhập.
- Trong **Khay tệp**, thả tệp từ Finder hoặc chọn **Thêm tệp**. Dùng menu của tệp để mở bản nhập, kéo bản sao ra ngoài, hoặc chọn **Lưu bản sao**. Khi xóa khỏi Khay, Isleline chỉ xóa bản nằm trong ứng dụng.

### Khởi động và phím tắt

- Đặt Isleline vào **Ứng dụng**, rồi bật **Cài đặt → Mở khi đăng nhập**. Nếu macOS yêu cầu phê duyệt, dùng nút mở mục đăng nhập trong Isleline.
- Khi Isleline đang hoạt động, **⌘0** mở bảng điều khiển, **⌘I** mở đảo, **⌘,** mở Cài đặt và **⌘Q** thoát ứng dụng.
- Xem phiên bản trong mục **Giới thiệu** ở bảng điều khiển. Khi cần hỗ trợ, gửi kèm phiên bản đó, phiên bản macOS và các bước bạn đã thử. [GitHub Issues](https://github.com/nts-sixblack/Isleline/issues)
