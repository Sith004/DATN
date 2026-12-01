@echo off
chcp 65001 >nul
title [DATN] Khoi Dong FastAPI Backend - Nguyen Trong The
color 0B
cls

echo ================================================================
echo   ĐỒ ÁN TỐT NGHIỆP: MÁY CHỦ FASTAPI REST BACKEND & ML PIPELINE
echo   Sinh viên: Nguyễn Trọng Thể - MSSV: 1150080117
echo ================================================================
echo.

cd /d F:\DATN\project

echo [*] Đang kiểm tra cổng 8000...
for /f "tokens=5" %%a in ('netstat -aon ^| findstr :8000') do (
    if not "%%a"=="" (
        echo [CẢNH BÁO] Cổng 8000 đang có tiến trình chiếm dụng (PID: %%a). Đang giải phóng...
        taskkill /F /PID %%a >nul 2>&1
    )
)

echo.
echo [*] Đang khởi động FastAPI Uvicorn tại http://0.0.0.0:8000 ...
echo [*] Bấm Ctrl + C nếu muốn dừng máy chủ.
echo ================================================================
echo.

.\.venv\Scripts\python.exe -m uvicorn api.main:app --host 0.0.0.0 --port 8000 --reload

echo.
echo [!] Máy chủ đã dừng.
pause
