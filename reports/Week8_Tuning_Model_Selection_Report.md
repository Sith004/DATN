# WEEK 8 — HYPERPARAMETER TUNING & MODEL SELECTION (LEAKAGE-FREE)

> **Đề tài:** Nghiên cứu xây dựng mô hình Machine Learning trong đánh giá và dự báo rủi ro tín dụng khách hàng  
> **Sinh viên:** Nguyễn Trọng Thể — MSSV: 1150080117  
> **Giai đoạn:** Tuần 8 — Hyperparameter Tuning & Model Selection  

---

## 1. Mục tiêu & Quy trình chuẩn (Zero Test Leakage)

```text
X_train / y_train → RandomizedSearchCV (5-fold) → CV PR-AUC & Train-OOF Metrics
  → Official Model Selection (KHÔNG dùng Test) → OOF Threshold Selection (Train)
  → Final Test Evaluation (X_test / y_test CHỈ dùng SAU KHI model & threshold đã khóa)
```

---

## 2. Dữ liệu sử dụng

| Thông tin | Giá trị |
|-----------|---------|
| Dataset | Default of Credit Card Clients (UCI) |
| X_train_fe shape | (23,972 × 33) |
| X_test_fe shape  | (5,993 × 33) |
| Số features | 33 |
| Train Class 0 (Non-default) | 18,668 (77.87%) |
| Train Class 1 (Default)     | 5,304 (22.13%) |
| Imbalance ratio (0:1)       | 3.52:1 |
| Random state | 42 |
| Train/test split | 80/20 Stratified (từ Tuần 5, không thay đổi) |

---

## 3. Baseline từ Week 7 (Test @ thr=0.50)

| Model | Accuracy | Precision | Recall | F1 | ROC-AUC | PR-AUC |
|-------|----------|-----------|--------|----|---------|--------|
| Random Forest (Default) | 0.8143 | 0.6364 | 0.3748 | 0.4718 | 0.7659 | 0.5381 |
| Random Forest (Balanced) | 0.7973 | 0.5471 | 0.4864 | 0.5150 | 0.7661 | 0.5297 |
| XGBoost (Baseline) | 0.8201 | 0.6766 | 0.3582 | 0.4684 | 0.7792 | 0.5611 |

---

## 4. Cross-Validation & Train-OOF Metrics (Dùng cho Model Selection — Không dùng Test)

Chiến lược: `RandomizedSearchCV(n_iter=25, scoring='average_precision', cv=StratifiedKFold(n_splits=5, shuffle=True, random_state=42))` fit duy nhất trên `X_train, y_train`.

| Model | CV PR-AUC (±Std) | OOF PR-AUC | OOF ROC-AUC | OOF Recall (@0.50) | OOF Precision (@0.50) | OOF F1 (@0.50) |
|-------|------------------|------------|-------------|--------------------|-----------------------|----------------|
| Random Forest (Default) Tuned | 0.5656 (±0.0088) | 0.5635 | 0.7858 | 0.3637 | 0.6733 | 0.4723 |
| Random Forest (Balanced) Tuned | 0.5627 (±0.0096) | 0.5603 | 0.7856 | 0.5980 | 0.4932 | 0.5406 |
| XGBoost Tuned | 0.5646 (±0.0122) | 0.5626 | 0.7862 | 0.6192 | 0.4831 | 0.5427 |

### Best Parameters
**Random Forest (Default) Tuned:**
```json
{
  "n_estimators": 250,
  "min_samples_split": 10,
  "min_samples_leaf": 4,
  "max_features": 0.5,
  "max_depth": 10
}
```
**Random Forest (Balanced) Tuned:**
```json
{
  "n_estimators": 250,
  "min_samples_split": 10,
  "min_samples_leaf": 4,
  "max_features": 0.5,
  "max_depth": 10
}
```
**XGBoost Tuned:**
```json
{
  "subsample": 0.6,
  "reg_lambda": 1.0,
  "reg_alpha": 0.5,
  "n_estimators": 250,
  "min_child_weight": 1,
  "max_depth": 6,
  "learning_rate": 0.03,
  "gamma": 0.3,
  "colsample_bytree": 0.9
}
```

---

## 5. Official Model Selection (Zero Test Leakage)

- **Selection Rule:** Primary: CV PR-AUC (Stratified 5-fold average_precision) with 1-SE near-tie tolerance; Secondary tie-breaker (Train-OOF @0.50): (oof_f1_050, oof_recall_050, oof_roc_auc, cv_pr_auc). Zero test metrics used.
- **Top CV PR-AUC Model:** `Random Forest (Default) Tuned` (`0.5656 ± 0.0088`)
- **1-SE Tolerance:** `0.0039`
- **Near-Tied Candidates (within 1-SE):** Random Forest (Default) Tuned, Random Forest (Balanced) Tuned, XGBoost Tuned
- **Chênh lệch CV PR-AUC so với model đứng đầu:** `{'Random Forest (Default) Tuned': 0.0, 'Random Forest (Balanced) Tuned': -0.002901, 'XGBoost Tuned': -0.001018}`
- **Official Selected Model:** **`XGBoost Tuned`** (chọn qua Secondary Train-OOF criteria: cao nhất về OOF F1 `@0.50` = `0.5427`, OOF Recall `@0.50` = `0.6192`, và OOF ROC-AUC = `0.7862`; không dùng bất kỳ dữ liệu Test nào).

---

## 6. Threshold Analysis (Out-of-Fold trên Train — Không dùng Test)

| Model | Best Threshold (max OOF F1) | OOF Precision | OOF Recall | OOF F1 | OOF Accuracy |
|-------|-----------------------------|---------------|------------|--------|--------------|
| Random Forest (Default) Tuned | 0.30 | 0.5424 | 0.5486 | 0.5455 | 0.7977 |
| Random Forest (Balanced) Tuned | 0.55 | 0.5350 | 0.5584 | 0.5465 | 0.7949 |
| XGBoost Tuned | 0.60 | 0.5608 | 0.5321 | 0.5461 | 0.8043 |

**Ngưỡng chính thức của `XGBoost Tuned`:** `0.60` (tìm từ `cross_val_predict` trên `X_train, y_train`).

---

## 7. Final Test Set Evaluation (Thực hiện SAU Model Selection & Threshold Selection)

### 7.1 Final Test Metrics tại Official OOF Threshold (Tách biệt hoàn toàn khỏi thr=0.50)

| Model | Threshold | Accuracy | Precision | Recall | F1 | ROC-AUC | PR-AUC |
|-------|-----------|----------|-----------|--------|----|---------|--------|
| Random Forest (Default) Tuned | 0.30 | 0.7941 | 0.5348 | 0.5332 | 0.5340 | 0.7773 | 0.5610 |
| Random Forest (Balanced) Tuned | 0.55 | 0.7918 | 0.5281 | 0.5520 | 0.5398 | 0.7753 | 0.5584 |
| XGBoost Tuned ★ | 0.60 | 0.7981 | 0.5457 | 0.5219 | 0.5335 | 0.7769 | 0.5620 |

### 7.2 Test Metrics tham chiếu tại Default Threshold = 0.50 (So sánh với Week 7 Baseline)

| Model | Threshold | Accuracy | Precision | Recall | F1 | ROC-AUC | PR-AUC |
|-------|-----------|----------|-----------|--------|----|---------|--------|
| Random Forest (Default) Tuned | 0.50 | 0.8206 | 0.6785 | 0.3597 | 0.4702 | 0.7773 | 0.5610 |
| Random Forest (Balanced) Tuned | 0.50 | 0.7764 | 0.4956 | 0.5950 | 0.5408 | 0.7753 | 0.5584 |
| XGBoost Tuned | 0.50 | 0.7686 | 0.4820 | 0.6161 | 0.5409 | 0.7769 | 0.5620 |

### 7.3 Before vs After Tuning (Test @ threshold=0.50)

| Model | Metric | Before (Week 7) | After (Week 8 @0.50) | Δ |
|-------|--------|-----------------|----------------------|---|
| Random Forest (Default) Tuned | PR-AUC | 0.5381 | 0.5610 | +0.0229 |
| Random Forest (Default) Tuned | ROC-AUC | 0.7659 | 0.7773 | +0.0114 |
| Random Forest (Default) Tuned | F1 | 0.4718 | 0.4702 | -0.0016 |
| Random Forest (Default) Tuned | RECALL | 0.3748 | 0.3597 | -0.0151 |
| Random Forest (Default) Tuned | PRECISION | 0.6364 | 0.6785 | +0.0421 |
| Random Forest (Balanced) Tuned | PR-AUC | 0.5297 | 0.5584 | +0.0287 |
| Random Forest (Balanced) Tuned | ROC-AUC | 0.7661 | 0.7753 | +0.0092 |
| Random Forest (Balanced) Tuned | F1 | 0.5150 | 0.5408 | +0.0258 |
| Random Forest (Balanced) Tuned | RECALL | 0.4864 | 0.5950 | +0.1086 |
| Random Forest (Balanced) Tuned | PRECISION | 0.5471 | 0.4956 | -0.0515 |
| XGBoost Tuned | PR-AUC | 0.5611 | 0.5620 | +0.0009 |
| XGBoost Tuned | ROC-AUC | 0.7792 | 0.7769 | -0.0023 |
| XGBoost Tuned | F1 | 0.4684 | 0.5409 | +0.0725 |
| XGBoost Tuned | RECALL | 0.3582 | 0.6161 | +0.2579 |
| XGBoost Tuned | PRECISION | 0.6766 | 0.4820 | -0.1946 |

---

## 8. Leakage Audit (Programmatic Verification)

**Kết quả tổng hợp: ✓ PASS**

| Check | Trạng thái | Bằng chứng thực thi |
|-------|-----------|---------------------|
| Check 1: Test set không dùng trong hyperparameter tuning | PASS | `tuning_n=[23972, 23972, 23972], train_n=23972, order=0->4` |
| Check 2: Model selection không dùng X_test/y_test hoặc Test metrics | PASS | `sig=['cv_oof_candidates', 'n_splits'], order=2->4, locked=XGBoost Tuned` |
| Check 3: Threshold tuning chỉ dùng Train OOF (không dùng Test) | PASS | `oof_len=23972, y_train_len=23972, order=3->4` |
| Check 4: RobustScaler fit chỉ trên X_train (empirical + Week 5) | PASS | `n_feat=22, train_med_err=5.07e-17, test_med_err=0.0248` |
| Check 5: SMOTE không rò rỉ (N/A — không dùng SMOTE) | PASS | `SMOTE=False, X_train rows=23972` |
| Check 6: StratifiedKFold(n_splits=5, shuffle=True) được sử dụng | PASS | `StratifiedKFold(n_splits=5, random_state=42, shuffle=True)` |
| Check 7: Final test evaluation chỉ chạy sau model & threshold selection | PASS | `actual_order=['cv_tuning', 'train_oof_evaluation', 'model_selection', 'oof_threshold_selection', 'test_evaluation']` |
| Data: Target không trong X_train/X_test | PASS | `` |
| Data: ID không trong X_train/X_test | PASS | `` |
| Data: Không có NaN | PASS | `nan=0` |
| Data: Không có Inf | PASS | `inf=0` |
| Data: Feature consistency train/test | PASS | `cols=33` |

---

## 9. Kết luận Week 8

- **Selected Model:** `XGBoost Tuned` (`models/final_candidate_model.pkl`)
- **Official Threshold:** `0.60` (OOF F1 on Train)
- **Leakage Status:** Zero Test Leakage — Test set chỉ được sử dụng sau khi Model Selection và Threshold Selection đã hoàn tất.
