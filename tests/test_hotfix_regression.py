"""Regression checks for the locked Week 5 scaler and Week 8 model."""

import tempfile
import unittest
from pathlib import Path
from unittest.mock import MagicMock, Mock, patch

import joblib
import numpy as np
import pandas as pd
from scipy.special import expit
from sklearn.preprocessing import RobustScaler

from src import prediction
from src.feature_engineering import engineer_features, load_fe_raw_split
from test_api_and_consistency import NORMAL_CUSTOMER, client


class HotfixRegressionTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.model = prediction.load_model()
        cls.scaler = prediction.load_scaler()
        cls.train, cls.test, _, _ = load_fe_raw_split(prediction.RAW_DATA_PATH)
        cls.processed = prediction.PROJECT_ROOT / "data" / "processed"

    def archived(self, split):
        return pd.read_csv(self.processed / f"X_{split}_fe.csv", float_precision="round_trip")

    def test_reconstruction_and_preprocessing_parity(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "scaler.pkl"
            prediction.build_and_save_scaler(path)
            with patch.object(prediction, "SCALER_PATH", path):
                rebuilt = prediction.load_scaler()
        np.testing.assert_array_equal(rebuilt.center_, self.scaler.center_)
        np.testing.assert_array_equal(rebuilt.scale_, self.scaler.scale_)
        self.assertEqual(prediction.FEATURE_ORDER, self.model.get_booster().feature_names)
        self.assertEqual(list(self.scaler.feature_names_in_), prediction.NUM_COLS)
        for split, raw in (("train", self.train), ("test", self.test)):
            engineered = engineer_features(raw)[prediction.FEATURE_ORDER]
            engineered[prediction.NUM_COLS] = rebuilt.transform(engineered[prediction.NUM_COLS])
            actual = engineered.astype("float64").reset_index(drop=True)
            pd.testing.assert_frame_equal(actual, self.archived(split), check_exact=True)

    def test_runtime_rejects_missing_invalid_and_refitted_artifacts(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "scaler.pkl"
            with patch.object(prediction, "SCALER_PATH", path):
                with self.assertRaisesRegex(FileNotFoundError, "Missing verified RobustScaler"):
                    prediction.load_scaler()
                self.assertFalse(path.exists())
                path.write_bytes(b"invalid")
                with self.assertRaisesRegex(RuntimeError, "Invalid RobustScaler"):
                    prediction.load_scaler()
                joblib.dump(RobustScaler().fit(self.archived("train")[prediction.NUM_COLS]), path)
                with self.assertRaisesRegex(RuntimeError, "differ from the verified model preprocessing"):
                    prediction.load_scaler()

    def test_single_and_batch_match_archived_probabilities_and_labels(self):
        indices = [0, 1, 10, 1753, len(self.test) - 1]
        offline = self.archived("test").iloc[indices]
        rows = [
            prediction.predict_single_customer(raw, self.model, self.scaler)
            for raw in self.test.iloc[indices].to_dict("records")
        ]
        vectors = pd.concat([row["feature_vector"] for row in rows], ignore_index=True)
        pd.testing.assert_frame_equal(
            vectors.astype("float64"), offline.reset_index(drop=True), check_exact=True,
        )
        expected = self.model.predict_proba(offline)[:, 1].astype("float64")
        np.testing.assert_array_equal(expected, self.model.predict_proba(vectors)[:, 1])
        np.testing.assert_array_equal(expected, [row["probability"] for row in rows])
        np.testing.assert_array_equal(
            expected >= 0.60, [row["prediction_label"] == "Default" for row in rows]
        )

    def test_threshold_is_inclusive(self):
        fixed_model = Mock()
        for probability, label in ((np.nextafter(0.60, 0.0), "Non-Default"), (0.60, "Default")):
            fixed_model.predict_proba.return_value = np.array([[1 - probability, probability]])
            result = prediction.predict_single_customer(NORMAL_CUSTOMER, fixed_model, self.scaler)
            self.assertEqual(result["prediction_label"], label)

    def test_shap_sums_to_margin_and_reconstructs_probability(self):
        result = prediction.predict_single_customer(self.test.iloc[0].to_dict(), self.model, self.scaler)
        vector = result["feature_vector"]
        values, base, names = prediction.compute_shap_single(self.model, vector)
        self.assertEqual(names, prediction.FEATURE_ORDER)
        self.assertEqual(values.shape, (33,))
        margin = self.model.predict(vector, output_margin=True)[0]
        # TreeExplainer and XGBoost sum single-precision tree contributions in different orders.
        np.testing.assert_allclose(base + values.sum(dtype="float64"), margin, atol=2e-6, rtol=0)
        np.testing.assert_allclose(expit(base + values.sum(dtype="float64")), result["probability"],
                                   atol=2e-6, rtol=0)

    def test_fastapi_persists_the_corrected_prediction(self):
        expected = prediction.predict_single_customer(NORMAL_CUSTOMER, self.model, self.scaler)
        connection = MagicMock()
        cursor = connection.cursor.return_value.__enter__.return_value
        cursor.fetchone.return_value = (42,)
        with patch("src.database.get_db_connection", return_value=connection):
            response = client.post("/api/v1/predictions", json=NORMAL_CUSTOMER)
        self.assertEqual(response.status_code, 200)
        data = response.json()
        self.assertEqual(data["prediction_probability"], round(expected["probability"], 4))
        self.assertEqual(data["prediction_label"], expected["prediction_label"])
        self.assertEqual(data["risk_level"], expected["risk_level"])
        self.assertEqual(data["threshold"], 0.60)
        self.assertTrue(data["persisted"])
        self.assertEqual(data["record_id"], 42)
        self.assertEqual(len(data["top_risk_factors"]), 5)
        sql, parameters = cursor.execute.call_args.args
        self.assertIn("INSERT INTO credit_app.customer_predictions", sql)
        self.assertEqual(parameters["default_probability"], data["prediction_probability"])
        self.assertEqual(parameters["prediction_label"], data["prediction_label"])
        self.assertEqual(parameters["threshold"], 0.60)
        connection.commit.assert_called_once()
        connection.close.assert_called_once()

    def test_streamlit_form_matches_fastapi_and_offers_official_metrics(self):
        from streamlit.testing.v1 import AppTest

        expected = prediction.predict_single_customer(NORMAL_CUSTOMER, self.model, self.scaler)
        with patch("src.database.get_db_connection", side_effect=OSError("QA database offline")):
            api = client.post("/api/v1/predictions", json=NORMAL_CUSTOMER)
            app = AppTest.from_file(str(prediction.PROJECT_ROOT / "app.py"), default_timeout=30).run()
            app.selectbox[0].select(2)
            for key, value in NORMAL_CUSTOMER.items():
                if key.startswith("BILL_AMT"):
                    app.number_input(key=f"bill_{key}").set_value(int(value))
                elif key.startswith("PAY_AMT"):
                    app.number_input(key=f"payamt_{key}").set_value(int(value))
            submit = next(button for button in app.button if "Dự báo Rủi ro Tín dụng" in button.label)
            submit.click().run()

        self.assertEqual(api.status_code, 200)
        self.assertFalse(api.json()["persisted"])
        self.assertEqual(api.json()["prediction_probability"], round(expected["probability"], 4))
        self.assertEqual(len(app.exception), 0)
        probability = next(metric for metric in app.metric if metric.label == "Xác suất Vỡ nợ (Default)")
        self.assertEqual(probability.value, f'{expected["probability"] * 100:.1f}%')
        self.assertTrue(any(expected["prediction_label"] in str(item.value) for item in app.markdown))
        official = prediction.load_model_meta()["test_metrics_at_selected_threshold"]
        self.assertEqual(app.sidebar.dataframe[0].value["Value"].tolist(),
                         [official[k] for k in ("accuracy", "precision", "recall", "f1", "roc_auc", "pr_auc")])

