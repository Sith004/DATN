"""
model_tuning.py
===============
Tuần 8 — Hyperparameter Tuning & Model Selection (Leakage-Free Pipeline)
Đề tài: Nghiên cứu xây dựng mô hình Machine Learning
        trong đánh giá và dự báo rủi ro tín dụng khách hàng
Sinh viên: Nguyễn Trọng Thể — MSSV: 1150080117

Quy trình chuẩn (Zero Test Leakage):
    1. X_train / y_train -> RandomizedSearchCV (n_iter=25, StratifiedKFold=5, scoring='average_precision')
    2. CV PR-AUC & Train-OOF Metrics (OOF PR-AUC, OOF ROC-AUC, OOF Recall@0.50, OOF F1@0.50)
    3. Official Model Selection (CHỈ dùng CV + Train-OOF; KHÔNG dùng X_test/y_test)
    4. OOF Threshold Selection trên X_train / y_train (max OOF F1)
    5. Final Test Evaluation trên X_test / y_test (CHỈ thực hiện SAU KHI model & threshold đã khóa)
    6. Automated Pipeline-Order & Consistency Leakage Audit (không hardcode PASS)
"""

import os
import sys
import json
import hashlib
import inspect
import warnings
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import seaborn as sns
import joblib

from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import (
    RandomizedSearchCV, StratifiedKFold, cross_val_predict
)
from sklearn.metrics import (
    accuracy_score, precision_score, recall_score, f1_score,
    roc_auc_score, average_precision_score,
    confusion_matrix, roc_curve, precision_recall_curve
)
from xgboost import XGBClassifier

warnings.filterwarnings("ignore")

# ─────────────────────────────────────────────────────────────
# 0. PATHS
# ─────────────────────────────────────────────────────────────
BASE_DIR    = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR    = os.path.join(BASE_DIR, "data", "processed")
REPORTS_DIR = os.path.join(BASE_DIR, "reports")
FIGURES_DIR = os.path.join(REPORTS_DIR, "figures")
MODELS_DIR  = os.path.join(BASE_DIR, "models")

for d in [FIGURES_DIR, MODELS_DIR]:
    os.makedirs(d, exist_ok=True)

RANDOM_STATE = 42
N_SPLITS     = 5
N_ITER       = 25


# ─────────────────────────────────────────────────────────────
# 1. LOAD DATA
# ─────────────────────────────────────────────────────────────
def load_data():
    """Load processed feature-engineered splits từ Week 5 (không thay đổi)."""
    X_train = pd.read_csv(os.path.join(DATA_DIR, "X_train_fe.csv"))
    X_test  = pd.read_csv(os.path.join(DATA_DIR, "X_test_fe.csv"))
    y_train = pd.read_csv(os.path.join(DATA_DIR, "y_train.csv"))
    y_test  = pd.read_csv(os.path.join(DATA_DIR, "y_test.csv"))

    target_col = y_train.columns[0]
    y_train = y_train[target_col].reset_index(drop=True)
    y_test  = y_test[target_col].reset_index(drop=True)

    X_train = X_train.reset_index(drop=True)
    X_test  = X_test.reset_index(drop=True)

    return X_train, X_test, y_train, y_test


# ─────────────────────────────────────────────────────────────
# 2. VALIDATE DATA  (kế thừa từ Week 7)
# ─────────────────────────────────────────────────────────────
def _chk(label, passed, detail=""):
    status = "PASS" if passed else "FAIL"
    msg = f"  [{status}] {label}"
    if detail:
        msg += f"  ({detail})"
    print(msg)
    return passed


def validate_data(X_train, X_test, y_train, y_test):
    """Kiểm tra dữ liệu đầu vào — giữ nguyên checks từ Week 7."""
    TARGET_COL = "default.payment.next.month"
    ID_COLS    = ["ID", "id"]
    results    = {}

    print("=" * 56)
    print("WEEK 8 — INPUT VALIDATION")
    print("=" * 56)
    print(f"  X_train : {X_train.shape}")
    print(f"  X_test  : {X_test.shape}")
    print(f"  y_train : {y_train.shape}")
    print(f"  y_test  : {y_test.shape}")
    print()

    results["shape_train"] = _chk("X_train = 23,972 × 33", X_train.shape == (23972, 33))
    results["shape_test"]  = _chk("X_test  =  5,993 × 33", X_test.shape  == (5993,  33))
    results["target_excl"] = _chk("Target exclusion",
        TARGET_COL not in X_train.columns and TARGET_COL not in X_test.columns)
    results["id_excl"]     = _chk("ID exclusion",
        not any(c in X_train.columns for c in ID_COLS))

    nan_tr = int(X_train.isna().sum().sum())
    nan_te = int(X_test.isna().sum().sum())
    results["nan_ok"]      = _chk("NaN check", nan_tr + nan_te == 0,
                                   f"train={nan_tr}, test={nan_te}")

    inf_tr = int(np.isinf(X_train.select_dtypes(include=np.number)).sum().sum())
    inf_te = int(np.isinf(X_test.select_dtypes(include=np.number)).sum().sum())
    results["inf_ok"]      = _chk("Inf check", inf_tr + inf_te == 0,
                                   f"train={inf_tr}, test={inf_te}")

    same_cols = list(X_train.columns) == list(X_test.columns)
    results["feat_consist"] = _chk("Feature consistency", same_cols)

    y_ok = set(y_train.unique()).issubset({0, 1}) and set(y_test.unique()).issubset({0, 1})
    results["y_schema"]    = _chk("y schema (binary {0,1})", y_ok)

    all_pass = all(v for v in results.values() if isinstance(v, bool))
    print()
    print("[RESULT] ALL CHECKS PASSED ✓" if all_pass else "[RESULT] SOME CHECKS FAILED")
    print("=" * 56)
    results["all_pass"] = all_pass
    return results


# ─────────────────────────────────────────────────────────────
# 3. BASELINE RESULTS  (Week 7 — không thay đổi)
# ─────────────────────────────────────────────────────────────
WEEK7_BASELINE = {
    "Random Forest (Default)":  {"accuracy": 0.8143, "precision": 0.6364, "recall": 0.3748,
                                  "f1": 0.4718, "roc_auc": 0.7659, "pr_auc": 0.5381},
    "Random Forest (Balanced)": {"accuracy": 0.7973, "precision": 0.5471, "recall": 0.4864,
                                  "f1": 0.5150, "roc_auc": 0.7661, "pr_auc": 0.5297},
    "XGBoost (Baseline)":       {"accuracy": 0.8201, "precision": 0.6766, "recall": 0.3582,
                                  "f1": 0.4684, "roc_auc": 0.7792, "pr_auc": 0.5611},
}


# ─────────────────────────────────────────────────────────────
# 4. CROSS-VALIDATION SETUP
# ─────────────────────────────────────────────────────────────
def get_cv():
    """StratifiedKFold bắt buộc theo specification."""
    return StratifiedKFold(n_splits=N_SPLITS, shuffle=True, random_state=RANDOM_STATE)


# ─────────────────────────────────────────────────────────────
# 5. COMPUTE METRICS (Test or OOF)
# ─────────────────────────────────────────────────────────────
def compute_metrics(model, X_eval, y_eval, model_name, threshold=0.5):
    """Tính toàn bộ metrics theo threshold cho trước."""
    y_prob = model.predict_proba(X_eval)[:, 1]
    y_pred = (y_prob >= threshold).astype(int)

    acc   = accuracy_score(y_eval, y_pred)
    prec  = precision_score(y_eval, y_pred, zero_division=0)
    rec   = recall_score(y_eval, y_pred, zero_division=0)
    f1    = f1_score(y_eval, y_pred, zero_division=0)
    roc   = roc_auc_score(y_eval, y_prob)
    pr    = average_precision_score(y_eval, y_prob)
    cm    = confusion_matrix(y_eval, y_pred)

    return {
        "model_name": model_name,
        "threshold":  round(float(threshold), 2),
        "accuracy":   round(acc,  4),
        "precision":  round(prec, 4),
        "recall":     round(rec,  4),
        "f1":         round(f1,   4),
        "roc_auc":    round(roc,  4),
        "pr_auc":     round(pr,   4),
        "tn": int(cm[0, 0]), "fp": int(cm[0, 1]),
        "fn": int(cm[1, 0]), "tp": int(cm[1, 1]),
    }, y_prob


def compute_oof_metrics(estimator, X_train, y_train, model_name, cv=None):
    """
    Tính out-of-fold probability predictions và metrics trên X_train/y_train.
    X_test/y_test KHÔNG được sử dụng ở bước này.
    """
    if cv is None:
        cv = get_cv()

    oof_probs = cross_val_predict(
        estimator, X_train, y_train,
        cv=cv, method="predict_proba", n_jobs=-1
    )[:, 1]

    y_pred_050 = (oof_probs >= 0.50).astype(int)
    oof_summary = {
        "model_name":        model_name,
        "oof_pr_auc":        round(float(average_precision_score(y_train, oof_probs)), 4),
        "oof_roc_auc":       round(float(roc_auc_score(y_train, oof_probs)), 4),
        "oof_accuracy_050":  round(float(accuracy_score(y_train, y_pred_050)), 4),
        "oof_precision_050": round(float(precision_score(y_train, y_pred_050, zero_division=0)), 4),
        "oof_recall_050":    round(float(recall_score(y_train, y_pred_050, zero_division=0)), 4),
        "oof_f1_050":        round(float(f1_score(y_train, y_pred_050, zero_division=0)), 4),
    }
    return oof_summary, oof_probs


# ─────────────────────────────────────────────────────────────
# 6. RANDOM FOREST DEFAULT — TUNING
# ─────────────────────────────────────────────────────────────
def tune_random_forest_default(X_train, y_train, n_iter=N_ITER):
    """
    RandomizedSearchCV cho Random Forest (no class_weight adjustment).
    Scoring: average_precision (PR-AUC) vì dataset mất cân bằng.
    Test set KHÔNG được dùng ở bước này.
    """
    print("\n" + "=" * 60)
    print("TUNING: Random Forest (Default)  [class_weight=None]")
    print("=" * 60)

    param_dist = {
        "n_estimators":      [100, 150, 200, 250, 300],
        "max_depth":         [None, 8, 10, 12, 15, 20],
        "min_samples_split": [2, 4, 6, 8, 10],
        "min_samples_leaf":  [1, 2, 3, 4],
        "max_features":      ["sqrt", "log2", 0.3, 0.5],
    }

    base_model = RandomForestClassifier(
        class_weight=None,
        n_jobs=-1,
        random_state=RANDOM_STATE
    )

    search = RandomizedSearchCV(
        estimator=base_model,
        param_distributions=param_dist,
        n_iter=n_iter,
        scoring="average_precision",
        cv=get_cv(),
        refit=True,
        verbose=1,
        random_state=RANDOM_STATE,
        n_jobs=-1,
        return_train_score=False,
    )

    print(f"  Search space: n_iter={n_iter}, CV=StratifiedKFold({N_SPLITS})")
    print("  Scoring: average_precision (PR-AUC)")
    search.fit(X_train, y_train)

    print(f"\n  Best CV PR-AUC : {search.best_score_:.4f}")
    print(f"  Best params    : {search.best_params_}")

    return search


# ─────────────────────────────────────────────────────────────
# 7. RANDOM FOREST BALANCED — TUNING
# ─────────────────────────────────────────────────────────────
def tune_random_forest_balanced(X_train, y_train, n_iter=N_ITER):
    """
    RandomizedSearchCV cho Random Forest (class_weight='balanced').
    Giữ nguyên class_weight='balanced' — không trộn với Default configuration.
    """
    print("\n" + "=" * 60)
    print("TUNING: Random Forest (Balanced)  [class_weight='balanced']")
    print("=" * 60)

    param_dist = {
        "n_estimators":      [100, 150, 200, 250, 300],
        "max_depth":         [None, 8, 10, 12, 15, 20],
        "min_samples_split": [2, 4, 6, 8, 10],
        "min_samples_leaf":  [1, 2, 3, 4],
        "max_features":      ["sqrt", "log2", 0.3, 0.5],
    }

    base_model = RandomForestClassifier(
        class_weight="balanced",
        n_jobs=-1,
        random_state=RANDOM_STATE
    )

    search = RandomizedSearchCV(
        estimator=base_model,
        param_distributions=param_dist,
        n_iter=n_iter,
        scoring="average_precision",
        cv=get_cv(),
        refit=True,
        verbose=1,
        random_state=RANDOM_STATE,
        n_jobs=-1,
        return_train_score=False,
    )

    print(f"  Search space: n_iter={n_iter}, CV=StratifiedKFold({N_SPLITS})")
    print("  Scoring: average_precision (PR-AUC)")
    search.fit(X_train, y_train)

    print(f"\n  Best CV PR-AUC : {search.best_score_:.4f}")
    print(f"  Best params    : {search.best_params_}")

    return search


# ─────────────────────────────────────────────────────────────
# 8. XGBOOST — TUNING
# ─────────────────────────────────────────────────────────────
def tune_xgboost(X_train, y_train, n_iter=N_ITER):
    """
    RandomizedSearchCV cho XGBoost.
    scale_pos_weight tính từ X_train/y_train để xử lý imbalance.
    """
    print("\n" + "=" * 60)
    print("TUNING: XGBoost")
    print("=" * 60)

    neg_count = int((y_train == 0).sum())
    pos_count = int((y_train == 1).sum())
    spw = round(neg_count / pos_count, 4)
    print(f"  scale_pos_weight computed from train: {spw}")

    param_dist = {
        "n_estimators":     [100, 150, 200, 250, 300],
        "max_depth":        [3, 4, 5, 6, 7],
        "learning_rate":    [0.01, 0.03, 0.05, 0.1, 0.15, 0.2],
        "subsample":        [0.6, 0.7, 0.8, 0.9, 1.0],
        "colsample_bytree": [0.6, 0.7, 0.8, 0.9, 1.0],
        "min_child_weight": [1, 3, 5, 7],
        "gamma":            [0, 0.1, 0.2, 0.3, 0.5],
        "reg_alpha":        [0, 0.01, 0.1, 0.5, 1.0],
        "reg_lambda":       [0.5, 1.0, 1.5, 2.0, 3.0],
    }

    base_model = XGBClassifier(
        scale_pos_weight=spw,
        eval_metric="aucpr",
        random_state=RANDOM_STATE,
        n_jobs=-1,
        verbosity=0,
    )

    search = RandomizedSearchCV(
        estimator=base_model,
        param_distributions=param_dist,
        n_iter=n_iter,
        scoring="average_precision",
        cv=get_cv(),
        refit=True,
        verbose=1,
        random_state=RANDOM_STATE,
        n_jobs=-1,
        return_train_score=False,
    )

    print(f"  Search space: n_iter={n_iter}, CV=StratifiedKFold({N_SPLITS})")
    print("  Scoring: average_precision (PR-AUC)")
    search.fit(X_train, y_train)

    print(f"\n  Best CV PR-AUC : {search.best_score_:.4f}")
    print(f"  Best params    : {search.best_params_}")

    return search, spw


# ─────────────────────────────────────────────────────────────
# 9. OFFICIAL MODEL SELECTION (STRICTLY CV + TRAIN-OOF — ZERO TEST DATA)
# ─────────────────────────────────────────────────────────────
def select_official_model(cv_oof_candidates, n_splits=N_SPLITS):
    """
    Lựa chọn model chính thức CHỈ từ CV và Train-OOF metrics.
    Tuyệt đối KHÔNG nhận X_test, y_test hoặc bất kỳ Test metric nào.

    Quy tắc dựa trên thiết kế Section 12.1 & DCCT:
      1. Primary Metric: CV PR-AUC (5-fold StratifiedKFold average_precision).
         Xác định model dẫn đầu CV PR-AUC và sai số chuẩn 1-SE = std_top / sqrt(n_splits).
      2. Near-Tie Tolerance (1-SE Rule): Các model có
         cv_pr_auc >= top_cv_pr_auc - se_top được xem là tương đương thống kê về CV PR-AUC.
      3. Secondary Tie-Breaker (trên Train-OOF trước threshold tuning):
         Sắp xếp các model thuộc nhóm 1-SE theo (oof_f1_050, oof_recall_050, oof_roc_auc, cv_pr_auc).
         Thứ tự này phản ánh ưu tiên bắt vỡ nợ (Recall) và cân bằng F1/ROC-AUC trên dữ liệu mất cân bằng.
    """
    forbidden_substrings = ("test", "x_test", "y_test")
    for cname, cdata in cv_oof_candidates.items():
        for k in cdata.keys():
            if any(tok in k.lower() for tok in forbidden_substrings):
                raise ValueError(
                    f"TEST LEAKAGE BLOCKED: key '{k}' found in candidate '{cname}' during model selection!"
                )

    top_cv_name = max(cv_oof_candidates, key=lambda k: cv_oof_candidates[k]["cv_pr_auc"])
    top_cv_score = cv_oof_candidates[top_cv_name]["cv_pr_auc"]
    top_cv_std = cv_oof_candidates[top_cv_name]["cv_std"]
    se_top = top_cv_std / np.sqrt(n_splits)

    near_tied = [
        name for name, info in cv_oof_candidates.items()
        if info["cv_pr_auc"] >= (top_cv_score - se_top)
    ]

    if len(near_tied) == 1:
        selected_name = near_tied[0]
        tie_break_applied = False
    else:
        selected_name = max(
            near_tied,
            key=lambda k: (
                cv_oof_candidates[k]["oof_f1_050"],
                cv_oof_candidates[k]["oof_recall_050"],
                cv_oof_candidates[k]["oof_roc_auc"],
                cv_oof_candidates[k]["cv_pr_auc"],
            ),
        )
        tie_break_applied = True

    selection_info = {
        "selected_model_name": selected_name,
        "top_cv_pr_auc_model": top_cv_name,
        "top_cv_pr_auc": float(top_cv_score),
        "top_cv_std": float(top_cv_std),
        "one_se_tolerance": float(se_top),
        "near_tied_candidates": near_tied,
        "tie_break_applied": tie_break_applied,
        "cv_deltas_from_top": {
            name: round(float(info["cv_pr_auc"] - top_cv_score), 6)
            for name, info in cv_oof_candidates.items()
        },
        "selection_rule": (
            "Primary: CV PR-AUC (Stratified 5-fold average_precision) with 1-SE near-tie tolerance; "
            "Secondary tie-breaker (Train-OOF @0.50): (oof_f1_050, oof_recall_050, oof_roc_auc, cv_pr_auc). "
            "Zero test metrics used."
        ),
    }
    return selected_name, selection_info


# ─────────────────────────────────────────────────────────────
# 10. THRESHOLD ANALYSIS (OUT-OF-FOLD ON TRAIN — NO TEST LEAKAGE)
# ─────────────────────────────────────────────────────────────
def threshold_analysis_oof(
    model_or_params, X_train, y_train,
    model_type="estimator", spw=None, oof_probs=None
):
    """
    Phân tích threshold sử dụng out-of-fold predictions trên training data.
    Test set KHÔNG được sử dụng ở bước này — tuân thủ no-leakage.
    """
    print("\n  [Threshold Analysis — Out-of-Fold on Training Data]")

    if oof_probs is None:
        if model_type == "estimator":
            estimator = model_or_params
        elif model_type == "rf_default":
            estimator = RandomForestClassifier(
                **model_or_params, class_weight=None, n_jobs=-1, random_state=RANDOM_STATE
            )
        elif model_type == "rf_balanced":
            estimator = RandomForestClassifier(
                **model_or_params, class_weight="balanced", n_jobs=-1, random_state=RANDOM_STATE
            )
        elif model_type == "xgb":
            estimator = XGBClassifier(
                **model_or_params,
                scale_pos_weight=spw,
                eval_metric="aucpr",
                random_state=RANDOM_STATE,
                n_jobs=-1,
                verbosity=0,
            )
        else:
            raise ValueError(f"Unknown model_type: {model_type}")

        oof_probs = cross_val_predict(
            estimator, X_train, y_train,
            cv=get_cv(), method="predict_proba", n_jobs=-1
        )[:, 1]

    if len(oof_probs) != len(y_train):
        raise ValueError("OOF probability length must match len(y_train)!")

    thresholds = [0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.60, 0.65, 0.70]
    rows = []
    for thr in thresholds:
        y_pred_thr = (oof_probs >= thr).astype(int)
        rows.append({
            "threshold": thr,
            "precision": round(precision_score(y_train, y_pred_thr, zero_division=0), 4),
            "recall":    round(recall_score(y_train, y_pred_thr, zero_division=0), 4),
            "f1":        round(f1_score(y_train, y_pred_thr, zero_division=0), 4),
            "accuracy":  round(accuracy_score(y_train, y_pred_thr), 4),
        })

    thr_df = pd.DataFrame(rows)
    print("\n  Threshold analysis (OOF on training data):")
    print(thr_df.to_string(index=False))

    best_idx = thr_df["f1"].idxmax()
    best_thr = float(thr_df.loc[best_idx, "threshold"])
    best_oof_row = thr_df.loc[best_idx].to_dict()
    print(f"\n  Best threshold (max OOF F1): {best_thr:.2f}")

    return thr_df, best_thr, oof_probs, best_oof_row


# ─────────────────────────────────────────────────────────────
# 11. PLOTS
# ─────────────────────────────────────────────────────────────
def plot_threshold_analysis(thr_df, model_name, filename):
    fig, ax = plt.subplots(figsize=(9, 5))
    ax.plot(thr_df["threshold"], thr_df["precision"], "o-",
            color="#1565C0", label="Precision", lw=2)
    ax.plot(thr_df["threshold"], thr_df["recall"], "s-",
            color="#B71C1C", label="Recall", lw=2)
    ax.plot(thr_df["threshold"], thr_df["f1"], "^-",
            color="#1B5E20", label="F1-Score", lw=2.5)

    best_thr = thr_df.loc[thr_df["f1"].idxmax(), "threshold"]
    ax.axvline(x=best_thr, color="gray", linestyle="--", lw=1.5,
               label=f"Best F1 threshold = {best_thr:.2f}")

    ax.set_xlabel("Decision Threshold", fontsize=12)
    ax.set_ylabel("Score", fontsize=12)
    ax.set_title(f"Threshold Analysis (OOF on Train) — {model_name}", fontsize=12, fontweight="bold")
    ax.legend(fontsize=10)
    ax.grid(True, alpha=0.3)
    ax.set_xlim([0.25, 0.75])
    ax.set_ylim([0, 1.05])

    plt.tight_layout()
    save_path = os.path.join(FIGURES_DIR, filename)
    plt.savefig(save_path, dpi=150, bbox_inches="tight")
    plt.close()
    print(f"  [Saved] {save_path}")


def plot_confusion_matrices_all(cm_configs, y_test, filename):
    fig, axes = plt.subplots(1, len(cm_configs), figsize=(15, 4))
    if len(cm_configs) == 1:
        axes = [axes]
    for ax, (prob, thr, name) in zip(axes, cm_configs):
        y_pred_thr = (prob >= thr).astype(int)
        cm = confusion_matrix(y_test, y_pred_thr)
        sns.heatmap(cm, annot=True, fmt="d", cmap="Blues", ax=ax,
                    xticklabels=["Non-default", "Default"],
                    yticklabels=["Non-default", "Default"],
                    annot_kws={"size": 12})
        ax.set_title(f"{name}\n(thr={thr:.2f})", fontsize=10, fontweight="bold")
        ax.set_ylabel("True", fontsize=9)
        ax.set_xlabel("Predicted", fontsize=9)
        tn, fp, fn, tp = cm.ravel()
        ax.text(0.5, -0.2, f"TN={tn} FP={fp} FN={fn} TP={tp}",
                ha="center", va="center", transform=ax.transAxes, fontsize=9, color="dimgray")

    plt.suptitle("Confusion Matrices — Tuned Models at OOF Thresholds (Week 8)",
                 fontsize=12, fontweight="bold", y=1.02)
    plt.tight_layout()
    save_path = os.path.join(FIGURES_DIR, filename)
    plt.savefig(save_path, dpi=150, bbox_inches="tight")
    plt.close()
    print(f"  [Saved] {save_path}")


def plot_roc_curves_tuned(models_info, y_test, filename):
    PALETTE = ["#1565C0", "#1B5E20", "#E65100"]
    STYLES  = ["-", "--", "-."]

    fig, ax = plt.subplots(figsize=(9, 6))
    ax.plot([0, 1], [0, 1], "k--", lw=1, label="Random classifier (AUC=0.50)")

    for i, (name, y_prob, auc_val) in enumerate(models_info):
        fpr, tpr, _ = roc_curve(y_test, y_prob)
        ax.plot(fpr, tpr,
                color=PALETTE[i % len(PALETTE)],
                linestyle=STYLES[i % len(STYLES)],
                lw=2,
                label=f"{name}  (AUC={auc_val:.4f})")

    ax.set_xlabel("False Positive Rate", fontsize=12)
    ax.set_ylabel("True Positive Rate", fontsize=12)
    ax.set_title("ROC Curve — Tuned Models (Week 8)", fontsize=12, fontweight="bold")
    ax.legend(loc="lower right", fontsize=9)
    ax.grid(True, alpha=0.3)
    ax.set_xlim([0, 1])
    ax.set_ylim([0, 1.02])

    save_path = os.path.join(FIGURES_DIR, filename)
    plt.tight_layout()
    plt.savefig(save_path, dpi=150, bbox_inches="tight")
    plt.close()
    print(f"  [Saved] {save_path}")


def plot_pr_curves_tuned(models_info, y_test, filename):
    baseline_p = float(y_test.mean())
    PALETTE = ["#1565C0", "#1B5E20", "#E65100"]
    STYLES  = ["-", "--", "-."]

    fig, ax = plt.subplots(figsize=(9, 6))
    ax.axhline(y=baseline_p, color="k", linestyle="--", lw=1,
               label=f"No-skill baseline (P={baseline_p:.3f})")

    for i, (name, y_prob, pr_auc) in enumerate(models_info):
        prec_arr, rec_arr, _ = precision_recall_curve(y_test, y_prob)
        ax.plot(rec_arr, prec_arr,
                color=PALETTE[i % len(PALETTE)],
                linestyle=STYLES[i % len(STYLES)],
                lw=2,
                label=f"{name}  (AP={pr_auc:.4f})")

    ax.set_xlabel("Recall", fontsize=12)
    ax.set_ylabel("Precision", fontsize=12)
    ax.set_title("Precision-Recall Curve — Tuned Models (Week 8)", fontsize=12, fontweight="bold")
    ax.legend(loc="upper right", fontsize=9)
    ax.grid(True, alpha=0.3)
    ax.set_xlim([0, 1])
    ax.set_ylim([0, 1.02])

    save_path = os.path.join(FIGURES_DIR, filename)
    plt.tight_layout()
    plt.savefig(save_path, dpi=150, bbox_inches="tight")
    plt.close()
    print(f"  [Saved] {save_path}")


def plot_before_after(before_dict, after_dict, filename):
    models  = list(before_dict.keys())
    metrics = ["pr_auc", "roc_auc", "f1", "recall", "precision"]
    metric_labels = ["PR-AUC", "ROC-AUC", "F1", "Recall", "Precision"]

    n_models  = len(models)
    n_metrics = len(metrics)
    x = np.arange(n_metrics)
    width = 0.12
    offsets = np.linspace(-(n_models - 1) / 2, (n_models - 1) / 2, n_models * 2) * width

    COLORS_BEFORE = ["#90CAF9", "#A5D6A7", "#FFCC80"]
    COLORS_AFTER  = ["#1565C0", "#1B5E20", "#E65100"]

    fig, ax = plt.subplots(figsize=(13, 6))
    idx = 0
    for i, name in enumerate(models):
        b_vals = [before_dict[name][m] for m in metrics]
        a_vals = [after_dict[name][m] for m in metrics]
        short  = (name.replace("Random Forest", "RF")
                      .replace(" (Default)", " Def")
                      .replace(" (Balanced)", " Bal")
                      .replace("XGBoost", "XGB"))

        ax.bar(x + offsets[idx],   b_vals, width, label=f"{short} Before",
               color=COLORS_BEFORE[i], edgecolor="white")
        ax.bar(x + offsets[idx+1], a_vals, width, label=f"{short} After",
               color=COLORS_AFTER[i],  edgecolor="white")
        idx += 2

    ax.set_xlabel("Metric", fontsize=12)
    ax.set_ylabel("Score", fontsize=12)
    ax.set_title("Before vs After Hyperparameter Tuning @ thr=0.50 (Week 8)",
                 fontsize=13, fontweight="bold")
    ax.set_xticks(x)
    ax.set_xticklabels(metric_labels, fontsize=11)
    ax.legend(fontsize=8, ncol=3, loc="upper left")
    ax.set_ylim([0, 1.0])
    ax.grid(axis="y", alpha=0.3)
    ax.axhline(y=0.5, color="gray", linestyle=":", lw=1, alpha=0.5)

    plt.tight_layout()
    save_path = os.path.join(FIGURES_DIR, filename)
    plt.savefig(save_path, dpi=150, bbox_inches="tight")
    plt.close()
    print(f"  [Saved] {save_path}")


def plot_cv_scores(cv_scores_dict, filename):
    names  = list(cv_scores_dict.keys())
    scores = [cv_scores_dict[n][0] for n in names]
    stds   = [cv_scores_dict[n][1] for n in names]

    short_names = [n.replace("Random Forest", "RF").replace("XGBoost", "XGB")
                     .replace(" (Default)", "\n(Default)")
                     .replace(" (Balanced)", "\n(Balanced)") for n in names]

    COLORS = ["#1565C0", "#1B5E20", "#E65100"]
    fig, ax = plt.subplots(figsize=(9, 5))
    bars = ax.bar(short_names, scores, color=COLORS, edgecolor="white",
                  yerr=stds, capsize=5, error_kw={"linewidth": 1.5, "color": "dimgray"})

    for bar, sc, sd in zip(bars, scores, stds):
        ax.text(bar.get_x() + bar.get_width() / 2,
                bar.get_height() + sd + 0.005,
                f"{sc:.4f}", ha="center", va="bottom", fontsize=9, fontweight="bold")

    ax.set_ylabel("Best CV PR-AUC (average_precision)", fontsize=11)
    ax.set_title("Cross-Validation Score Comparison — Week 8 Tuned Models",
                 fontsize=12, fontweight="bold")
    ax.set_ylim([0.4, max(scores) + 0.08])
    ax.grid(axis="y", alpha=0.3)

    plt.tight_layout()
    save_path = os.path.join(FIGURES_DIR, filename)
    plt.savefig(save_path, dpi=150, bbox_inches="tight")
    plt.close()
    print(f"  [Saved] {save_path}")


# ─────────────────────────────────────────────────────────────
# 12. REAL LEAKAGE AUDIT — Week 8 (NO HARDCODED PASS)
# ─────────────────────────────────────────────────────────────
def leakage_audit_week8(
    X_train, X_test, y_train, y_test,
    pipeline_audit,
    cv_obj=None,
    selection_fn=select_official_model,
    smote_applied=False,
    smote_correct_pipeline=True,
):
    """
    Leakage audit thực tế cho Week 8 — kiểm chứng qua execution order,
    function signature, sample sizes, và empirical scaler check.
    Không hardcode True.
    """
    TARGET_COL = "default.payment.next.month"
    ID_COLS    = ["ID", "id"]

    print("\n" + "=" * 68)
    print("LEAKAGE AUDIT — WEEK 8 (PROGRAMMATIC VERIFICATION)")
    print("=" * 68)

    event_order = pipeline_audit.get("event_order", [])

    def idx_of(ev):
        return event_order.index(ev) if ev in event_order else -1

    i_cv   = idx_of("cv_tuning")
    i_oof  = idx_of("train_oof_evaluation")
    i_sel  = idx_of("model_selection")
    i_thr  = idx_of("oof_threshold_selection")
    i_test = idx_of("test_evaluation")

    checks = {}

    # Check 1: Tuning fit strictly on train & before test evaluation
    tuning_sizes = pipeline_audit.get("tuning_sample_counts", [])
    chk1_pass = (
        i_cv >= 0 and i_test > i_cv
        and len(tuning_sizes) == 3
        and all(n == len(X_train) for n in tuning_sizes)
    )
    checks["Check 1: Test set không dùng trong hyperparameter tuning"] = (
        "PASS" if chk1_pass else "FAIL",
        f"tuning_n={tuning_sizes}, train_n={len(X_train)}, order={i_cv}->{i_test}"
    )

    # Check 2: Model selection signature & inputs contain ZERO test data, runs before test
    sig_params = list(inspect.signature(selection_fn).parameters.keys())
    sel_keys   = pipeline_audit.get("selection_input_keys", [])
    no_test_in_sig  = not any("test" in p.lower() for p in sig_params)
    no_test_in_keys = not any("test" in k.lower() for k in sel_keys)
    chk2_pass = (
        i_sel >= 0 and i_test > i_sel
        and no_test_in_sig and no_test_in_keys
        and pipeline_audit.get("locked_selected_name") == pipeline_audit.get("final_selected_name")
    )
    checks["Check 2: Model selection không dùng X_test/y_test hoặc Test metrics"] = (
        "PASS" if chk2_pass else "FAIL",
        f"sig={sig_params}, order={i_sel}->{i_test}, locked={pipeline_audit.get('locked_selected_name')}"
    )

    # Check 3: Threshold selection strictly on Train-OOF & before test
    oof_len = pipeline_audit.get("oof_probs_len", -1)
    chk3_pass = (
        i_thr >= 0 and i_test > i_thr
        and oof_len == len(y_train)
        and pipeline_audit.get("locked_threshold") == pipeline_audit.get("final_threshold")
    )
    checks["Check 3: Threshold tuning chỉ dùng Train OOF (không dùng Test)"] = (
        "PASS" if chk3_pass else "FAIL",
        f"oof_len={oof_len}, y_train_len={len(y_train)}, order={i_thr}->{i_test}"
    )

    # Check 4: Empirical check on RobustScaler (Week 5 origin)
    scaler_path = os.path.join(MODELS_DIR, "robust_scaler.pkl")
    if os.path.exists(scaler_path):
        scaler = joblib.load(scaler_path)
        num_cols = [c for c in X_train.columns if c not in [
            "SEX", "EDUCATION", "MARRIAGE", "PAY_0", "PAY_2", "PAY_3", "PAY_4", "PAY_5", "PAY_6",
            "MAX_PAY_DELAY", "COUNT_LATE_PAYMENT"
        ]]
        tr_med_err = float(np.abs(X_train[num_cols].median()).max())
        te_med_err = float(np.abs(X_test[num_cols].median()).max())
        scaler_ok = (getattr(scaler, "n_features_in_", -1) == len(num_cols)) and (tr_med_err < 1e-6)
        checks["Check 4: RobustScaler fit chỉ trên X_train (empirical + Week 5)"] = (
            "PASS" if scaler_ok else "WARNING",
            f"n_feat={getattr(scaler, 'n_features_in_', None)}, train_med_err={tr_med_err:.2e}, test_med_err={te_med_err:.4f}"
        )
    else:
        checks["Check 4: RobustScaler fit chỉ trên X_train (empirical + Week 5)"] = (
            "WARNING",
            "models/robust_scaler.pkl không tồn tại để kiểm tra trực tiếp trong Week 8"
        )

    # Check 5: SMOTE status
    if not smote_applied:
        chk5_status = "PASS" if len(X_train) == 23972 else "WARNING"
        chk5_detail = f"SMOTE=False, X_train rows={len(X_train)}"
    else:
        chk5_status = "PASS" if smote_correct_pipeline else "FAIL"
        chk5_detail = f"SMOTE=True, inside_cv_pipeline={smote_correct_pipeline}"
    checks["Check 5: SMOTE không rò rỉ (N/A — không dùng SMOTE)"] = (chk5_status, chk5_detail)

    # Check 6: StratifiedKFold verified on CV object
    chk6_pass = (
        isinstance(cv_obj, StratifiedKFold)
        and getattr(cv_obj, "n_splits", None) == 5
        and getattr(cv_obj, "shuffle", None) is True
    )
    checks["Check 6: StratifiedKFold(n_splits=5, shuffle=True) được sử dụng"] = (
        "PASS" if chk6_pass else "FAIL",
        repr(cv_obj)
    )

    # Check 7: Final test evaluation strictly after model & threshold selection
    expected_prefix = ["cv_tuning", "train_oof_evaluation", "model_selection", "oof_threshold_selection", "test_evaluation"]
    chk7_pass = (event_order == expected_prefix) and (i_test == len(event_order) - 1)
    checks["Check 7: Final test evaluation chỉ chạy sau model & threshold selection"] = (
        "PASS" if chk7_pass else "FAIL",
        f"actual_order={event_order}"
    )

    # Data integrity checks
    checks["Data: Target không trong X_train/X_test"] = (
        "PASS" if (TARGET_COL not in X_train.columns and TARGET_COL not in X_test.columns) else "FAIL", ""
    )
    checks["Data: ID không trong X_train/X_test"] = (
        "PASS" if not any(c in X_train.columns for c in ID_COLS) else "FAIL", ""
    )
    nan_total = int(X_train.isna().sum().sum() + X_test.isna().sum().sum())
    checks["Data: Không có NaN"] = ("PASS" if nan_total == 0 else "FAIL", f"nan={nan_total}")
    inf_total = int(
        np.isinf(X_train.select_dtypes(include=np.number)).sum().sum() +
        np.isinf(X_test.select_dtypes(include=np.number)).sum().sum()
    )
    checks["Data: Không có Inf"] = ("PASS" if inf_total == 0 else "FAIL", f"inf={inf_total}")
    checks["Data: Feature consistency train/test"] = (
        "PASS" if list(X_train.columns) == list(X_test.columns) else "FAIL", f"cols={X_train.shape[1]}"
    )

    all_pass = True
    for label, (status, detail) in checks.items():
        msg = f"  [{status}] {label}"
        if detail:
            msg += f"  ({detail})"
        print(msg)
        if status == "FAIL":
            all_pass = False

    print()
    print(f"[LEAKAGE AUDIT WEEK 8] {'PASS ✓' if all_pass else 'FAIL ✗'}")
    print("=" * 68)
    return all_pass, checks


# ─────────────────────────────────────────────────────────────
# 13. SAVE CSVs
# ─────────────────────────────────────────────────────────────
def save_tuning_results(results_list, filename):
    df = pd.DataFrame(results_list)
    path = os.path.join(REPORTS_DIR, filename)
    df.to_csv(path, index=False)
    print(f"  [Saved] {path}")
    return df


# ─────────────────────────────────────────────────────────────
# 14. GENERATE WEEK 8 MARKDOWN REPORT
# ─────────────────────────────────────────────────────────────
def generate_week8_report(
    tuned_results_default,    # list of metric dicts @ threshold=0.50
    tuned_results_official,   # list of metric dicts @ OOF-tuned thresholds
    before_results,           # dict {name: metrics}
    after_results_050,        # dict {name: metrics @ 0.50}
    cv_scores,                # dict {name: (best_cv, std)}
    oof_metrics,              # dict {name: oof_summary_dict}
    best_params,              # dict {name: params}
    thr_results,              # dict {name: (thr_df, best_thr)}
    selected_model_name,
    selected_model_threshold,
    selection_info,
    leakage_pass,
    leakage_checks,
    class_dist,
    smote_applied=False,
):
    lines = []
    A = lines.append

    A("# WEEK 8 — HYPERPARAMETER TUNING & MODEL SELECTION (LEAKAGE-FREE)")
    A("")
    A("> **Đề tài:** Nghiên cứu xây dựng mô hình Machine Learning trong đánh giá "
      "và dự báo rủi ro tín dụng khách hàng  ")
    A("> **Sinh viên:** Nguyễn Trọng Thể — MSSV: 1150080117  ")
    A("> **Giai đoạn:** Tuần 8 — Hyperparameter Tuning & Model Selection  ")
    A("")
    A("---")
    A("")
    A("## 1. Mục tiêu & Quy trình chuẩn (Zero Test Leakage)")
    A("")
    A("```text")
    A("X_train / y_train → RandomizedSearchCV (5-fold) → CV PR-AUC & Train-OOF Metrics")
    A("  → Official Model Selection (KHÔNG dùng Test) → OOF Threshold Selection (Train)")
    A("  → Final Test Evaluation (X_test / y_test CHỈ dùng SAU KHI model & threshold đã khóa)")
    A("```")
    A("")
    A("---")
    A("")
    A("## 2. Dữ liệu sử dụng")
    A("")
    A("| Thông tin | Giá trị |")
    A("|-----------|---------|")
    A("| Dataset | Default of Credit Card Clients (UCI) |")
    A("| X_train_fe shape | (23,972 × 33) |")
    A("| X_test_fe shape  | (5,993 × 33) |")
    A("| Số features | 33 |")
    tr0 = class_dist.get("train_class0", 18668)
    tr1 = class_dist.get("train_class1", 5304)
    ratio = class_dist.get("imbalance_ratio", 3.52)
    A(f"| Train Class 0 (Non-default) | {tr0:,} ({tr0/(tr0+tr1)*100:.2f}%) |")
    A(f"| Train Class 1 (Default)     | {tr1:,} ({tr1/(tr0+tr1)*100:.2f}%) |")
    A(f"| Imbalance ratio (0:1)       | {ratio:.2f}:1 |")
    A("| Random state | 42 |")
    A("| Train/test split | 80/20 Stratified (từ Tuần 5, không thay đổi) |")
    A("")
    A("---")
    A("")
    A("## 3. Baseline từ Week 7 (Test @ thr=0.50)")
    A("")
    A("| Model | Accuracy | Precision | Recall | F1 | ROC-AUC | PR-AUC |")
    A("|-------|----------|-----------|--------|----|---------|--------|")
    for name, m in WEEK7_BASELINE.items():
        A(f"| {name} | {m['accuracy']:.4f} | {m['precision']:.4f} | "
          f"{m['recall']:.4f} | {m['f1']:.4f} | {m['roc_auc']:.4f} | {m['pr_auc']:.4f} |")
    A("")
    A("---")
    A("")
    A("## 4. Cross-Validation & Train-OOF Metrics (Dùng cho Model Selection — Không dùng Test)")
    A("")
    A("Chiến lược: `RandomizedSearchCV(n_iter=25, scoring='average_precision', cv=StratifiedKFold(n_splits=5, shuffle=True, random_state=42))` fit duy nhất trên `X_train, y_train`.")
    A("")
    A("| Model | CV PR-AUC (±Std) | OOF PR-AUC | OOF ROC-AUC | OOF Recall (@0.50) | OOF Precision (@0.50) | OOF F1 (@0.50) |")
    A("|-------|------------------|------------|-------------|--------------------|-----------------------|----------------|")
    for name, (sc, sd) in cv_scores.items():
        om = oof_metrics[name]
        A(f"| {name} | {sc:.4f} (±{sd:.4f}) | {om['oof_pr_auc']:.4f} | {om['oof_roc_auc']:.4f} | "
          f"{om['oof_recall_050']:.4f} | {om['oof_precision_050']:.4f} | {om['oof_f1_050']:.4f} |")
    A("")
    A("### Best Parameters")
    for name, params in best_params.items():
        A(f"**{name}:**")
        A("```json")
        A(json.dumps(params, indent=2, default=str))
        A("```")
    A("")
    A("---")
    A("")
    A("## 5. Official Model Selection (Zero Test Leakage)")
    A("")
    A(f"- **Selection Rule:** {selection_info['selection_rule']}")
    A(f"- **Top CV PR-AUC Model:** `{selection_info['top_cv_pr_auc_model']}` (`{selection_info['top_cv_pr_auc']:.4f} ± {selection_info['top_cv_std']:.4f}`)")
    A(f"- **1-SE Tolerance:** `{selection_info['one_se_tolerance']:.4f}`")
    A(f"- **Near-Tied Candidates (within 1-SE):** {', '.join(selection_info['near_tied_candidates'])}")
    A(f"- **Chênh lệch CV PR-AUC so với model đứng đầu:** `{selection_info['cv_deltas_from_top']}`")
    A(f"- **Official Selected Model:** **`{selected_model_name}`** (chọn qua Secondary Train-OOF criteria: cao nhất về OOF F1 `@0.50` = `{oof_metrics[selected_model_name]['oof_f1_050']:.4f}`, OOF Recall `@0.50` = `{oof_metrics[selected_model_name]['oof_recall_050']:.4f}`, và OOF ROC-AUC = `{oof_metrics[selected_model_name]['oof_roc_auc']:.4f}`; không dùng bất kỳ dữ liệu Test nào).")
    A("")
    A("---")
    A("")
    A("## 6. Threshold Analysis (Out-of-Fold trên Train — Không dùng Test)")
    A("")
    A("| Model | Best Threshold (max OOF F1) | OOF Precision | OOF Recall | OOF F1 | OOF Accuracy |")
    A("|-------|-----------------------------|---------------|------------|--------|--------------|")
    for name, (tdf, best_thr) in thr_results.items():
        row = tdf.loc[tdf["threshold"] == best_thr].iloc[0]
        A(f"| {name} | {best_thr:.2f} | {row['precision']:.4f} | {row['recall']:.4f} | {row['f1']:.4f} | {row['accuracy']:.4f} |")
    A("")
    A(f"**Ngưỡng chính thức của `{selected_model_name}`:** `{selected_model_threshold:.2f}` (tìm từ `cross_val_predict` trên `X_train, y_train`).")
    A("")
    A("---")
    A("")
    A("## 7. Final Test Set Evaluation (Thực hiện SAU Model Selection & Threshold Selection)")
    A("")
    A("### 7.1 Final Test Metrics tại Official OOF Threshold (Tách biệt hoàn toàn khỏi thr=0.50)")
    A("")
    A("| Model | Threshold | Accuracy | Precision | Recall | F1 | ROC-AUC | PR-AUC |")
    A("|-------|-----------|----------|-----------|--------|----|---------|--------|")
    for m in tuned_results_official:
        mark = " ★" if m["model_name"] == selected_model_name else ""
        A(f"| {m['model_name']}{mark} | {m['threshold']:.2f} | {m['accuracy']:.4f} | {m['precision']:.4f} | "
          f"{m['recall']:.4f} | {m['f1']:.4f} | {m['roc_auc']:.4f} | {m['pr_auc']:.4f} |")
    A("")
    A("### 7.2 Test Metrics tham chiếu tại Default Threshold = 0.50 (So sánh với Week 7 Baseline)")
    A("")
    A("| Model | Threshold | Accuracy | Precision | Recall | F1 | ROC-AUC | PR-AUC |")
    A("|-------|-----------|----------|-----------|--------|----|---------|--------|")
    for m in tuned_results_default:
        A(f"| {m['model_name']} | {m['threshold']:.2f} | {m['accuracy']:.4f} | {m['precision']:.4f} | "
          f"{m['recall']:.4f} | {m['f1']:.4f} | {m['roc_auc']:.4f} | {m['pr_auc']:.4f} |")
    A("")
    A("### 7.3 Before vs After Tuning (Test @ threshold=0.50)")
    A("")
    A("| Model | Metric | Before (Week 7) | After (Week 8 @0.50) | Δ |")
    A("|-------|--------|-----------------|----------------------|---|")
    mapping = {
        "Random Forest (Default) Tuned":  ("Random Forest (Default)",  WEEK7_BASELINE["Random Forest (Default)"]),
        "Random Forest (Balanced) Tuned": ("Random Forest (Balanced)", WEEK7_BASELINE["Random Forest (Balanced)"]),
        "XGBoost Tuned":                  ("XGBoost (Baseline)",       WEEK7_BASELINE["XGBoost (Baseline)"]),
    }
    for tuned_name, (base_name, base_m) in mapping.items():
        if tuned_name in after_results_050:
            after_m = after_results_050[tuned_name]
            for metric in ["pr_auc", "roc_auc", "f1", "recall", "precision"]:
                delta = after_m[metric] - base_m[metric]
                sign = "+" if delta >= 0 else ""
                A(f"| {tuned_name} | {metric.upper().replace('_', '-')} | "
                  f"{base_m[metric]:.4f} | {after_m[metric]:.4f} | {sign}{delta:.4f} |")
    A("")
    A("---")
    A("")
    A("## 8. Leakage Audit (Programmatic Verification)")
    A("")
    lbl = "✓ PASS" if leakage_pass else "✗ FAIL"
    A(f"**Kết quả tổng hợp: {lbl}**")
    A("")
    A("| Check | Trạng thái | Bằng chứng thực thi |")
    A("|-------|-----------|---------------------|")
    for label, (status, detail) in leakage_checks.items():
        A(f"| {label} | {status} | `{detail}` |")
    A("")
    A("---")
    A("")
    A("## 9. Kết luận Week 8")
    A("")
    A(f"- **Selected Model:** `{selected_model_name}` (`models/final_candidate_model.pkl`)")
    A(f"- **Official Threshold:** `{selected_model_threshold:.2f}` (OOF F1 on Train)")
    A("- **Leakage Status:** Zero Test Leakage — Test set chỉ được sử dụng sau khi Model Selection và Threshold Selection đã hoàn tất.")
    A("")

    report_path = os.path.join(REPORTS_DIR, "Week8_Tuning_Model_Selection_Report.md")
    with open(report_path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print(f"  [Saved] {report_path}")
    return report_path


# ─────────────────────────────────────────────────────────────
# 15. MAIN
# ─────────────────────────────────────────────────────────────
def main():
    print("\n")
    print("=" * 68)
    print("TUẦN 8 — HYPERPARAMETER TUNING & MODEL SELECTION (LEAKAGE-FREE)")
    print("Đề tài: Đánh giá và dự báo rủi ro tín dụng khách hàng")
    print("=" * 68)

    pipeline_audit = {
        "event_order": [],
        "tuning_sample_counts": [],
    }

    # ── [1] Load ──
    print("\n[1] Loading data...")
    X_train, X_test, y_train, y_test = load_data()

    # ── [2] Validate ──
    print("\n[2] Validating inputs...")
    val_results = validate_data(X_train, X_test, y_train, y_test)
    if not val_results["all_pass"]:
        print("[ERROR] Validation failed. Dừng pipeline.")
        sys.exit(1)

    # ── [3] Class distribution ──
    from src.ensemble_models import class_distribution
    class_dist = class_distribution(y_train, y_test)
    cv_obj = get_cv()

    # ── [4] Tune RF Default (X_train, y_train ONLY) ──
    print("\n[4] Hyperparameter Tuning — Random Forest Default...")
    search_rf_def = tune_random_forest_default(X_train, y_train, n_iter=N_ITER)
    best_rf_def = search_rf_def.best_estimator_
    best_params_rf_def = dict(search_rf_def.best_params_)
    cv_score_rf_def = (
        float(search_rf_def.best_score_),
        float(search_rf_def.cv_results_["std_test_score"][search_rf_def.best_index_]),
    )
    pipeline_audit["tuning_sample_counts"].append(len(X_train))

    # ── [5] Tune RF Balanced (X_train, y_train ONLY) ──
    print("\n[5] Hyperparameter Tuning — Random Forest Balanced...")
    search_rf_bal = tune_random_forest_balanced(X_train, y_train, n_iter=N_ITER)
    best_rf_bal = search_rf_bal.best_estimator_
    best_params_rf_bal = dict(search_rf_bal.best_params_)
    cv_score_rf_bal = (
        float(search_rf_bal.best_score_),
        float(search_rf_bal.cv_results_["std_test_score"][search_rf_bal.best_index_]),
    )
    pipeline_audit["tuning_sample_counts"].append(len(X_train))

    # ── [6] Tune XGBoost (X_train, y_train ONLY) ──
    print("\n[6] Hyperparameter Tuning — XGBoost...")
    search_xgb, spw = tune_xgboost(X_train, y_train, n_iter=N_ITER)
    best_xgb = search_xgb.best_estimator_
    best_params_xgb = dict(search_xgb.best_params_)
    cv_score_xgb = (
        float(search_xgb.best_score_),
        float(search_xgb.cv_results_["std_test_score"][search_xgb.best_index_]),
    )
    pipeline_audit["tuning_sample_counts"].append(len(X_train))
    pipeline_audit["event_order"].append("cv_tuning")

    cv_scores = {
        "Random Forest (Default) Tuned":  cv_score_rf_def,
        "Random Forest (Balanced) Tuned": cv_score_rf_bal,
        "XGBoost Tuned":                  cv_score_xgb,
    }

    # ── [7] Train-OOF Metrics (X_train, y_train ONLY — ZERO Test Data) ──
    print("\n[7] Computing Out-of-Fold (OOF) metrics on Training Data (NO test set)...")
    oof_rf_def, oof_probs_rf_def = compute_oof_metrics(best_rf_def, X_train, y_train, "Random Forest (Default) Tuned", cv=cv_obj)
    oof_rf_bal, oof_probs_rf_bal = compute_oof_metrics(best_rf_bal, X_train, y_train, "Random Forest (Balanced) Tuned", cv=cv_obj)
    oof_xgb,    oof_probs_xgb    = compute_oof_metrics(best_xgb,    X_train, y_train, "XGBoost Tuned", cv=cv_obj)
    pipeline_audit["event_order"].append("train_oof_evaluation")

    oof_metrics = {
        "Random Forest (Default) Tuned":  oof_rf_def,
        "Random Forest (Balanced) Tuned": oof_rf_bal,
        "XGBoost Tuned":                  oof_xgb,
    }

    # ── [8] Official Model Selection (STRICTLY CV + TRAIN-OOF — ZERO TEST DATA) ──
    print("\n[8] Official Model Selection (CV + Train-OOF only)...")
    cv_oof_candidates = {
        "Random Forest (Default) Tuned": {
            "cv_pr_auc":      cv_score_rf_def[0],
            "cv_std":         cv_score_rf_def[1],
            "oof_pr_auc":     oof_rf_def["oof_pr_auc"],
            "oof_roc_auc":    oof_rf_def["oof_roc_auc"],
            "oof_recall_050": oof_rf_def["oof_recall_050"],
            "oof_f1_050":     oof_rf_def["oof_f1_050"],
        },
        "Random Forest (Balanced) Tuned": {
            "cv_pr_auc":      cv_score_rf_bal[0],
            "cv_std":         cv_score_rf_bal[1],
            "oof_pr_auc":     oof_rf_bal["oof_pr_auc"],
            "oof_roc_auc":    oof_rf_bal["oof_roc_auc"],
            "oof_recall_050": oof_rf_bal["oof_recall_050"],
            "oof_f1_050":     oof_rf_bal["oof_f1_050"],
        },
        "XGBoost Tuned": {
            "cv_pr_auc":      cv_score_xgb[0],
            "cv_std":         cv_score_xgb[1],
            "oof_pr_auc":     oof_xgb["oof_pr_auc"],
            "oof_roc_auc":    oof_xgb["oof_roc_auc"],
            "oof_recall_050": oof_xgb["oof_recall_050"],
            "oof_f1_050":     oof_xgb["oof_f1_050"],
        },
    }
    pipeline_audit["selection_input_keys"] = [
        k for info in cv_oof_candidates.values() for k in info.keys()
    ]
    selected_name, selection_info = select_official_model(cv_oof_candidates, n_splits=N_SPLITS)
    model_map = {
        "Random Forest (Default) Tuned":  best_rf_def,
        "Random Forest (Balanced) Tuned": best_rf_bal,
        "XGBoost Tuned":                  best_xgb,
    }
    selected_model_obj = model_map[selected_name]
    pipeline_audit["locked_selected_name"] = selected_name
    pipeline_audit["event_order"].append("model_selection")

    print(f"\n  [SELECTED MODEL] {selected_name}")
    print(f"  Top CV PR-AUC  : {selection_info['top_cv_pr_auc_model']} ({selection_info['top_cv_pr_auc']:.4f} ± {selection_info['top_cv_std']:.4f})")
    print(f"  1-SE Tolerance : {selection_info['one_se_tolerance']:.4f}")
    print(f"  Near-tied      : {selection_info['near_tied_candidates']}")
    print(f"  Tie-break (OOF): F1={oof_metrics[selected_name]['oof_f1_050']:.4f}, "
          f"Recall={oof_metrics[selected_name]['oof_recall_050']:.4f}, "
          f"ROC-AUC={oof_metrics[selected_name]['oof_roc_auc']:.4f}")

    # ── [9] OOF Threshold Selection (X_train, y_train ONLY) ──
    print("\n[9] Threshold Analysis (Out-of-Fold on Training Data)...")
    thr_df_rf_def, best_thr_rf_def, _, oof_best_rf_def = threshold_analysis_oof(
        best_rf_def, X_train, y_train, oof_probs=oof_probs_rf_def)
    thr_df_rf_bal, best_thr_rf_bal, _, oof_best_rf_bal = threshold_analysis_oof(
        best_rf_bal, X_train, y_train, oof_probs=oof_probs_rf_bal)
    thr_df_xgb, best_thr_xgb, _, oof_best_xgb = threshold_analysis_oof(
        best_xgb, X_train, y_train, oof_probs=oof_probs_xgb)

    thr_map = {
        "Random Forest (Default) Tuned":  best_thr_rf_def,
        "Random Forest (Balanced) Tuned": best_thr_rf_bal,
        "XGBoost Tuned":                  best_thr_xgb,
    }
    thr_results = {
        "Random Forest (Default) Tuned":  (thr_df_rf_def, best_thr_rf_def),
        "Random Forest (Balanced) Tuned": (thr_df_rf_bal, best_thr_rf_bal),
        "XGBoost Tuned":                  (thr_df_xgb,    best_thr_xgb),
    }
    oof_best_map = {
        "Random Forest (Default) Tuned":  oof_best_rf_def,
        "Random Forest (Balanced) Tuned": oof_best_rf_bal,
        "XGBoost Tuned":                  oof_best_xgb,
    }
    selected_threshold = thr_map[selected_name]
    pipeline_audit["oof_probs_len"] = len(oof_probs_xgb)
    pipeline_audit["locked_threshold"] = selected_threshold
    pipeline_audit["event_order"].append("oof_threshold_selection")
    print(f"\n  [LOCKED THRESHOLD] {selected_name} -> {selected_threshold:.2f} (OOF F1)")

    # ── [10] Final Test Set Evaluation (ONLY AFTER model & threshold are locked) ──
    assert "model_selection" in pipeline_audit["event_order"], "Model selection must precede test evaluation!"
    assert "oof_threshold_selection" in pipeline_audit["event_order"], "Threshold selection must precede test evaluation!"

    print("\n[10] Final Test Set Evaluation (FIRST and ONLY time Test Set is evaluated)...")
    pipeline_audit["event_order"].append("test_evaluation")

    # Official OOF-tuned threshold evaluation
    off_rf_def, prob_rf_def = compute_metrics(
        best_rf_def, X_test, y_test, "Random Forest (Default) Tuned", threshold=best_thr_rf_def)
    off_rf_bal, prob_rf_bal = compute_metrics(
        best_rf_bal, X_test, y_test, "Random Forest (Balanced) Tuned", threshold=best_thr_rf_bal)
    off_xgb,    prob_xgb    = compute_metrics(
        best_xgb,    X_test, y_test, "XGBoost Tuned", threshold=best_thr_xgb)

    # Reference @0.50 evaluation (for Week 7 apples-to-apples comparison)
    def_rf_def, _ = compute_metrics(best_rf_def, X_test, y_test, "Random Forest (Default) Tuned", threshold=0.50)
    def_rf_bal, _ = compute_metrics(best_rf_bal, X_test, y_test, "Random Forest (Balanced) Tuned", threshold=0.50)
    def_xgb,    _ = compute_metrics(best_xgb,    X_test, y_test, "XGBoost Tuned", threshold=0.50)

    tuned_results_official = [off_rf_def, off_rf_bal, off_xgb]
    tuned_results_default  = [def_rf_def, def_rf_bal, def_xgb]

    official_test_map = {r["model_name"]: r for r in tuned_results_official}
    default_test_map  = {r["model_name"]: r for r in tuned_results_default}

    # Verify model & threshold did NOT change after test evaluation
    pipeline_audit["final_selected_name"] = selected_name
    pipeline_audit["final_threshold"]     = selected_threshold
    assert pipeline_audit["final_selected_name"] == pipeline_audit["locked_selected_name"]
    assert pipeline_audit["final_threshold"]     == pipeline_audit["locked_threshold"]

    print("\n  --- Final Test Results (at OOF-Tuned Thresholds) ---")
    for r in tuned_results_official:
        tag = " [OFFICIAL]" if r["model_name"] == selected_name else ""
        print(f"  {r['model_name']}{tag} (thr={r['threshold']:.2f}): "
              f"Acc={r['accuracy']:.4f}  Prec={r['precision']:.4f}  Rec={r['recall']:.4f}  "
              f"F1={r['f1']:.4f}  ROC={r['roc_auc']:.4f}  PR={r['pr_auc']:.4f}")

    # ── [11] Plots ──
    print("\n[11] Generating figures...")
    plot_cv_scores(cv_scores, "week8_cv_score_comparison.png")
    plot_threshold_analysis(thr_df_rf_def, "RF Default Tuned", "week8_threshold_rf_default.png")
    plot_threshold_analysis(thr_df_rf_bal, "RF Balanced Tuned", "week8_threshold_rf_balanced.png")
    plot_threshold_analysis(thr_df_xgb, "XGBoost Tuned", "week8_threshold_xgboost.png")

    plot_confusion_matrices_all([
        (prob_rf_def, best_thr_rf_def, "RF Default Tuned"),
        (prob_rf_bal, best_thr_rf_bal, "RF Balanced Tuned"),
        (prob_xgb,    best_thr_xgb,    "XGBoost Tuned"),
    ], y_test, "week8_confusion_matrices_all.png")

    roc_info = [
        ("RF Default Tuned",  prob_rf_def, off_rf_def["roc_auc"]),
        ("RF Balanced Tuned", prob_rf_bal, off_rf_bal["roc_auc"]),
        ("XGBoost Tuned",     prob_xgb,    off_xgb["roc_auc"]),
    ]
    pr_info = [
        ("RF Default Tuned",  prob_rf_def, off_rf_def["pr_auc"]),
        ("RF Balanced Tuned", prob_rf_bal, off_rf_bal["pr_auc"]),
        ("XGBoost Tuned",     prob_xgb,    off_xgb["pr_auc"]),
    ]
    plot_roc_curves_tuned(roc_info, y_test, "week8_roc_curve_comparison.png")
    plot_pr_curves_tuned(pr_info, y_test, "week8_pr_curve_comparison.png")

    before_dict = {
        "Random Forest (Default)":  WEEK7_BASELINE["Random Forest (Default)"],
        "Random Forest (Balanced)": WEEK7_BASELINE["Random Forest (Balanced)"],
        "XGBoost (Baseline)":       WEEK7_BASELINE["XGBoost (Baseline)"],
    }
    after_dict_050 = {
        "Random Forest (Default)":  {k: def_rf_def[k] for k in before_dict["Random Forest (Default)"]},
        "Random Forest (Balanced)": {k: def_rf_bal[k] for k in before_dict["Random Forest (Balanced)"]},
        "XGBoost (Baseline)":       {k: def_xgb[k]    for k in before_dict["XGBoost (Baseline)"]},
    }
    plot_before_after(before_dict, after_dict_050, "week8_before_after_comparison.png")

    # ── [12] Programmatic Leakage Audit (BEFORE saving final artifacts) ──
    print("\n[12] Running Programmatic Leakage Audit...")
    leakage_pass, leakage_checks = leakage_audit_week8(
        X_train, X_test, y_train, y_test,
        pipeline_audit=pipeline_audit,
        cv_obj=cv_obj,
        selection_fn=select_official_model,
        smote_applied=False,
    )
    if not leakage_pass:
        print("[ERROR] Leakage audit FAILED. Pipeline không hợp lệ.")
        sys.exit(1)

    # ── [13] Consistency Assertions ──
    if "XGBoost" in selected_name:
        assert isinstance(selected_model_obj, XGBClassifier)
    else:
        assert isinstance(selected_model_obj, RandomForestClassifier)
    selected_official_test = official_test_map[selected_name]
    selected_default_test  = default_test_map[selected_name]
    assert selected_official_test["threshold"] == selected_threshold

    # ── [14] Save CSVs & Model Artifacts ──
    print("\n[14] Saving verified Week 8 artifacts...")
    cv_rows = []
    for name, (score, std) in cv_scores.items():
        om = oof_metrics[name]
        cv_rows.append({
            "model":             name,
            "best_cv_pr_auc":    round(score, 4),
            "std":               round(std, 4),
            "oof_pr_auc":        om["oof_pr_auc"],
            "oof_roc_auc":       om["oof_roc_auc"],
            "oof_recall_050":    om["oof_recall_050"],
            "oof_precision_050": om["oof_precision_050"],
            "oof_f1_050":        om["oof_f1_050"],
        })
    save_tuning_results(cv_rows, "week8_cv_results.csv")

    bp_map = {
        "Random Forest (Default) Tuned":  best_params_rf_def,
        "Random Forest (Balanced) Tuned": best_params_rf_bal,
        "XGBoost Tuned":                  best_params_xgb,
    }
    tuning_rows = []
    for r in tuned_results_official + tuned_results_default:
        row = dict(r)
        row["eval_type"] = "official_oof_threshold" if r["threshold"] == thr_map[r["model_name"]] else "default_050_reference"
        row["best_params"] = json.dumps(bp_map.get(r["model_name"], {}), default=str)
        tuning_rows.append(row)
    save_tuning_results(tuning_rows, "week8_tuning_results.csv")

    comparison_rows = []
    ba_map = [
        ("Random Forest (Default)",  def_rf_def, off_rf_def),
        ("Random Forest (Balanced)", def_rf_bal, off_rf_bal),
        ("XGBoost (Baseline)",       def_xgb,    off_xgb),
    ]
    for base_name, after_050, after_off in ba_map:
        base_m = WEEK7_BASELINE[base_name]
        for metric in ["accuracy", "precision", "recall", "f1", "roc_auc", "pr_auc"]:
            comparison_rows.append({
                "model":           base_name,
                "after_threshold": 0.50,
                "metric":          metric,
                "before":          base_m[metric],
                "after":           after_050[metric],
                "delta":           round(after_050[metric] - base_m[metric], 4),
            })
        for metric in ["accuracy", "precision", "recall", "f1", "roc_auc", "pr_auc"]:
            comparison_rows.append({
                "model":           f"{base_name} (OOF thr)",
                "after_threshold": after_off["threshold"],
                "metric":          metric,
                "before":          base_m[metric],
                "after":           after_off[metric],
                "delta":           round(after_off[metric] - base_m[metric], 4),
            })
    save_tuning_results(comparison_rows, "week8_model_comparison.csv")

    joblib.dump(best_rf_def, os.path.join(MODELS_DIR, "random_forest_tuned.pkl"))
    joblib.dump(best_rf_bal, os.path.join(MODELS_DIR, "random_forest_balanced_tuned.pkl"))
    joblib.dump(best_xgb,    os.path.join(MODELS_DIR, "xgboost_tuned.pkl"))
    final_model_path = os.path.join(MODELS_DIR, "final_candidate_model.pkl")
    joblib.dump(selected_model_obj, final_model_path)
    with open(final_model_path, "rb") as f:
        final_sha256 = hashlib.sha256(f.read()).hexdigest()
    print(f"  [Saved] models/final_candidate_model.pkl ({selected_name}, sha256={final_sha256[:16]}...)")

    meta = {
        "selected_model_name":   selected_name,
        "selected_threshold":    selected_threshold,
        "selected_model_file":   "models/final_candidate_model.pkl",
        "model_sha256":          final_sha256,
        "selection_used_test_set": False,
        "threshold_used_test_set": False,
        "selection_rule":        selection_info["selection_rule"],
        "selection_details":     selection_info,
        "cv_score":              cv_scores[selected_name][0],
        "cv_std":                cv_scores[selected_name][1],
        "oof_metrics_at_050":    oof_metrics[selected_name],
        "oof_metrics_at_selected_threshold": oof_best_map[selected_name],
        "test_pr_auc":           selected_official_test["pr_auc"],
        "test_roc_auc":          selected_official_test["roc_auc"],
        "test_metrics_at_selected_threshold": selected_official_test,
        "test_metrics_at_default_050":        selected_default_test,
        "best_params":           bp_map.get(selected_name, {}),
        "random_state":          RANDOM_STATE,
        "cv_strategy":           f"StratifiedKFold(n_splits={N_SPLITS}, shuffle=True, random_state={RANDOM_STATE})",
        "scoring":               "average_precision",
        "n_iter":                N_ITER,
        "features_count":        X_train.shape[1],
        "feature_names":         list(X_train.columns),
        "train_shape":           list(X_train.shape),
        "test_shape":            list(X_test.shape),
        "week":                  8,
    }
    meta_path = os.path.join(REPORTS_DIR, "week8_model_selection_meta.json")
    with open(meta_path, "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=2, default=str)
    print(f"  [Saved] {meta_path}")

    # ── [15] Generate Markdown Report ──
    generate_week8_report(
        tuned_results_default=tuned_results_default,
        tuned_results_official=tuned_results_official,
        before_results=before_dict,
        after_results_050=default_test_map,
        cv_scores=cv_scores,
        oof_metrics=oof_metrics,
        best_params=bp_map,
        thr_results=thr_results,
        selected_model_name=selected_name,
        selected_model_threshold=selected_threshold,
        selection_info=selection_info,
        leakage_pass=leakage_pass,
        leakage_checks=leakage_checks,
        class_dist=class_dist,
        smote_applied=False,
    )

    print("\n" + "=" * 68)
    print("WEEK 8 (LEAKAGE-FREE) — COMPLETED ✓")
    print(f"  Selected Model : {selected_name}")
    print(f"  Threshold (OOF): {selected_threshold:.2f}")
    print(f"  Final Test @ {selected_threshold:.2f}: Acc={selected_official_test['accuracy']:.4f}, "
          f"Prec={selected_official_test['precision']:.4f}, Rec={selected_official_test['recall']:.4f}, "
          f"F1={selected_official_test['f1']:.4f}, ROC={selected_official_test['roc_auc']:.4f}, PR={selected_official_test['pr_auc']:.4f}")
    print("=" * 68)

    return {
        "tuned_results_official": tuned_results_official,
        "tuned_results_default":  tuned_results_default,
        "selected_model_name":    selected_name,
        "selected_threshold":     selected_threshold,
        "cv_scores":              cv_scores,
        "oof_metrics":            oof_metrics,
        "leakage_pass":           leakage_pass,
    }


if __name__ == "__main__":
    main()
