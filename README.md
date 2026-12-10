# ĐỒ ÁN TỐT NGHIỆP: NGHIÊN CỨU XÂY DỰNG MÔ HÌNH MACHINE LEARNING TRONG ĐÁNH GIÁ VÀ DỰ BÁO RỦI RO TÍN DỤNG KHÁCH HÀNG

> **Credit Risk Assessment & Prediction System — DATN (Academic Decision Support Ecosystem)**  
> **Cập nhật phiên bản Release:** `2026-12-10` (Bản hoàn thiện bảo vệ đồ án tốt nghiệp)  
> **Sinh viên thực hiện:** Nguyễn Trọng Thể — **MSSV:** `1150080117` (Lớp `11_ĐH_THMT`, Khóa `2022–2026`)  
> **Giảng viên hướng dẫn:** TS. Dương Thị Thúy Nga  
> **Đơn vị:** Khoa Công nghệ Thông tin — Trường Đại học Tài nguyên và Môi trường TP.HCM (HCMUNRE)  
> **Kho lưu trữ GitHub:** `https://github.com/Sith004/DATN.git` (Nhánh chính: `main`)  
> **Flutter Web (Vercel):** `https://web-pink-nine-ekei4wlhzj.vercel.app/`  
> **FastAPI Backend (Render):** `https://datn-savz.onrender.com` *(Swagger UI: `https://datn-savz.onrender.com/docs`, Health: `https://datn-savz.onrender.com/health`)*

---

## MỤC LỤC

1. [Giới thiệu Dự án](#1-giới-thiệu-dự-án)
2. [Thông số Khoa học & Hiệu năng Mô hình](#2-thông-số-khoa-học--hiệu-năng-mô-hình)
3. [Kiến trúc Hệ thống Đa nền tảng](#3-kiến-trúc-hệ-thống-đa-nền-tảng)
4. [Cấu trúc Thư mục Dự án](#4-cấu-trúc-thư-mục-dự-án)
5. [Yêu cầu Môi trường & Thư viện](#5-yêu-cầu-môi-trường--thư-viện)
6. [Cài đặt & Chuẩn bị Môi trường](#6-cài-đặt--chuẩn-bị-môi-trường)
7. [Cấu hình Biến Môi trường (.env)](#7-cấu-hình-biến-môi-trường-env)
8. [Cơ sở Dữ liệu PostgreSQL 16 (Local / Docker / Cloud)](#8-cơ-sở-dữ-liệu-postgresql-16-local--docker--cloud)
9. [Khởi chạy FastAPI Backend (`:8000`)](#9-khởi-chạy-fastapi-backend-8000)
10. [Khởi chạy Streamlit Web DSS (`:8501`)](#10-khởi-chạy-streamlit-web-dss-8501)
11. [Flutter Mobile App & APK (`CreditRisk_FINAL.apk`)](#11-flutter-mobile-app--apk-creditrisk_finalapk)
12. [Triển khai Docker, Render & Flutter Web Vercel](#12-triển-khai-docker-render--flutter-web-vercel)
13. [Bộ Kiểm thử Tự động & Kết quả Xác minh](#13-bộ-kiểm-thử-tự-động--kết-quả-xác-minh)
14. [Quản trị Artifacts Machine Learning & Parity](#14-quản-trị-artifacts-machine-learning--parity)
15. [Danh mục API Endpoints](#15-danh-mục-api-endpoints)
16. [Schema Cơ sở Dữ liệu PostgreSQL (`31 cột`)](#16-schema-cơ-sở-dữ-liệu-postgresql-31-cột)
17. [Nguyên tắc An toàn Bảo mật](#17-nguyên-tắc-an-toàn-bảo-mật)
18. [Xử lý Sự cố Thường gặp (Troubleshooting)](#18-xử-lý-sự-cố-thường-gặp-troubleshooting)
19. [Quick Start Cheatsheet](#19-quick-start-cheatsheet)
20. [Hiện trạng Thực tế & Lưu ý Hội đồng](#20-hiện-trạng-thực-tế--lưu-ý-hội-đồng)

---

## 1. Giới thiệu Dự án

Dự án xây dựng một **Hệ hỗ trợ ra quyết định đánh giá rủi ro tín dụng cá nhân (Academic Credit Risk DSS)** theo quy trình **kiểm soát rò rỉ dữ liệu (Data Leakage Control)**, kết hợp **Explainable AI (SHAP TreeExplainer)** và ứng dụng đa nền tảng:

- **Lõi Machine Learning (`src/`):** Huấn luyện và đánh giá 10 cấu hình thuộc 4 họ mô hình trên tập dữ liệu **UCI Default of Credit Card Clients**, tuyển chọn `XGBoost Tuned` + `RobustScaler` + ngưỡng OOF **0.60** (không dùng tập Test khi chọn mô hình hay chọn ngưỡng).
- **FastAPI REST Backend (`api/`):** Xác thực đầu vào 23 biến qua Pydantic v2, suy luận ML + SHAP thời gian thực, hỗ trợ **Graceful Degradation** (vẫn trả kết quả ML đầy đủ nếu PostgreSQL ngoại tuyến).
- **Streamlit Web DSS (`app.py`):** Giao diện thẩm định chuyên sâu cho giảng viên/chuyên viên tín dụng tại trình duyệt (`:8501`) với đồng hồ xác suất, biểu đồ SHAP và lịch sử PostgreSQL.
- **Flutter Android & Web (`mobile/`):** Giao diện Banking UI lấy cảm hứng từ VCB Digibank (màu chủ đạo `#087C45`), bundle sẵn font offline (`AppRoboto`), responsive không tràn chữ trên mọi kích thước từ `320 px` đến desktop `1920 px`.

> **Phạm vi học thuật:** Hệ thống phục vụ nghiên cứu và minh họa hỗ trợ ra quyết định trên dữ liệu lịch sử UCI (Đài Loan, 2005); kết quả phân tầng rủi ro ở tầng ứng dụng (`Low Risk < 30%`, `Medium Risk 30%–<60%`, `High Risk >= 60%`) chỉ mang tính tham khảo trực quan dựa trên ngưỡng phân loại nhị phân chính thức **`0.60`**.

---

## 2. Thông số Khoa học & Hiệu năng Mô hình

| Tiêu chí | Giá trị Xác minh Thực tế | Ghi chú |
|---|---|---|
| **Tập dữ liệu gốc (`UCI_Credit_Card.csv`)** | `30,000` mẫu × `25` cột (`0` missing) | Loại bỏ cột `ID` và `35` bản ghi trùng lặp thuộc tính → `29,965` mẫu sạch |
| **Chia tập Stratified `80/20`** | Train: `23,972` · Test: `5,993` | Tỷ lệ vỡ nợ `22.13%` (`random_state=42`); lọc trùng trên 24 cột giữ lại `21` cặp mâu thuẫn nhãn, trong đó `9` cặp xuất hiện chéo giữa Train và Test trước bước gộp mã (phân tích độ nhạy `n = 5,984` cho `ΔPR-AUC = +0.000005`) |
| **Feature Engineering** | `23` biến gốc → `33` đặc trưng | `10` chỉ số tài chính tính theo từng hồ sơ (row-wise) trước bước scaling |
| **Chuẩn hóa (`models/robust_scaler.pkl`)** | `RobustScaler` trên `22` biến số | Fit duy nhất trên `X_train_fe` (trước vòng 5-fold CV); `11` biến danh mục/đếm giữ nguyên (`passthrough`) |
| **Mô hình Chính thức** | `XGBoost Tuned` (`final_candidate_model.pkl`) | Chọn bằng 5-fold CV `average_precision` (`0.5646`) + quy tắc 1-SE + tie-break Train-OOF |
| **Ngưỡng Quyết định Chính thức** | **`0.60`** (chọn từ Train-OOF) | OOF F1 = `0.5461`, OOF Precision = `0.5608`, OOF Recall = `0.5321` |
| **Hiệu năng Test (`5,993` mẫu) @ `0.60`** | **Acc `0.7981` · Prec `0.5457` · Rec `0.5219` · F1 `0.5335`** | **ROC-AUC `0.7769` · PR-AUC `0.5620` · Brier `0.1726`** (`TN=4091, FP=576, FN=634, TP=692`; xác suất đầu ra chưa hiệu chuẩn do `scale_pos_weight = 3.5196`) |
| **Hiệu năng Test @ `0.50` *(tham chiếu)*** | Acc `0.7686` · Prec `0.4820` · **Rec `0.6161`** · **F1 `0.5409`** | `TN=3789, FP=878, FN=509, TP=817` (chỉ để đối chiếu tác động tăng ngưỡng `0.50 → 0.60`) |
| **SHAP `TreeExplainer`** | `expected_value = 0.089860` (log-odds) | Top 5 toàn cục: `MAX_PAY_DELAY (0.4494)`, `PAY_0 (0.2797)`, `COUNT_LATE_PAYMENT (0.1211)`, `BILL_AMT1 (0.1126)`, `UTILIZATION_RATE_SEPT (0.0942)` |

---

## 3. Kiến trúc Hệ thống Đa nền tảng

```mermaid
flowchart TD
    subgraph Presentation["1. Presentation Tier (Clients)"]
        Mobile["Flutter Android APK (v1.0.2+3) & Flutter Web (Vercel)\nVCB-inspired Banking UI (#087C45) · Offline AppRoboto"]
        Streamlit["Streamlit Web DSS (:8501)\nSingle Scoring · SHAP Chart · History"]
    end

    subgraph API["2. Service & Validation Tier"]
        FastAPI["FastAPI REST API (api.main:app · :8000)\nPydantic v2 (23 inputs) · CORS · /health & /api/v1/predictions"]
    end

    subgraph ML["3. ML Inference & XAI Tier (src/)"]
        FE["Feature Engineering (23 → 33 features)"]
        Scaler["RobustScaler (22 numeric cols, SHA-256 verified)"]
        XGB["XGBoost Tuned (Threshold = 0.60)"]
        SHAP["SHAP TreeExplainer (Top contributors)"]
        FE --> Scaler --> XGB --> SHAP
    end

    subgraph DB["4. Persistence Tier (Graceful Degradation)"]
        PG["PostgreSQL 16 (Local Docker / Cloud DATABASE_URL / SSH Tunnel)\nSchema: credit_app · Table: customer_predictions (31 cols)"]
    end

    Mobile -- "HTTPS / HTTP JSON" --> FastAPI
    FastAPI --> ML
    Streamlit --> ML
    FastAPI -. "Parameterized SQL (try/except)" .-> PG
    Streamlit -. "Read/Write History" .-> PG
```

---

## 4. Cấu trúc Thư mục Dự án

> Toàn bộ đường dẫn trong tài liệu sử dụng đường dẫn tương đối tính từ thư mục gốc repository (`./`), không phụ thuộc ổ đĩa cố định trên máy cá nhân.

```text
./
├── api/                              # FastAPI backend (main.py, routes/, schemas/, services/)
├── data/
│   ├── raw/UCI_Credit_Card.csv       # Dữ liệu gốc UCI Credit Card Clients
│   └── processed/                    # X_train, X_test, y_train, y_test, X_train_fe, X_test_fe
├── mobile/                           # Ứng dụng Flutter Mobile (Android) & Web
│   ├── assets/fonts/                 # Font offline AppRoboto (Regular, Medium, Bold, ...)
│   ├── lib/                          # config/, models/, screens/ (5 màn hình), services/, theme/, widgets/
│   ├── test/                         # api_config_test.dart, widget_test.dart, responsive_audit_test.dart
│   ├── vercel.json                   # Cấu hình SPA rewrite cho Vercel
│   └── pubspec.yaml                  # App version 1.0.2+3
├── models/
│   ├── final_candidate_model.pkl     # Mô hình XGBoost Tuned chính thức (1.03 MB)
│   ├── robust_scaler.pkl             # RobustScaler đã kiểm chứng SHA-256 (1.4 KB)
│   └── ...                           # Các mô hình baseline/tuned đối sánh (file >100 MB không push Git)
├── notebooks/                        # 7 Jupyter Notebooks thực nghiệm từ Tuần 1 đến Tuần 9
├── reports/                          # Báo cáo thực nghiệm, JSON metadata (Week 8/9) và biểu đồ PNG
├── scripts/                          # test_week10.py & script hỗ trợ pipeline
├── src/                              # Lõi ML: preprocessing.py, feature_engineering.py, prediction.py, database.py
├── supabase/schema.sql               # DDL PostgreSQL 16 / Supabase (31 cột, zero PII)
├── tests/                            # test_api_and_consistency.py (8/8), test_hotfix_regression.py (7/7)
├── .github/workflows/deploy-web.yml  # CI/CD build Flutter Web & deploy Vercel
├── app.py                            # Ứng dụng Web DSS Streamlit (849 dòng)
├── Dockerfile                        # Image FastAPI Python 3.14.4-slim + healthcheck
├── render.yaml                       # Blueprint triển khai FastAPI lên Render
├── requirements.txt                  # Thư viện Python cho dev, notebook, Streamlit & API
├── requirements-prod.txt             # Phiên bản khóa chính xác cho Docker FastAPI production (38 gói)
├── .env.example                      # Mẫu biến môi trường an toàn (không chứa mật khẩu thật)
└── README.md                         # Tài liệu hiện tại
```

---

## 5. Yêu cầu Môi trường & Thư viện

| Thành phần | Phiên bản Khuyến nghị / Đã Kiểm chứng | Mục đích |
|---|---|---|
| **Hệ điều hành** | Windows 10/11 (64-bit), Linux hoặc macOS | Chạy API, Web DSS và build Mobile/Web |
| **Python** | `Python 3.14.4` (hoặc `>= 3.12`) | Tương thích `numpy 2.5.3`, `scikit-learn 1.9.1`, `xgboost 3.4.1`, `shap 0.52.0` |
| **PostgreSQL** *(tùy chọn)* | `PostgreSQL 16` (Docker `postgres:16-alpine` hoặc Supabase) | Lưu lịch sử dự báo; nếu tắt DB, hệ thống chạy **Graceful Degradation** |
| **Flutter SDK & Dart** *(nếu build từ source)* | `Flutter 3.47.2` · `Dart 3.13.2` | Test và build Flutter Android APK / Web |
| **Android SDK** *(nếu cài/build APK)* | `compileSdk 36`, `minSdk 24`, `targetSdk 36` | Cài qua ADB hoặc file `.apk` |

---

## 6. Cài đặt & Chuẩn bị Môi trường

```powershell
# 1. Clone repository từ GitHub
git clone https://github.com/Sith004/DATN.git
cd DATN

# 2. Tạo và kích hoạt môi trường ảo Python
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install --upgrade pip

# 3. Cài đặt dependencies đầy đủ (hoặc requirements-prod.txt nếu chỉ chạy FastAPI)
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

*(Trên Linux/macOS, thay `.\.venv\Scripts\python.exe` bằng `./.venv/bin/python`.)*

---

## 7. Cấu hình Biến Môi trường (`.env`)

Sao chép mẫu cấu hình an toàn:

```powershell
Copy-Item .env.example .env
```

Ba chế độ cấu hình được hỗ trợ trong `src/database.py` & `api/main.py`:

1. **Chế độ Offline / Demo Nhanh (Graceful Degradation — không cần PostgreSQL):**  
   Để mặc định `.env` hoặc không khởi chạy DB. FastAPI và Streamlit vẫn suy luận ML + SHAP bình thường (`persisted: false`, `/health` trả HTTP 200 với `"status": "degraded"`, `"model_ready": true`).
2. **Chế độ PostgreSQL Local / Docker hoặc SSH Tunnel (`127.0.0.1:15432`):**
   ```env
   DB_HOST=127.0.0.1
   DB_PORT=15432
   DB_NAME=credit_risk_db
   DB_USER=app_streamlit
   DB_PASSWORD=your_secure_password_here
   DB_SSLMODE=prefer
   ```
3. **Chế độ Cloud PostgreSQL (Supabase / Render):**
   ```env
   DATABASE_URL=postgresql://<user>:<password>@<host>:5432/<dbname>?sslmode=require
   DB_SSLMODE=require
   CORS_ORIGINS=https://web-pink-nine-ekei4wlhzj.vercel.app
   ```

> **Cảnh báo bảo mật:** Tuyệt đối không commit tệp `.env`, `.env.local` hay chuỗi kết nối chứa mật khẩu lên Git.

---

## 8. Cơ sở Dữ liệu PostgreSQL 16 (Local / Docker / Cloud)

### Cách A: Chạy PostgreSQL 16 nhanh bằng Docker Desktop
```powershell
docker run -d `
  --name credit-risk-postgres-db `
  -e POSTGRES_DB=credit_risk_db `
  -e POSTGRES_USER=app_streamlit `
  -e POSTGRES_PASSWORD=your_secure_password_here `
  -p 15432:5432 `
  -v credit_risk_pgdata:/var/lib/postgresql/data `
  postgres:16-alpine
```
Sau đó nạp schema từ tệp [`supabase/schema.sql`](supabase/schema.sql).

### Cách B: Mô hình SSH Tunnel tới Máy chủ PostgreSQL trong Mạng LAN (Tùy chọn)
Nếu PostgreSQL chạy trên máy chủ Linux/VM nội bộ trong LAN (ví dụ `<REMOTE_HOST_IP>`, cổng ánh xạ `5433`):
```powershell
ssh -N -L 15432:127.0.0.1:5433 <user>@<REMOTE_HOST_IP>
```

### Cách C: Supabase Cloud PostgreSQL
Mở **Supabase SQL Editor**, dán và chạy toàn bộ nội dung [`supabase/schema.sql`](supabase/schema.sql), sau đó gán `DATABASE_URL` vào biến môi trường của FastAPI.

---

## 9. Khởi chạy FastAPI Backend (`:8000`)

```powershell
.\.venv\Scripts\python.exe -m uvicorn api.main:app --host 0.0.0.0 --port 8000
```

Kiểm tra nhanh:
- Swagger UI: `http://127.0.0.1:8000/docs`
- Health Check:
  ```powershell
  Invoke-RestMethod -Uri "http://127.0.0.1:8000/health" -Method Get | ConvertTo-Json
  ```
  Kết quả trả về gồm `"model_ready": true`, `"threshold": 0.6`, `"database_connected": true/false`.

---

## 10. Khởi chạy Streamlit Web DSS (`:8501`)

Mở terminal thứ hai tại thư mục gốc repository:

```powershell
.\.venv\Scripts\python.exe -m streamlit run app.py
```

Truy cập `http://localhost:8501` với 3 tab chức năng: **Dự báo Rủi ro (Single Prediction + SHAP Waterfall)**, **Lịch sử Đánh giá (PostgreSQL)** và **Giới thiệu Hệ thống**.

---

## 11. Flutter Mobile App & APK (`CreditRisk_FINAL.apk`)

### 11.1. Cài đặt APK biên dịch sẵn
- Tệp cài đặt Android APK (`1.0.2+3`, `53,431,365` bytes, SHA-256 `7007B15FAA620C73D3E9C71017B9DFEA2D6BB5C39CE72307623CEDA1AF65135B`, ký bằng Android Debug certificate cho cài đặt trực tiếp/ADB) được bàn giao trong hồ sơ nộp bài (không commit file nhị phân `.apk` trực tiếp vào kho Git).
- Cài đặt qua ADB:
  ```powershell
  adb install -r path\to\06_CreditRisk.apk
  ```
- **Kết nối tới FastAPI (Cloud Render hoặc Wi-Fi LAN):**
  1. **Dùng Cloud API ngay:** Trên app **Credit Risk ML - Nguyễn Trọng Thể**, mở **Cài đặt (biểu tượng bánh răng)** → nhập `https://datn-savz.onrender.com` → nhấn **Kiểm tra kết nối trực tiếp** *(chờ ~30–60 giây nếu Render đang Cold Start)* → **Lưu và áp dụng**.
  2. **Hoặc kết nối FastAPI cục bộ qua Wi-Fi LAN:** Chạy FastAPI trên máy tính (`--host 0.0.0.0 --port 8000`), lấy IPv4 nội bộ bằng `ipconfig`/`ip addr` (ví dụ `http://192.168.1.50:8000`) rồi nhập vào màn hình **Cài đặt**. *Lưu ý: trên điện thoại thật, `127.0.0.1` trỏ vào chính điện thoại, không phải máy tính.*

### 11.2. Chạy hoặc Build từ Mã nguồn Flutter
```powershell
cd mobile
flutter pub get
flutter analyze
flutter test

# Chạy trên thiết bị/trình duyệt local:
flutter run -d chrome

# Build APK release trỏ vào URL FastAPI tùy chọn:
flutter build apk --release --dart-define=API_BASE_URL=https://<your-fastapi-domain>

# Build Flutter Web release trỏ vào URL FastAPI tùy chọn:
flutter build web --release --dart-define=API_BASE_URL=https://<your-fastapi-domain>
```

### 11.3. Xác suất thực nghiệm 3 mẫu nạp nhanh (Quick Presets)
Đã kiểm chứng trực tiếp trên FastAPI + `XGBoost Tuned` sau hotfix `RobustScaler`:
- **Mẫu rủi ro thấp** (`LIMIT_BAL=500,000`, trả đủ `-1`): xác suất **`5.01%`** (`Non-Default`, `Low Risk`)
- **Mẫu trung bình / phổ thông** (`LIMIT_BAL=200,000`, trả tối thiểu `0`): xác suất **`13.94%`** (`Non-Default`, `Low Risk`)
- **Mẫu rủi ro cao** (`LIMIT_BAL=50,000`, `PAY_0=3`, dư nợ cao): xác suất **`75.70%`** (`Default`, `High Risk`, $\ge 0.60$)

---

## 12. Triển khai Docker, Render & Flutter Web Vercel

### 12.1. Docker FastAPI Backend
```powershell
docker build -t credit-risk-fastapi:latest .
docker run -d -p 8000:8000 --env-file .env --name credit-risk-api credit-risk-fastapi:latest
```

### 12.2. Deploy Cloud Render + Vercel CI/CD
- **Backend (`render.yaml` & `Dockerfile`):** Kết nối repo `Sith004/DATN` trên Render Web Service (Docker), khai báo biến `DATABASE_URL`, `DB_SSLMODE=require`, `CORS_ORIGINS=https://web-pink-nine-ekei4wlhzj.vercel.app`, `ENV=production` trên Render Dashboard.
- **Frontend (`.github/workflows/deploy-web.yml` & `mobile/vercel.json`):** Workflow GitHub Actions tự chạy `flutter analyze` và `flutter build web --release`, truyền `--dart-define=API_BASE_URL=${{ vars.API_BASE_URL }}` nếu biến repository `API_BASE_URL` đã được cấu hình, sau đó deploy lên Vercel bằng `VERCEL_TOKEN`, `VERCEL_ORG_ID`, `VERCEL_PROJECT_ID`.

> **Trạng thái triển khai Cloud hiện tại:**
> - **Flutter Web (Vercel):** `https://web-pink-nine-ekei4wlhzj.vercel.app/` (HTTP 200).
> - **FastAPI Backend (Render):** `https://datn-savz.onrender.com` (HTTP 200 tại `/health` và `/docs`, kết nối Supabase Cloud PostgreSQL; dịch vụ gói Free có thể tự động nghỉ sau thời gian không hoạt động và cần ~30–60 giây khởi động lại — Cold Start).
> - **Lưu ý URL mặc định:** Khi mở lần đầu, bản Web mặc định trỏ về `http://127.0.0.1:8000` (và bản APK trỏ về IP LAN thử nghiệm `http://192.168.100.11:8000`). Người dùng có thể nhập `https://datn-savz.onrender.com` hoặc URL FastAPI cục bộ trực tiếp trong màn hình **Cài đặt** của ứng dụng.

---

## 13. Bộ Kiểm thử Tự động & Kết quả Xác minh

Chạy toàn bộ các bộ kiểm thử xác minh tại thư mục gốc dự án:

```powershell
# 1. Kiểm định pipeline ML, Zero Data Leakage & 33 đặc trưng
.\.venv\Scripts\python.exe src\validate_pipeline.py

# 2. Kiểm thử tích hợp suy luận Web Prototype & SHAP (6 ca)
.\.venv\Scripts\python.exe scripts\test_week10.py

# 3. Kiểm thử API FastAPI & tính nhất quán ML (8 ca)
.\.venv\Scripts\python.exe tests\test_api_and_consistency.py

# 4. Kiểm thử hồi quy RobustScaler, Streamlit & biên ngưỡng 0.60 (7 ca)
.\.venv\Scripts\python.exe -m unittest discover -s tests -p test_hotfix_regression.py -v
```

Và cho Flutter (`cd mobile`):

```powershell
flutter analyze
flutter test
```

| Bộ Kiểm thử | Phạm vi | Kết quả Ghi nhận (`2026-12-01`) |
|---|---|---|
| `src/validate_pipeline.py` | Clean, split, scaling, leakage, 33 FE cols, NaN/Inf, artifacts | **PASS** |
| `scripts/test_week10.py` | 3 presets (`5.01%`, `13.94%`, `75.70%`), 33 cols, delta=0, SHAP | **6/6 PASS** |
| `tests/test_api_and_consistency.py` | `/health`, POST prediction consistency, 422 validation, 404 history | **8/8 PASS** |
| `tests/test_hotfix_regression.py` | Scaler SHA-256 parity, FastAPI/Streamlit parity, ngưỡng inclusive `>= 0.60` | **7/7 PASS** |
| `flutter analyze` | Static lint phân tích toàn bộ mã nguồn Dart `mobile/` | **0 issues** |
| `flutter test` | `api_config_test.dart` (1), `widget_test.dart` (5), `responsive_audit_test.dart` (4) | **10/10 PASS** |

---

## 14. Quản trị Artifacts Machine Learning & Parity

| Artifact | Kích thước | SHA-256 | Vai trò |
|---|---:|---|---|
| [`models/final_candidate_model.pkl`](models/final_candidate_model.pkl) | `1,028,618 B` | `7f1f763a63d97a59ec18ad366d94a1b48000d921333e9295552b03f86f31177e` | Mô hình `XGBoost Tuned` chính thức |
| [`models/robust_scaler.pkl`](models/robust_scaler.pkl) | `1,399 B` | `f7a0e9dcdd7091ffa32dad03503021ff15d937b91f30d57570ba22abd92c3e1e` | `RobustScaler` 22 cột số fit trên `X_train_fe` |
| [`reports/week8_model_selection_meta.json`](reports/week8_model_selection_meta.json) | `3,682 B` | `889e70351fd0f8c55faa40b21e46302d5003bb6606eb87e8c71020634c9d841c` | Metadata chọn model & ngưỡng OOF `0.60` |
| [`reports/week9_shap_summary.json`](reports/week9_shap_summary.json) | `2,211 B` | `4fefd14f0c3817d6fab1bc4ffa7f59309eb917a0a90da12868112cc39362523b` | Tóm tắt SHAP Global & Local |

- Kiểm chứng parity toàn bộ `5,993` mẫu `X_test_fe.csv`: `max_abs_diff = 1.421e-14` trên ma trận đặc trưng chuẩn hóa, **`max_abs_prob_diff = 0.000e+00`** trên xác suất dự báo và **`0` sai lệch nhãn tại ngưỡng `0.60`**.
- **Quy tắc bất biến:** Không retrain mô hình, không thay đổi thứ tự 33 đặc trưng (`FEATURE_ORDER`) và không đổi ngưỡng `0.60`.

---

## 15. Danh mục API Endpoints

| Phương thức | Đường dẫn | Chức năng | Mã HTTP |
| :---: |---|---| :---: |
| `GET` | `/` | Thông tin cơ bản của dịch vụ API | `200` |
| `GET` | `/health` | Trạng thái mô hình (`model_ready`), ngưỡng `0.6`, kết nối DB | `200` |
| `POST` | `/api/v1/predictions` | Chấm điểm vỡ nợ 23 trường đầu vào + SHAP top contributors | `200` / `422` |
| `GET` | `/api/v1/predictions?page=1&page_size=10` | Truy vấn phân trang lịch sử thẩm định (graceful nếu tắt DB) | `200` |
| `GET` | `/api/v1/predictions/{id}` | Chi tiết một bản ghi dự báo theo `id` | `200` / `404` |
| `GET` | `/docs` | Tài liệu tương tác OpenAPI / Swagger UI | `200` |

---

## 16. Schema Cơ sở Dữ liệu PostgreSQL (`31 cột`)

Bảng `credit_app.customer_predictions` gồm **31 cột** (không chứa bất kỳ thông tin định danh cá nhân PII nào) và 2 chỉ mục B-tree (`idx_customer_predictions_created_at`, `idx_customer_predictions_risk_level`):

- **Định danh & thời gian (2 cột):** `id` (`BIGSERIAL PRIMARY KEY`), `created_at` (`TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP`)
- **23 thuộc tính đầu vào:** `limit_bal`, `age`, `sex`, `education`, `marriage`, `pay_0`, `pay_2..pay_6` (6), `bill_amt1..bill_amt6` (6), `pay_amt1..pay_amt6` (6)
- **Kết quả ML & Audit MLOps (6 cột):** `default_probability` (`NUMERIC(6,4)`), `prediction_label` (`VARCHAR(50)`), `risk_level` (`VARCHAR(50)`), `model_version` (`VARCHAR(50) DEFAULT 'xgboost_tuned_v1'`), `threshold` (`NUMERIC(4,2) DEFAULT 0.60`), `engineered_features` (`JSONB`)

Chi tiết đầy đủ xem tại [`supabase/schema.sql`](supabase/schema.sql).

---

## 17. Nguyên tắc An toàn Bảo mật

1. Mọi thông số nhạy cảm đọc qua biến môi trường (`os.getenv()`); `.env`, `.env.local`, `.vercel/` đã bị chặn trong `.gitignore`, `mobile/.gitignore` và `.dockerignore`.
2. Toàn bộ câu lệnh SQL trong `src/database.py` sử dụng **Parameterized Queries** (`%s` placeholders) chống SQL Injection.
3. Dữ liệu đầu vào được kiểm tra biên chặt chẽ bởi Pydantic v2 (`LIMIT_BAL > 0`, `AGE ∈ [18, 100]`, `PAY_i ∈ [-2, 8]`, `PAY_AMT_i >= 0`) và Flutter Form validators.
4. Không lưu PII khách hàng; khuyến nghị giới hạn `CORS_ORIGINS` theo domain thực tế và bổ sung cơ chế xác thực (JWT/API Key) nếu triển khai sản xuất chính thức.

---

## 18. Xử lý Sự cố Thường gặp (Troubleshooting)

- **FastAPI báo `port 8000 already in use`:** Dừng tiến trình cũ đang giữ cổng `8000` (`Get-NetTCPConnection -LocalPort 8000`) trước khi khởi chạy lại.
- **`database_connected: false` khi chạy `/health`:** Bình thường nếu chưa bật PostgreSQL/Docker/SSH Tunnel; tính năng dự báo ML và SHAP vẫn hoạt động nhờ Graceful Degradation.
- **Flutter Web/Mobile không gọi được FastAPI:** Mở màn hình **Cài đặt** trong app và nhập đúng URL (ví dụ `http://127.0.0.1:8000` trên cùng máy, hoặc `http://<LAN_IP>:8000` trên điện thoại cùng Wi-Fi; nếu dùng HTTPS public, đảm bảo `CORS_ORIGINS` trên backend cho phép origin Web).
- **Trình duyệt Flutter Web hoặc font lỗi offline:** App đã đóng gói sẵn bộ font `AppRoboto` trong `mobile/assets/fonts/` và loại bỏ phụ thuộc tải font CDN bên ngoài.

---

## 19. Quick Start Cheatsheet

```powershell
# Terminal 1: Khởi chạy FastAPI Backend
.\.venv\Scripts\python.exe -m uvicorn api.main:app --host 0.0.0.0 --port 8000

# Terminal 2: Khởi chạy Streamlit Web Prototype
.\.venv\Scripts\python.exe -m streamlit run app.py

# Terminal 3 (tùy chọn): Kiểm thử nhanh Flutter Web hoặc Desktop/Android
cd mobile
flutter run -d chrome
```

---

## 20. Giới hạn Nghiên cứu & Lưu ý Học thuật

- **Phạm vi dữ liệu và thời gian:** Toàn bộ mô hình được huấn luyện và kiểm định trên bộ dữ liệu công khai UCI Credit Card Clients (Đài Loan, 2005); chưa có kiểm định mở rộng (external validation) trên dữ liệu tín dụng tại Việt Nam.
- **Hiệu chuẩn xác suất & ngưỡng quyết định:** Do sử dụng `scale_pos_weight = 3.5196`, đầu ra xác suất có `Brier Score = 0.1726` và trung bình `39.83%` cao hơn tỷ lệ vỡ nợ nền `22.13%` (phù hợp xếp hạng rủi ro và phân loại quanh ngưỡng OOF `0.60`, chưa được hiệu chuẩn thành PD theo chuẩn Basel và chưa tối ưu theo ma trận chi phí LGD/EAD thực tế).
- **Thiết kế thực nghiệm & XAI:** Chưa thực hiện ablation study riêng giữa 23 biến gốc và 33 biến FE; `RobustScaler` được fit một lần trên `X_train_fe` trước vòng 5-fold CV; giá trị SHAP phản ánh đóng góp trong không gian `log-odds` chứ không chứng minh quan hệ nhân quả.
- **Mức độ hoàn thiện phần mềm:** Ứng dụng là nguyên mẫu học thuật (academic prototype) phục vụ minh họa hỗ trợ ra quyết định cho hồ sơ đơn lẻ, chưa triển khai xác thực/phân quyền (Authentication/RBAC), thu hẹp CORS production, chấm điểm theo lô (batch scoring) hay giám sát trôi mô hình (model drift), nên chưa đủ điều kiện vận hành thực tế tại tổ chức tín dụng.
