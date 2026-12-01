# WEEK8_MODEL_SELECTION_FIX_REPORT

> **Dự án:** `F:\DATN\project`  
> **Đề tài:** Nghiên cứu xây dựng mô hình Machine Learning trong đánh giá và dự báo rủi ro tín dụng khách hàng  
> **Ngày thực hiện:** 2026-11-26  
> **Phạm vi:** Khắc phục Test Leakage trong quy trình Model Selection (Week 8) — không sửa báo cáo Word, DCCT, API, Streamlit, PostgreSQL, Feature Engineering, và không commit/push Git.

---

## 1. Backup

Trước khi chỉnh sửa, đã tạo bản sao lưu nguyên vẹn (không ghi đè) cho hai tệp mã nguồn/notebook được sửa đổi:

| Tệp gốc | Bản sao lưu | Kích thước | Thời gian gốc |
|---|---|---:|---|
| [06_Hyperparameter_Tuning.ipynb](file:///f:/DATN/project/notebooks/06_Hyperparameter_Tuning.ipynb) | [06_Hyperparameter_Tuning_BACKUP_20261126.ipynb](file:///f:/DATN/project/notebooks/06_Hyperparameter_Tuning_BACKUP_20261126.ipynb) | 85,693 bytes | 2026-10-19 07:51:45 AM |
| [model_tuning.py](file:///f:/DATN/project/src/model_tuning.py) | [model_tuning_BACKUP_20261126.py](file:///f:/DATN/project/src/model_tuning_BACKUP_20261126.py) | 64,422 bytes | 2026-10-03 12:18:05 PM |

---

## 2. Files changed

| Tệp đã sửa / tái tạo | Mục đích sửa |
|---|---|
| [model_tuning.py](file:///f:/DATN/project/src/model_tuning.py) | Tái cấu trúc thứ tự pipeline: đưa `Model Selection` lên trước `Test Evaluation`; thêm `compute_oof_metrics()` và `select_official_model()` chỉ dùng CV + Train-OOF (cấm khóa chứa `"test"`); tách riêng Test metrics tại `thr=0.60` và `thr=0.50`; thay thế Leakage Audit hardcode `True` bằng kiểm chứng thứ tự thực thi, chữ ký hàm, kích thước OOF, đối tượng `StratifiedKFold` và kiểm tra thực nghiệm `robust_scaler.pkl`. |
| [06_Hyperparameter_Tuning.ipynb](file:///f:/DATN/project/notebooks/06_Hyperparameter_Tuning.ipynb) | Đồng bộ 36 cells với luồng leakage-free của [model_tuning.py](file:///f:/DATN/project/src/model_tuning.py) và thực thi lại toàn bộ notebook (`nbconvert --execute`) để sinh lại đầy đủ outputs và artifacts Week 8. |
| [week8_model_selection_meta.json](file:///f:/DATN/project/reports/week8_model_selection_meta.json) | Tái tạo từ pipeline mới; bổ sung `model_sha256`, `selection_used_test_set: false`, `threshold_used_test_set: false`, `selection_rule`, `selection_details`, `oof_metrics_at_050`, `oof_metrics_at_selected_threshold`, tách rõ `test_metrics_at_selected_threshold` (`0.60`) và `test_metrics_at_default_050` (`0.50`). |
| [week8_cv_results.csv](file:///f:/DATN/project/reports/week8_cv_results.csv) | Tái tạo kết quả CV PR-AUC kèm các cột Train-OOF (`oof_pr_auc`, `oof_roc_auc`, `oof_recall_050`, `oof_precision_050`, `oof_f1_050`). |
| [week8_tuning_results.csv](file:///f:/DATN/project/reports/week8_tuning_results.csv) | Tái tạo và tách rõ 2 nhóm `eval_type`: `official_oof_threshold` (`0.30`, `0.55`, `0.60`) và `default_050_reference` (`0.50`), không còn trộn nhãn `0.60` với số liệu `0.50`. |
| [week8_model_comparison.csv](file:///f:/DATN/project/reports/week8_model_comparison.csv) | Tái tạo bảng so sánh Week 7 Baseline với sau Tuning tại cả `after_threshold = 0.50` và `OOF thr`. |
| [Week8_Tuning_Model_Selection_Report.md](file:///f:/DATN/project/reports/Week8_Tuning_Model_Selection_Report.md) | Tái tạo tự động từ `generate_week8_report()`, phản ánh đúng quy trình CV + Train-OOF selection, tách bảng Test `0.60` vs `0.50` và kết quả Leakage Audit thực thi. |
| Các biểu đồ `week8_*.png` trong [figures](file:///f:/DATN/project/reports/figures) & các file `.pkl` trong [models](file:///f:/DATN/project/models) | Tái tạo trực tiếp từ lần chạy mới của `06_Hyperparameter_Tuning.ipynb` sau khi kiểm tra tính hợp lệ và consistency passed. |

---

## 3. Old pipeline

Trong phiên bản cũ ([06_Hyperparameter_Tuning_BACKUP_20261126.ipynb](file:///f:/DATN/project/notebooks/06_Hyperparameter_Tuning_BACKUP_20261126.ipynb) và [model_tuning_BACKUP_20261126.py](file:///f:/DATN/project/src/model_tuning_BACKUP_20261126.py)):

```text
X_train / y_train → RandomizedSearchCV → CV PR-AUC (RF_Def=0.5656, RF_Bal=0.5627, XGB=0.5646)
  ↓
[LEAKAGE] Test Evaluation #1 trên X_test / y_test (thr=0.50) -> results_rf_def, results_rf_bal, results_xgb
  ↓
OOF Threshold Analysis trên X_train / y_train (0.30, 0.55, 0.60)
  ↓
[LEAKAGE] Test Evaluation #2 trên X_test / y_test (OOF thresholds)
  ↓
[RED FLAG] Model Selection: max(candidates, key=lambda k: candidates[k]['pr_auc'])
           (dùng Test PR-AUC: XGBoost=0.5620 > RF_Def=0.5610 > RF_Bal=0.5584)
  ↓
Leakage Audit gán cứng Check 7 = True -> Save artifacts
```

**Vấn đề của pipeline cũ:**
1. **Model Selection Test Leakage:** Bước chọn model dùng `results_*['pr_auc']` tính từ `X_test, y_test`. Mặc dù CV PR-AUC của `RF Default Tuned` (`0.5656`) cao hơn `XGBoost Tuned` (`0.5646`), code vẫn chọn `XGBoost Tuned` vì Test PR-AUC (`0.5620` > `0.5610`).
2. **Hardcode Leakage Audit:** `Check 7: Final test evaluation sau model selection` bị gán cứng `True` dù thực tế Test chạy trước Model Selection.
3. **Nhầm lẫn ngưỡng báo cáo:** `week8_tuning_results.csv` chỉ lưu dòng `threshold=0.50` (`Recall=0.6161`, `F1=0.5409`), trong khi metadata và báo cáo lại ghi nhận ngưỡng chính thức là `0.60`.

---

## 4. New pipeline

Pipeline mới trong [06_Hyperparameter_Tuning.ipynb](file:///f:/DATN/project/notebooks/06_Hyperparameter_Tuning.ipynb) và [model_tuning.py](file:///f:/DATN/project/src/model_tuning.py) bảo đảm thứ tự chuẩn:

```text
X_train / y_train (23,972 × 33)
        ↓
RandomizedSearchCV (StratifiedKFold n_splits=5, shuffle=True, random_state=42, n_iter=25, scoring='average_precision')
        ↓
CV PR-AUC & Train-OOF Metrics (cross_val_predict trên X_train / y_train)
        ↓
OFFICIAL MODEL SELECTION — select_official_model(cv_oof_candidates) [ZERO X_test/y_test]
        ↓
OOF THRESHOLD SELECTION — threshold_analysis_oof(..., X_train, y_train) [ZERO X_test/y_test]
        ↓
FINAL MODEL & THRESHOLD LOCKED (XGBoost Tuned, thr = 0.60)
        ↓
X_test / y_test (5,993 × 33) → FINAL TEST EVALUATION (chỉ chạy SAU KHI model & threshold đã khóa)
        ↓
Programmatic Leakage Audit & Consistency Assertions → Save Artifacts
```

---

## 5. Model Selection Rule

### Đối chiếu thiết kế ban đầu (DCCT, Week 8 Markdown, Notebook 06)
- **DCCT (`DCCT_NguyenTrongThe_1150080117_final.docx`, Mục phương pháp đánh giá):** Yêu cầu kết hợp `Accuracy, Precision, Recall (ưu tiên cho lớp vỡ nợ), F1-Score, ROC-AUC, PR-AUC`, đảm bảo không dựa vào một chỉ số đơn lẻ như Accuracy.
- **Notebook 06 & Week 8 Report (`Section 12.1 / 13`):** Định nghĩa:
  - **Primary:** `PR-AUC`
  - **Secondary:** `ROC-AUC`, `Recall`, `Precision`, `F1`
  - **Additional:** `CV stability`, `Model complexity`, khả năng giải thích `SHAP`

### Quy tắc được triển khai (100% trên Train CV + Train-OOF)
Hàm `select_official_model(cv_oof_candidates, n_splits=5)` trong [model_tuning.py](file:///f:/DATN/project/src/model_tuning.py#L387-L448) cấm tuyệt đối mọi khóa chứa `"test"` và thực thi 2 bước:
1. **Primary (`CV PR-AUC` + quy tắc tương đương thống kê `1-SE`):**
   - Model đứng đầu về `CV PR-AUC`: **`Random Forest (Default) Tuned`** đạt **`0.5656 ± 0.0088`** (`0.565581`).
   - Hai model còn lại: **`XGBoost Tuned`** đạt **`0.5646 ± 0.0122`** (`0.564562`, chênh lệch **`-0.001018`**, tức ~0.10 điểm phần trăm) và **`Random Forest (Balanced) Tuned`** đạt **`0.5627 ± 0.0096`** (`0.562680`, chênh lệch **`-0.002901`**).
   - Sai số chuẩn 1-SE của model đứng đầu CV: `SE = 0.008778 / sqrt(5) = 0.003926`. Vì cả 3 mô hình đều nằm trong khoảng `[0.565581 - 0.003926, 0.565581]`, sự khác biệt về `CV PR-AUC` nhỏ hơn sai số chuẩn giữa các fold và tương đương về mặt thống kê (do đó không kết luận RF tốt hơn XGBoost chỉ từ chênh lệch `0.0010` này).
2. **Secondary Tie-Breaker (trên Train-OOF tại ngưỡng mặc định `0.50`, trước khi tối ưu ngưỡng):**
   - Trong nhóm tương đương `1-SE`, xếp hạng theo bộ tiêu chí Secondary trên Train-OOF `(oof_f1_050, oof_recall_050, oof_roc_auc, cv_pr_auc)`:
     - `XGBoost Tuned`: `OOF F1 = 0.5427` (hạng 1), `OOF Recall = 0.6192` (hạng 1), `OOF ROC-AUC = 0.7862` (hạng 1)
     - `Random Forest (Balanced) Tuned`: `OOF F1 = 0.5406`, `OOF Recall = 0.5980`, `OOF ROC-AUC = 0.7856`
     - `Random Forest (Default) Tuned`: `OOF F1 = 0.4723`, `OOF Recall = 0.3637`, `OOF ROC-AUC = 0.7858`
   - **Kết quả chọn chính thức:** **`XGBoost Tuned`**. (Đồng thời phù hợp với tiêu chí Additional: kích thước `1.03 MB` so với `12.96 MB` của RF và `TreeExplainer` cho `expected_value` vô hướng `0.089860`).

---

## 6. Threshold

- **Ngưỡng chính thức của `XGBoost Tuned`:** **`0.60`**.
- **Bằng chứng tìm trên Train/OOF (không dùng Test):**
  - Tại Cell 23 (`execution_count=12`) của [06_Hyperparameter_Tuning.ipynb](file:///f:/DATN/project/notebooks/06_Hyperparameter_Tuning.ipynb) và `threshold_analysis_oof()` trong [model_tuning.py](file:///f:/DATN/project/src/model_tuning.py#L454-L511), hàm `compute_oof_metrics()` gọi `cross_val_predict(best_xgb, X_train, y_train, cv=CV, method="predict_proba")[:, 1]` tạo vector xác suất `oof_probs_xgb` có độ dài **`23,972`** (khớp `len(y_train)`).
  - Quét `thresholds = [0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.60, 0.65, 0.70]` trên `y_train`:
    - `thr = 0.50`: `OOF Precision = 0.4831`, `OOF Recall = 0.6192`, `OOF F1 = 0.5427`, `OOF Accuracy = 0.7691`
    - `thr = 0.55`: `OOF Precision = 0.5216`, `OOF Recall = 0.5726`, `OOF F1 = 0.5459`, `OOF Accuracy = 0.7892`
    - **`thr = 0.60`**: `OOF Precision = 0.5608`, `OOF Recall = 0.5321`, **`OOF F1 = 0.5461` (cao nhất)**, `OOF Accuracy = 0.8043`
  - Không có `X_test` hoặc `y_test` tham gia vào bước này.

---

## 7. Test Set

- `X_test` và `y_test` (5,993 × 33) chỉ được nạp và kiểm tra schema ở Cell 5–7, tuyệt đối không dùng trong Cells 13–23 (Tuning, Train-OOF Summary, Official Model Selection, OOF Threshold Selection).
- Bước đánh giá Test (`Cell 25`, `execution_count=13`) chỉ chạy sau khi `assert 'model_selection' in pipeline_audit['event_order']` và `assert 'oof_threshold_selection' in pipeline_audit['event_order']` đều đạt.
- Trước và sau bước Test Evaluation, biến `locked_selected_name == final_selected_name == "XGBoost Tuned"` và `locked_threshold == final_threshold == 0.60` được kiểm tra bằng `assert`, bảo đảm kết quả Test không làm thay đổi lựa chọn model hay threshold.

---

## 8. Final Model

- **Model name:** `XGBoost Tuned` (`XGBClassifier`)
- **Artifact path:** [final_candidate_model.pkl](file:///f:/DATN/project/models/final_candidate_model.pkl) (trùng khớp với [xgboost_tuned.pkl](file:///f:/DATN/project/models/xgboost_tuned.pkl))
- **SHA256:** `7f1f763a63d97a59ec18ad366d94a1b48000d921333e9295552b03f86f31177e` (khớp giữa `final_candidate_model.pkl`, `xgboost_tuned.pkl`, và trường `model_sha256` trong [week8_model_selection_meta.json](file:///f:/DATN/project/reports/week8_model_selection_meta.json))
- **Official threshold:** `0.60`

---

## 9. Metrics

### CV metrics & Train-OOF metrics (trên `X_train, y_train`, 23,972 mẫu)

| Model | CV PR-AUC (±Std) | OOF PR-AUC | OOF ROC-AUC | OOF Recall (@0.50) | OOF F1 (@0.50) | Best OOF Thr | OOF F1 (@Best Thr) |
|---|---|---|---|---|---|---|---|
| Random Forest (Default) Tuned | `0.5656 ± 0.0088` | `0.5635` | `0.7858` | `0.3637` | `0.4723` | `0.30` | `0.5455` |
| Random Forest (Balanced) Tuned | `0.5627 ± 0.0096` | `0.5603` | `0.7856` | `0.5980` | `0.5406` | `0.55` | `0.5465` |
| **XGBoost Tuned ★** | `0.5646 ± 0.0122` | `0.5626` | `0.7862` | `0.6192` | `0.5427` | **`0.60`** | `0.5461` |

### Final Test metrics (trên `X_test, y_test`, 5,993 mẫu — tách rõ ngưỡng `0.60` và `0.50`)

#### A. Đánh giá chính thức tại OOF-tuned threshold (`official_oof_threshold`)

| Model | Threshold | Accuracy | Precision | Recall | F1 | ROC-AUC | PR-AUC | TN / FP / FN / TP |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| Random Forest (Default) Tuned | `0.30` | `0.7941` | `0.5348` | `0.5332` | `0.5340` | `0.7773` | `0.5610` | `4052 / 615 / 619 / 707` |
| Random Forest (Balanced) Tuned | `0.55` | `0.7918` | `0.5281` | `0.5520` | `0.5398` | `0.7753` | `0.5584` | `4013 / 654 / 594 / 732` |
| **XGBoost Tuned ★** | **`0.60`** | **`0.7981`** | **`0.5457`** | **`0.5219`** | **`0.5335`** | **`0.7769`** | **`0.5620`** | **`4091 / 576 / 634 / 692`** |

#### B. Đánh giá tham chiếu tại Default Threshold = `0.50` (`default_050_reference`)

| Model | Threshold | Accuracy | Precision | Recall | F1 | ROC-AUC | PR-AUC | TN / FP / FN / TP |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| Random Forest (Default) Tuned | `0.50` | `0.8206` | `0.6785` | `0.3597` | `0.4702` | `0.7773` | `0.5610` | `4441 / 226 / 849 / 477` |
| Random Forest (Balanced) Tuned | `0.50` | `0.7764` | `0.4956` | `0.5950` | `0.5408` | `0.7753` | `0.5584` | `3864 / 803 / 537 / 789` |
| XGBoost Tuned | `0.50` | `0.7686` | `0.4820` | `0.6161` | `0.5409` | `0.7769` | `0.5620` | `3789 / 878 / 509 / 817` |

*(Ghi chú: Bộ số `Accuracy=0.7686, Precision=0.4820, Recall=0.6161, F1=0.5409` là kết quả tại ngưỡng mặc định `0.50`, còn tại ngưỡng chính thức `0.60` kết quả là `Accuracy=0.7981, Precision=0.5457, Recall=0.5219, F1=0.5335`; cả hai đã được tách bạch hoàn toàn trong CSV, JSON và Markdown Week 8.)*

---

## 10. Leakage Audit

Kết quả chạy thực tế từ hàm `leakage_audit_week8()` tại Cell 31 (`execution_count=16`) của [06_Hyperparameter_Tuning.ipynb](file:///f:/DATN/project/notebooks/06_Hyperparameter_Tuning.ipynb) (không còn hardcode `True`):

| Check | Trạng thái | Bằng chứng kiểm chứng thực tế |
|---|---|---|
| Check 1: Test set không dùng trong hyperparameter tuning | **PASS** | `tuning_n=[23972, 23972, 23972] == len(X_train)`, bước `cv_tuning` (index 0) chạy trước `test_evaluation` (index 4). |
| Check 2: Model selection không dùng `X_test`/`y_test` hoặc Test metrics | **PASS** | `inspect.signature(select_official_model)` chỉ nhận `['cv_oof_candidates', 'n_splits']`, zero khóa `"test"`, chạy tại index 2 < index 4, `locked=XGBoost Tuned`. |
| Check 3: Threshold tuning chỉ dùng Train OOF | **PASS** | `oof_len=23972 == len(y_train)`, chạy tại index 3 < index 4, `locked_threshold=0.60 == final_threshold`. |
| Check 4: `RobustScaler` fit chỉ trên `X_train` (empirical + Week 5) | **PASS** | Kiểm chứng trực tiếp `models/robust_scaler.pkl`: `n_feat=22`, `train_med_err=5.07e-17`, `test_med_err=0.0248` (tập train được center về 0, tập test giữ độ lệch tự nhiên). *Lưu ý: quá trình fit gốc thuộc Week 5 (`02_Preprocessing.ipynb`).* |
| Check 5: SMOTE không rò rỉ | **PASS** | `SMOTE=False, X_train rows=23972` (không dùng SMOTE). |
| Check 6: `StratifiedKFold` được sử dụng | **PASS** | Kiểm tra thực tế đối tượng `CV`: `StratifiedKFold(n_splits=5, random_state=42, shuffle=True)`. |
| Check 7: Final test evaluation chỉ chạy sau model & threshold selection | **PASS** | Chuỗi sự kiện ghi nhận lúc chạy: `['cv_tuning', 'train_oof_evaluation', 'model_selection', 'oof_threshold_selection', 'test_evaluation']`. |
| Data Integrity (Target exclusion, ID exclusion, NaN=0, Inf=0, 33 cols) | **PASS** | Xác minh trực tiếp trên `X_train`, `X_test` (`nan=0`, `inf=0`, `cols=33`). |

---

## 11. Regression

- **Git working tree (`git status --short`):** Chỉ có các tệp Week 8 (`notebooks/06_Hyperparameter_Tuning.ipynb`, `src/model_tuning.py`, `reports/week8_*`, `reports/Week8_Tuning_Model_Selection_Report.md`, `reports/figures/week8_*.png`) được cập nhật.
- **Không thay đổi:** API (`api/`), FastAPI, Streamlit (`app.py`), `src/prediction.py`, `src/database.py`, schema PostgreSQL, 23 input fields, `src/feature_engineering.py`, DCCT, và các báo cáo Word (`Bao_Cao_DATN_NguyenTrongThe_Full_FINAL.docx` giữ nguyên timestamp `2026-11-19 3:56:34 PM`, size `4,895,701 bytes`). Không retrain toàn bộ project (chỉ chạy lại Week 8).
- **Kiểm thử hồi quy sau sửa đổi:**
  - `python scripts/test_week10.py`: **6/6 PASS** (`Normal=0.1189`, `High=0.7822 > 0.60`, `Low=0.1896 < 0.30`, `33 features match X_train_fe.csv`, `prob diff = 0.00e+00`, `SHAP expected_value = 0.089860`).
  - `python tests/test_api_and_consistency.py`: **8/8 PASS** (`/health` HTTP 200 `threshold=0.60`, ML consistency `prob diff = 0.000039`, High/Low risk checks, HTTP 422 validation checks, pagination & 404 checks; PostgreSQL offline được xử lý Graceful Degradation đúng thiết kế).

---

## 12. Final Verdict

**PASS**

Chứng minh đầy đủ:
- `Model Selection không dùng Test`: `select_official_model` chỉ nhận CV PR-AUC và Train-OOF metrics trên `X_train/y_train` (`event_order` index 2 < 4, zero `"test"` keys).
- **AND** `Threshold Selection không dùng Test`: `threshold_analysis_oof` chạy `cross_val_predict` trên `X_train/y_train` (`oof_len=23972`, index 3 < 4), chọn `0.60`.
- **AND** `Test Evaluation xảy ra sau Model Selection`: `test_evaluation` là bước cuối cùng (index 4), sau khi `SELECTED_NAME` và `SELECTED_THR` đã bị khóa.
- **AND** `final_candidate_model.pkl khớp model chính thức`: `XGBClassifier` (`XGBoost Tuned`), `SHA256 = 7f1f763a63d97a59ec18ad366d94a1b48000d921333e9295552b03f86f31177e` khớp giữa `final_candidate_model.pkl`, `xgboost_tuned.pkl` và `week8_model_selection_meta.json`.
- **AND** `metrics nhất quán với threshold`: Tách bạch rõ `threshold=0.60` (`Accuracy=0.7981, Precision=0.5457, Recall=0.5219, F1=0.5335`) và `threshold=0.50` (`Accuracy=0.7686, Precision=0.4820, Recall=0.6161, F1=0.5409`) trong toàn bộ CSV, JSON, notebook và Markdown Week 8.

*(Lưu ý cho bước tiếp theo ngoài phạm vi task này: Cần cập nhật thủ công các bảng/câu văn liên quan đến tiêu chí chọn model và cặp số liệu `thr=0.60` vs `thr=0.50` trong báo cáo Word khi đến giai đoạn chỉnh sửa Word.)*
