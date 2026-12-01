# BÁO CÁO KIỂM TRA & HOÀN THIỆN UI/UX ĐA NỀN TẢNG (FINAL UI/UX AUDIT)

- **Đề tài:** Nghiên cứu xây dựng mô hình Machine Learning trong đánh giá và dự báo rủi ro tín dụng khách hàng
- **Sinh viên thực hiện:** Nguyễn Trọng Thể — MSSV: `1150080117`
- **Ngày kiểm tra & triển khai:** `2026-12-01`
- **Phạm vi chỉnh sửa:** Tầng giao diện người dùng (UI/UX) Flutter Mobile (`Android`) & `Flutter Web` trong `F:\DATN\project\mobile`. **Không thay đổi** mô hình XGBoost, 23 biến đầu vào, 33 đặc trưng FE, RobustScaler, ngưỡng `0.60`, logic dự báo, logic SHAP, FastAPI backend, API contract, cấu trúc PostgreSQL, notebook hay báo cáo Word.
- **Trạng thái tổng quan:**
  - UI/UX, Font cục bộ, Responsive (`320`–`1920` px, text scale `100%`–`150%`), `flutter analyze`, `flutter test`, E2E local FastAPI (Chrome & Edge), APK Release, Flutter Web Production trên Vercel, và đồng bộ GitHub: **PASS**.
  - Kiểm thử trực tiếp trên thiết bị thật **OPPO Find X9 Pro** qua ADB và kiểm thử ghi/đọc **PostgreSQL thật** qua SSH Tunnel `127.0.0.1:15432` và **E2E FastAPI Public Cloud**: **BLOCKED** (thiết bị chưa kết nối ADB, SSH tunnel PostgreSQL offline, và chưa có URL FastAPI public trên cloud).

---

## 1. Danh sách lỗi UI/UX phát hiện

1. **Dropdown trình độ học vấn (`EDUCATION`) tràn khung trên màn hình nhỏ:** Nhãn `"3 - Trung học phổ thông (High School)"` quá dài và thiếu kiểm soát tràn dòng trên màn hình điện thoại.
2. **Trường độ tuổi (`AGE`) bị cắt nhãn và helper text:** Label `"Độ tuổi (AGE) *"` bị cắt thành `"Độ tuổi (..."`, helper text `"Từ 18 đến 100 tuổi"` bị cắt thành `"Từ 18 đến 1..."`, bị lệch chiều cao với dropdown Giới tính.
3. **Dropdown lịch sử trả nợ (`PAY_0`, `PAY_2`..`PAY_6`) bị cắt chữ:** Giá trị `"0: Trả tối thiểu"` bị cắt thành `"0: Trả tối"` trên chiều rộng điện thoại.
4. **Thanh Quick Presets cuộn ngang khuất nút thứ 3 và nhãn dễ gây nhầm lẫn:** Nút preset thứ 3 (`Rủi ro cao (>=60%)`) bị đẩy ra ngoài khung nhìn ở màn hình `360px`, đồng thời nhãn `"Rủi ro thấp (<30%)"` và `"Bình thường (~14%)"` gắn phần trăm cứng gây hiểu lầm với ngưỡng phân loại `0.60`.
5. **Font chữ phụ thuộc font hệ thống thiết bị (gây hiển thị dạng chữ viết tay trên thiết bị tùy chỉnh) và thiếu glyph mũi tên trên Web:** `AppTheme` đặt `fontFamily: null`, khiến app kế thừa font tùy chỉnh của hệ điều hành Android (trên thiết bị OEM có theme chữ viết tay) và trên Flutter Web chuỗi `"↑ Risk"` / `"↓ Risk"` hiển thị ô lỗi glyph (`⌧ Risk`) do Roboto mặc định thiếu glyph `↑`/`↓`.
6. **Chưa chuẩn hóa ngôn ngữ Việt–Anh và có cụm từ mang tính khẳng định tuyệt đối ở màn hình Kết quả:** Còn xen kẽ tiếng Anh (`(Quick Presets)`, `(High School)`, `(Single)`, `(Married)`), và màn hình kết quả dùng cụm `"AN TOÀN: ĐỦ TIÊU CHUẨN TÍN DỤNG"` / `"CẢNH BÁO: KHÁCH HÀNG VỠ NỢ"`.
7. **Các lỗi tràn/cắt và kích thước chạm (`< 48dp`) trên 5 màn hình:**
   - Màn hình Home: Dòng tên trường trong `BankingHeader` bị cắt `...MÔI TRƯỜ...`; mô tả thẻ hành động bị cắt `...xác suất v...`; nút refresh trạng thái dùng `padding: EdgeInsets.zero, constraints: BoxConstraints()` nhỏ hơn `48dp`; 3 ô metric cuối có nguy cơ cắt chữ ở `320px` / `150%`.
   - Màn hình Input Form: Nút loading `"Đang đánh giá rủi ro qua XGBoost Tuned..."` nằm trong `Row` không có `Flexible` gây nguy cơ overflow ở `320px` / `150%`.
   - Màn hình Result: Hai chữ trên thanh tiến trình `"Thước đo Rủi ro..."` và `"Dưới ngưỡng rủi ro"` trong `Row` không bọc `Flexible`/`Wrap`; 2 nút đáy chưa stack ở `320px` khi phóng chữ `150%`; tiêu đề AppBar bị cắt `...` trên `360px`.
   - Màn hình History: Trạng thái trống/lỗi nằm trong `Center` không cuộn được (không pull-to-refresh được và dễ overflow khi xoay ngang hoặc phóng chữ lớn); kích thước nút phân trang `34x34` nhỏ hơn vùng chạm chuẩn.
   - Màn hình Settings: `TextField` URL chỉ 1 dòng khó xem URL dài; hàng `"Kết nối Thành công"` thiếu `Expanded`; `_buildInfoRow` đặt ngưỡng `300px` làm màn hình `360px` (`maxWidth = 296px`) bị xếp dọc căn giữa.

---

## 2. Nguyên nhân kỹ thuật của từng lỗi

| Hạng mục | Nguyên nhân kỹ thuật gốc |
|---|---|
| Dropdown `EDUCATION`, `SEX`, `MARRIAGE` | `DropdownButtonFormField<int>` thiếu `isExpanded: true`, thiếu `selectedItemBuilder` để rút gọn nhãn khi đóng, thiếu `TextOverflow.ellipsis` và đặt `itemHeight` mặc định hạn chế khả năng wrap khi mở menu. |
| Trường `AGE` bị cắt | Đặt `AGE` và `SEX` chung `Row(Expanded(flex: 2), Expanded(flex: 3))` ở mọi viewport; trên màn hình `360px` cột `AGE` chỉ còn ~`110–125px`, trừ `prefixIcon` `48px` và padding chỉ còn ~`60px`, khiến `labelText` và `helperText` bị cắt. |
| Lịch sử trả nợ `PAY_0..PAY_6` | Bố cục cố định `Row(flex: 4, flex: 4)` khiến dropdown chỉ còn ~`140px` tổng chiều rộng trên màn hình `360px`, không đủ hiển thị `"0: Trả tối thiểu"` hoặc `"8: Chậm từ 8 tháng trở lên"`. |
| Quick Presets khuất & gây hiểu lầm | Dùng `SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(...))` thay vì `Wrap`; nhãn gắn cứng `(<30%)` và `(~14%)` trong khi `presetNormal` thực tế đạt `13.94%` (`Low Risk` trong tầng hiển thị và `Non-Default` theo ngưỡng `0.60`). |
| Font chữ viết tay & glyph `⌧` | `AppTheme.lightTheme` đặt `fontFamily: null` và `pubspec.yaml` không khai báo font asset cục bộ nên Android dùng font hệ thống của máy (OEM theme font); trên Web, `src/prediction.py` trả ký tự `↑`/`↓` mà font `Roboto` không có trong `cmap`, dẫn đến ký tự tofu `⌧`. |
| Overflow khi loading & xoay màn hình | `Row` loading không bọc `Flexible` cho `Text`; `PredictionHistoryScreen` không bọc trạng thái empty/error trong `SingleChildScrollView`; các màn hình chưa dùng `LayoutBuilder` + `MediaQuery.textScalerOf` để chuyển sang layout 1 cột ở viewport hẹp hoặc phóng chữ `130%–150%`. |

---

## 3. Danh sách file đã chỉnh sửa

- [pubspec.yaml](file:///F:/DATN/project/mobile/pubspec.yaml) — Tăng phiên bản lên `1.0.2+3`, khai báo bundle font `AppRoboto` (6 weights/styles).
- `F:\DATN\project\mobile\assets\fonts\` *(tạo mới)* — Sao chép cục bộ `roboto-light.ttf`, `roboto-regular.ttf`, `roboto-italic.ttf`, `roboto-medium.ttf`, `roboto-bold.ttf`, `roboto-black.ttf`, `roboto_license.txt` (Apache-2.0).
- [app_theme.dart](file:///F:/DATN/project/mobile/lib/theme/app_theme.dart) — Chuẩn hóa Material 3 tokens (`#087C45`, `#F5F7FA`, `#FFFFFF`, `#1F2937`, `#64748B`, `#DC2626`), áp dụng `fontFamily: 'AppRoboto'`, radius `12–14px`, nút bấm/icon `minimumSize >= 48dp`, `helperMaxLines: 2`, `errorMaxLines: 2`.
- [banking_components.dart](file:///F:/DATN/project/mobile/lib/widgets/banking_components.dart) — Thêm `ResponsivePageContainer` (`maxWidth: 920`), sửa cắt chữ ở `BankingHeader`, `BankingActionCard`, `SystemStatusTile`, cập nhật `RiskBadge` trung tính (`NON-DEFAULT` / `DEFAULT`).
- [home_dashboard_screen.dart](file:///F:/DATN/project/mobile/lib/screens/home_dashboard_screen.dart) — Responsive grid cho action cards, metric boxes (`Wrap` khi hẹp/phóng chữ), status tiles, bỏ giới hạn hit-area `< 48dp` của nút refresh và nút cài đặt lỗi, bọc AppBar title bằng `FittedBox`.
- [customer_input_form_screen.dart](file:///F:/DATN/project/mobile/lib/screens/customer_input_form_screen.dart) — Đổi Quick Presets sang `Wrap` 3 nút `minHeight: 48` với tên trung tính kiểm chứng từ API; tách `AGE`/`SEX` và `PAY_0..PAY_6` thành 2 hàng trên màn hình hẹp hoặc text scale lớn và 2 cột trên màn hình rộng; thêm `isExpanded: true`, `selectedItemBuilder`, `itemHeight: null`; chuẩn hóa tiếng Việt; thêm `Flexible` cho loading state; thêm optional `predictHandler` phục vụ unit/widget test payload parity.
- [prediction_result_screen.dart](file:///F:/DATN/project/mobile/lib/screens/prediction_result_screen.dart) — Thay câu khẳng định tuyệt đối bằng ngôn ngữ DSS tham khảo; thay chip text `↑ Risk` / `↓ Risk` bằng icon Material (`Icons.arrow_upward_rounded` / `Icons.arrow_downward_rounded`) + nhãn tiếng Việt (`Tăng rủi ro` / `Giảm rủi ro`) kèm thanh tỷ lệ SHAP trực quan; sửa overflow ở thước đo & nút đáy.
- [prediction_history_screen.dart](file:///F:/DATN/project/mobile/lib/screens/prediction_history_screen.dart) — Bọc trạng thái loading/empty/error trong `SingleChildScrollView` + `ConstrainedBox` để pull-to-refresh hoạt động và không tràn ở màn hình ngang/phóng chữ lớn; cải thiện responsive history card và vùng chạm phân trang (`44dp` minHeight).
- [settings_screen.dart](file:///F:/DATN/project/mobile/lib/screens/settings_screen.dart) — Cho phép ô `API Base URL` hiển thị nhiều dòng (`minLines: 1, maxLines: 3`), đồng bộ nút gợi ý `minHeight: 48`, sửa lỗi căn giữa trên `360px` tại `_buildInfoRow`, hiển thị `databaseStatusMessage` thực tế từ `/health`, cập nhật hiển thị `v1.0.2+3`.
- [index.html](file:///F:/DATN/project/mobile/web/index.html) & [manifest.json](file:///F:/DATN/project/mobile/web/manifest.json) — Đồng bộ tiêu đề trang, `theme_color: "#087C45"`, `background_color: "#F5F7FA"`.
- [widget_test.dart](file:///F:/DATN/project/mobile/test/widget_test.dart) & [responsive_audit_test.dart](file:///F:/DATN/project/mobile/test/responsive_audit_test.dart) — Cập nhật test cho nhãn mới, kiểm chứng dropdown `EDUCATION`, kiểm chứng payload JSON 23 biến cho cả 3 Quick Presets và loading state `320px`, và bổ sung ma trận kiểm thử `11 viewports × 4 text scales × 5 screens`.

---

## 4. Nội dung trước và sau khi chỉnh sửa

| Vị trí | Trước chỉnh sửa | Sau chỉnh sửa |
|---|---|---|
| Font Theme (`app_theme.dart`) | `fontFamily: null` (dùng font hệ thống thiết bị) | `fontFamily: 'AppRoboto'` (6 file Roboto TTF cục bộ trong `assets/fonts/`, không phụ thuộc CDN/font OEM) |
| Tiêu đề biểu mẫu (`customer_input_form_screen.dart`) | `Dữ liệu mẫu thử nghiệm (Quick Presets):` | `Dữ liệu mẫu thử nghiệm:` |
| Preset buttons | `SingleChildScrollView` ngang: `Rủi ro thấp (<30%)`, `Bình thường (~14%)`, `Rủi ro cao (>=60%)` | `Wrap` hiển thị đủ 3 nút (`minHeight: 48`): `Mẫu rủi ro thấp`, `Mẫu khách hàng thông thường`, `Mẫu rủi ro cao` |
| Phân đoạn 1 & 2 | `1. Thông tin Định danh & Hạn mức`; `2. Lịch sử Trạng thái Trả nợ (6 tháng)` | `1. Thông tin khách hàng và hạn mức`; `2. Lịch sử trả nợ (6 tháng)` |
| `AGE` & `SEX` | Cố định `Row(flex: 2, flex: 3)` làm cắt `Độ tuổi (...` | `LayoutBuilder`: 2 hàng riêng trên mobile (`< 460px` hoặc text scale `> 1.15`), 2 cột đều trên tablet/desktop |
| `EDUCATION` | `3 - Trung học phổ thông (High School)` tràn khung | Menu mở: `3 – Trung học phổ thông`; Ô đóng (`selectedItemBuilder`): `3 – THPT` + `isExpanded: true` |
| `MARRIAGE` | `1 - Đã kết hôn (Married)` / `2 - Độc thân (Single)` / `3 - Khác (Others)` | `1 – Đã kết hôn` / `2 – Độc thân` / `3 – Khác` + `isExpanded: true` |
| `PAY_0..PAY_6` | Cố định `Row(flex: 4, flex: 4)` cắt `"0: Trả tối"` | `LayoutBuilder`: dropdown nằm full-width bên dưới tên tháng trên màn hình nhỏ (`< 480px`), 2 cột trên màn hình rộng |
| Kết quả & SHAP (`prediction_result_screen.dart`) | `AN TOÀN: ĐỦ TIÊU CHUẨN TÍN DỤNG`, `CẢNH BÁO: KHÁCH HÀNG VỠ NỢ`, text `↑ Risk`/`↓ Risk` (lỗi `⌧` trên Web) | `DỰ BÁO: NGUY CƠ RỦI RO THẤP (NON-DEFAULT)` / `DỰ BÁO: NGUY CƠ VỠ NỢ CAO (DEFAULT)`, ngôn ngữ DSS tham khảo, icon Material + `Tăng rủi ro` / `Giảm rủi ro` + thanh tỷ lệ |

---

## 5. Ảnh chụp giao diện trước và sau

Thư mục lưu ảnh bằng chứng: `F:\DATN\audit\ui_ux_20261201\` (và ảnh trước hotfix ở `F:\DATN\audit\hotfix_20261130\`).

- **Trước chỉnh sửa (Input Form `360×800`):** [before_input_360.png](file:///F:/DATN/audit/ui_ux_20261201/before_input_360.png) — Ghi nhận rõ preset thứ 3 bị khuất, nhãn `"Độ tuổi (..."` và `"Từ 18 đến 1..."` bị cắt, dropdown trả nợ cắt `"0: Trả tối"`, nhãn còn tiếng Anh.
- **Trước chỉnh sửa (Result/SHAP `web_prediction.png`):** [web_prediction.png](file:///F:/DATN/audit/hotfix_20261130/web_prediction.png) — Ghi nhận lỗi glyph `⌧ Risk` trên chip SHAP.
- **Sau chỉnh sửa (`360×800`, `393×851`, `1280×800`):**
  - Home (`360×800`): [after_home_360.png](file:///F:/DATN/audit/ui_ux_20261201/after_home_360.png)
  - Input Form (`360×800`): [after_input_360.png](file:///F:/DATN/audit/ui_ux_20261201/after_input_360.png)
  - Dropdown `EDUCATION` đang mở (`360×800`): [after_input_edu_open_360.png](file:///F:/DATN/audit/ui_ux_20261201/after_input_edu_open_360.png)
  - Lịch sử trả nợ `PAY_0..PAY_6` (`360×800`): [after_pay_status_360.png](file:///F:/DATN/audit/ui_ux_20261201/after_pay_status_360.png)
  - Input Form Desktop (`1280×800`): [after_input_1280.png](file:///F:/DATN/audit/ui_ux_20261201/after_input_1280.png)
  - Result High Risk `75.70%` (`360×800`): [after_result_high_360.png](file:///F:/DATN/audit/ui_ux_20261201/after_result_high_360.png)
  - Giải thích SHAP không lỗi glyph (`360×800`): [after_shap_360.png](file:///F:/DATN/audit/ui_ux_20261201/after_shap_360.png)
  - History Empty State (`360×800`): [after_history_360.png](file:///F:/DATN/audit/ui_ux_20261201/after_history_360.png)
  - Settings (`360×800`): [after_settings_360.png](file:///F:/DATN/audit/ui_ux_20261201/after_settings_360.png)
  - Live Production Vercel (`393×851`): [prod_vercel_input_393.png](file:///F:/DATN/audit/ui_ux_20261201/prod_vercel_input_393.png)

---

## 6. Kết quả Responsive Testing

| Hạng mục kiểm thử | Trạng thái | Chi tiết bằng chứng |
|---|---|---|
| Widget Responsive Matrix (`320, 360, 393, 412, 430, 640×360, 768, 1024×768, 1280, 1440, 1920`) × Text Scaling (`100%, 115%, 130%, 150%`) trên cả 5 màn hình | **PASS** | `220/220` tổ hợp render trong `test/responsive_audit_test.dart`, `0` lỗi `RenderFlex overflowed`, `0` exception. |
| Chrome Flutter Web Release (`320, 360, 393, 412, 430, 768, 1280, 1440, 1920`) | **PASS** | Kiểm chứng bằng Playwright + `chrome.exe`, `0` pageErrors, `0` consoleErrors, `0` external CDN requests. |
| Microsoft Edge Flutter Web Release (`360×800` + E2E 3 presets) | **PASS** | Kiểm chứng bằng Playwright + `msedge.exe`, `0` pageErrors, `0` consoleErrors, `0` external CDN requests. |
| Thiết bị thật **OPPO Find X9 Pro** qua ADB | **BLOCKED** | `adb.exe devices -l` trả về danh sách thiết bị rỗng (`List of devices attached` trống), không có thiết bị Android cắm cáp/kết nối ADB tại thời điểm kiểm thử. |

---

## 7. Kết quả Flutter Analyze

- Lệnh chạy sau chỉnh sửa cuối cùng: `flutter analyze --no-pub` (SDK `Flutter 3.47.2` / `Dart 3.13.2`).
- Kết quả: **PASS** — `No issues found! (ran in 10.0s)`.

---

## 8. Kết quả Flutter Test

- Lệnh chạy sau chỉnh sửa cuối cùng: `flutter test --no-pub`.
- Kết quả: **PASS** — `10/10` test cases đạt trong `22s`:
  1. `test/api_config_test.dart`: `ApiConfig falls back cleanly and normalizes trailing slashes` (**PASS**)
  2. `test/responsive_audit_test.dart`: `Responsive matrix: all 5 screens pass 11 viewports x 4 text scales without overflow` (**PASS**)
  3. `test/responsive_audit_test.dart`: `CustomerInputFormScreen validates AGE bounds 18..100 without altering validation rules` (**PASS**)
  4. `test/widget_test.dart`: `Test 1` Home Dashboard + `AppRoboto` font (**PASS**)
  5. `test/widget_test.dart`: `Test 2` Home `320×640` no overflow (**PASS**)
  6. `test/widget_test.dart`: `Test 3` Input Form + Quick Presets + mở dropdown `EDUCATION` (`3 – Trung học phổ thông` / `3 – THPT`) + `0: Trả tối thiểu` (**PASS**)
  7. `test/widget_test.dart`: `Test 4` Payload parity cả 3 Quick Presets + loading state ở `320px` không overflow (**PASS**)
  8. `test/widget_test.dart`: `Test 5` Result screen non-absolute labels + iconized SHAP chips (**PASS**)
  9. `test/widget_test.dart`: `Test 6` Settings screen + long URL input ở `320px` (**PASS**)
  10. `test/widget_test.dart`: `Test 7` History pagination (`10` dòng/trang), empty state và error state ở `320px` (**PASS**)

---

## 9. Kết quả Regression Testing

| Bộ kiểm thử | Kết quả | Chi tiết xác minh |
|---|---|---|
| Quick Presets E2E Flutter Web → FastAPI local (`Chrome` & `Edge`) | **PASS** | Cả 3 preset gửi đúng 23 biến và trả cùng xác suất/nhãn với mô hình khóa (`threshold = 0.60`):<br>• `Mẫu rủi ro thấp`: `0.0501` (`5.01%`), `Non-Default`, `Low Risk`, Top SHAP `['MAX_PAY_DELAY', 'PAY_AMT2', 'LIMIT_BAL', 'PAY_AMT3', 'MEAN_PAY_AMT']`<br>• `Mẫu khách hàng thông thường`: `0.1394` (`13.94%`), `Non-Default`, `Low Risk`, Top SHAP `['MAX_PAY_DELAY', 'PAY_0', 'BILL_AMT1', 'UTILIZATION_RATE_SEPT', 'UTILIZATION_RATE_MEAN']`<br>• `Mẫu rủi ro cao`: `0.7570` (`75.70%`), `Default`, `High Risk`, Top SHAP `['MAX_PAY_DELAY', 'PAY_0', 'COUNT_LATE_PAYMENT', 'MEAN_PAY_AMT', 'BILL_TREND']` |
| `tests/test_api_and_consistency.py` | **PASS** | `8/8` test đạt (FastAPI health, ML consistency diff `0.000046`, High/Low risk, validation 422, history pagination graceful khi DB offline, 404 detail). |
| `scripts/test_week10.py` | **PASS** | `6/6` test đạt (`0.1394`, `0.7570`, `0.0501`, 33 features order, diff `0.00e+00`, SHAP 33 features). |
| `tests/test_hotfix_regression.py` | **PASS** | `7/7` test đạt (scaler parity trên Train/Test, artifact validation, boundary `0.60`, SHAP margin/sigmoid parity, mocked PostgreSQL persistence, Streamlit AppTest parity). |
| Lưu/truy xuất PostgreSQL thực | **BLOCKED** | SSH tunnel `127.0.0.1:15432` không mở trong phiên QA; luồng SQL insert/commit đã được xác minh qua mock trong `test_hotfix_regression.py` và cơ chế graceful degradation (`persisted: false`) hoạt động ổn định. |

---

## 10. Đường dẫn APK mới

- **APK Output (Flutter build):** `F:\DATN\project\mobile\build\app\outputs\flutter-apk\app-release.apk`
- **APK Bàn giao đã đóng gói:** `F:\DATN\SUBMISSION_20261130\04_MOBILE_APP\CreditRisk.apk`
- **Phiên bản:** `1.0.2+3` (`versionName: 1.0.2`, `versionCode: 3`, Application ID: `com.nguyentrongthe.credit_risk_app`)
- **Dung lượng:** `53,431,365 bytes` (~`51.0 MB`)
- **Thời điểm build:** `2026-12-01 11:32:05 AM` (GMT+7)
- **SHA-256 (`CreditRisk.apk`):** `7007B15FAA620C73D3E9C71017B9DFEA2D6BB5C39CE72307623CEDA1AF65135B`
- **Signing Certificate (đối chiếu qua `apksigner.bat`):** `C=US, O=Android, CN=Android Debug` — SHA-256 digest `ee61cfe864f3cc2eed83c8c88ef78a3b78d0fab0408cd9d9286f1fb134e827d6` (trùng khớp 100% với APK trước đó).
- **Bundle Font trong APK:** Đã xác minh có `assets/flutter_assets/FontManifest.json` và 6 file `assets/flutter_assets/assets/fonts/roboto-*.ttf`.
- **Bản sao lưu APK cũ (`1.0.1+2`, SHA-256 `33E392ED4E84F2EEF4223675D23190F9EF40A60D2989E70A9B2D3A410E5B5E64`):** `F:\DATN\backups\PRE_UI_UX_AUDIT_20261201\SUBMISSION_20261130\04_MOBILE_APP\CreditRisk.apk`.

---

## 11. Đường dẫn Flutter Web Production

- **Vercel Project hiện có:** `sith004/web` (`projectId: prj_uo9xA353tuo8cFwb5PyikfC4E33t`, `orgId: team_oG47fwMhNBmxneeWCqIDcDaS`, Git Repository: `Not connected`).
- **Build command:** `flutter build web --release --no-pub --no-web-resources-cdn` (đóng gói cả `AppRoboto` và `canvaskit/` cục bộ, `0` request ra `gstatic.com` hoặc Google Fonts CDN).
- **Preview URL đã kiểm tra:** `https://web-80tb4o2lv-sith004.vercel.app` (`dpl_77yqhinLQSiCPBgsHmAnYxjJhnwf`, HTTP 200 OK).
- **Production URL (domain chính thức giữ nguyên):** `https://web-pink-nine-ekei4wlhzj.vercel.app` (`dpl_DhJvQgN1PG6RRysF9YxhcmSRYAw7`, alias deployment `https://web-jywq8bi19-sith004.vercel.app`).
- **Kiểm tra Production thực tế:**
  - HTTP `200 OK` qua HTTPS, tiêu đề `<title>Credit Risk ML - Nguyễn Trọng Thể</title>`.
  - `https://web-pink-nine-ekei4wlhzj.vercel.app/assets/FontManifest.json` phục vụ đủ `AppRoboto`.
  - Mở bằng headless Chrome trên viewport `393×851`: `ok: true`, `pageErrors: []`, `gstaticCalls: []`.
  - Đã kiểm tra `vercel env ls`: không ghi đè biến môi trường production (`No Environment Variables found for sith004/web`). Không chứa token hoặc thông tin DB trong bundle `build/web`.

---

## 12. Trạng thái kết nối API

- **Local FastAPI + Flutter Web:** **PASS** (đã xác minh E2E qua HTTP với FastAPI chạy tại `127.0.0.1`, CORS `allow_origins=["*"]`, cả 3 preset đều nhận phản hồi `200 OK` khớp 100%).
- **Production Online (Vercel HTTPS → FastAPI Backend):** **BLOCKED / HẠN CHẾ QUAN TRỌNG:**
  - Hiện chưa có dịch vụ FastAPI public HTTPS nào được cấu hình trong `API_BASE_URL` của Vercel project.
  - Do đó, bản Web trên `https://web-pink-nine-ekei4wlhzj.vercel.app` mặc định trỏ tới `http://127.0.0.1:8000` (chỉ hoạt động khi máy người dùng đang bật FastAPI local trên cổng `8000`, hoặc người dùng nhập URL FastAPI HTTPS công khai tại màn hình **Cài đặt**).
  - **Mixed Content:** Trình duyệt hiện đại cho phép trang HTTPS gọi `http://127.0.0.1:8000` (loopback được coi là trustworthy origin), nhưng sẽ **chặn Mixed Content** nếu nhập IP LAN `http://192.168.x.x:8000` từ trang HTTPS Vercel. Do đó để sử dụng hoàn chỉnh online cho nhiều người dùng, cần triển khai FastAPI backend lên host hỗ trợ HTTPS (ví dụ Render/Railway theo `Dockerfile`/`render.yaml` có sẵn) và truyền `--dart-define=API_BASE_URL=https://...` hoặc nhập URL HTTPS đó vào màn hình Cài đặt.
- **PostgreSQL 16:** Đang offline ở local trong lúc audit (`127.0.0.1:15432` timeout); FastAPI/Flutter hoạt động ổn định theo chế độ Graceful Degradation (`persisted: false`).

---

## 13. Trạng thái đồng bộ GitHub

- **Repository:** `https://github.com/Sith004/DATN.git` (`origin`)
- **Branch:** `main`
- **Commit mới đã push:** `e22419a4b50b4255248071eabfd8269e721af272` (`fix(ui): polish responsive banking interface for Android and Web`)
- **Phạm vi commit (`19` files):** Chỉ bao gồm `mobile/pubspec.yaml`, `mobile/assets/fonts/*`, `mobile/lib/theme/app_theme.dart`, `mobile/lib/widgets/banking_components.dart`, 5 màn hình trong `mobile/lib/screens/`, `mobile/web/index.html`, `mobile/web/manifest.json`, `mobile/test/widget_test.dart`, `mobile/test/responsive_audit_test.dart`.
- **An toàn:** Không commit `.env*`, `.vercel/`, `build/`, keystore, thông tin DB, hoặc các thay đổi chưa commit sẵn có của người dùng ngoài phạm vi UI/UX (`models/`, `src/`, `notebooks/`, `app.py`, `api_config.dart`, `api_service.dart`, `.github/`, v.v. được giữ nguyên trong working tree). Không dùng `--force`.
- **Lưu ý:** File báo cáo [FINAL_UI_UX_AUDIT_20261201.md](file:///F:/DATN/project/reports/FINAL_UI_UX_AUDIT_20261201.md) được tạo sau khi ghi nhận hash commit `e22419a` nên hiện là file untracked tại `F:\DATN\project\reports\`.

---

## 14. Hạn chế còn tồn tại

1. **Chưa có FastAPI Public HTTPS Backend:** Giao diện Flutter Web đã deploy thành công trên Vercel, nhưng chưa thể đánh giá tín dụng online từ mạng ngoài nếu người dùng không tự chạy FastAPI local hoặc nhập URL FastAPI HTTPS public vào mục Cài đặt.
2. **Chưa kiểm thử được trên máy thật OPPO Find X9 Pro:** Không có thiết bị Android nào kết nối qua ADB trong phiên kiểm tra này (`BLOCKED`).
3. **PostgreSQL SSH Tunnel offline:** Chưa kiểm thử ghi/đọc DB PostgreSQL thật trong phiên này (`BLOCKED`); chỉ xác minh qua unit test mock và graceful degradation.
4. **Chữ ký APK:** `CreditRisk.apk` vẫn sử dụng debug signing certificate mặc định theo cấu hình hiện tại trong `android/app/build.gradle.kts` (`signingConfigs.getByName("debug")`) để giữ tương thích nâng cấp với APK trước đó.
5. **Gói bàn giao ZIP/Word/PDF:** Theo phạm vi chỉ sửa UI/UX, không chỉnh sửa báo cáo Word/PDF và chưa đóng gói lại `DATN_Source_Code.zip` / `Flutter_Web_Hotfix_20261130.zip` trong `SUBMISSION_20261130\01_SOURCE_CODE\`.

---

## 15. Hướng dẫn Rollback

Toàn bộ mã nguồn, cấu hình và APK trước khi chỉnh sửa đã được sao lưu đầy đủ kèm SHA-256 tại `F:\DATN\backups\PRE_UI_UX_AUDIT_20261201\`.

1. **Rollback mã nguồn Flutter (Git):**
   ```powershell
   cd F:\DATN\project
   git revert e22419a4b50b4255248071eabfd8269e721af272
   # Hoặc khôi phục từng file từ bản sao lưu F:\DATN\backups\PRE_UI_UX_AUDIT_20261201\mobile\
   ```
2. **Rollback file APK bàn giao (`CreditRisk.apk`):**
   ```powershell
   Copy-Item -Force F:\DATN\backups\PRE_UI_UX_AUDIT_20261201\SUBMISSION_20261130\04_MOBILE_APP\CreditRisk.apk F:\DATN\SUBMISSION_20261130\04_MOBILE_APP\CreditRisk.apk
   ```
3. **Rollback Vercel Production:**
   - Deployment production trước đợt cập nhật UI/UX là `dpl_2MtRr56PTizfhDBPE3FSf6VN6pTm` (`https://web-d1xlmqloi-sith004.vercel.app`).
   - Thực hiện trên Vercel CLI hoặc Vercel Dashboard (`sith004/web` → Deployments → `dpl_2MtRr56PTizfhDBPE3FSf6VN6pTm` → Promote to Production / Redeploy alias `https://web-pink-nine-ekei4wlhzj.vercel.app`):
   ```powershell
   cd F:\DATN\project\mobile
   vercel promote dpl_2MtRr56PTizfhDBPE3FSf6VN6pTm --yes
   ```

