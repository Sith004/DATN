# ==============================================================================
# DOCKERFILE - FASTAPI BACKEND (ML CREDIT RISK PREDICTION)
# Đề tài Đồ án Tốt nghiệp: Nguyễn Trọng Thể - MSSV: 1150080117
# ==============================================================================

FROM python:3.14.4-slim

# Thiết lập biến môi trường Python
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8000

WORKDIR /app

# Cài đặt curl để phục vụ Healthcheck nếu cần
RUN apt-get update && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

# Cài đặt Python dependencies (phiên bản production đã khóa khớp Python 3.14.4)
COPY requirements-prod.txt .
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir -r requirements-prod.txt

# Sao chép mã nguồn, metadata và artifact mô hình chính thức
COPY models/final_candidate_model.pkl ./models/final_candidate_model.pkl
COPY models/robust_scaler.pkl ./models/robust_scaler.pkl
COPY reports/week8_model_selection_meta.json ./reports/week8_model_selection_meta.json
COPY src/ ./src/
COPY api/ ./api/

# Kiểm tra sức khỏe dịch vụ
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD curl -f http://localhost:${PORT}/health || exit 1

# Mở cổng mặc định
EXPOSE 8000

# Chạy Uvicorn với biến $PORT động hỗ trợ Render, Railway, Koyeb, Cloud Run
CMD ["sh", "-c", "exec uvicorn api.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
