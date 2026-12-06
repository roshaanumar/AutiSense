
from pathlib import Path
import json

import joblib
import pandas as pd


BASE_DIR = Path(__file__).resolve().parent
MODEL_DIR = BASE_DIR / "model"

FEATURE_COLUMNS = [
    "Age_Mons",
    "A1", "A2", "A3", "A4", "A5",
    "A6", "A7", "A8", "A9", "A10"
]

model = joblib.load(
    MODEL_DIR / "autisense_rf_pipeline.joblib"
)

with open(MODEL_DIR / "screening_threshold.json", "r") as file:
    threshold_data = json.load(file)

threshold = threshold_data["threshold"]


def predict_screening(age_months: int, answers: dict):
    model_input = {
        "Age_Mons": age_months,
        **answers
    }

    input_df = pd.DataFrame(
        [model_input],
        columns=FEATURE_COLUMNS
    )

    probability = float(model.predict_proba(input_df)[0][1])
    prediction = int(probability >= threshold)

    return {
        "prediction": (
            "Positive screening result"
            if prediction == 1
            else "Negative screening result"
        ),
        "prediction_value": prediction,
        "probability": round(probability, 4),
        "threshold": threshold,
        "screening_note": (
            "Experimental dataset-based screening aid, "
            "not a medical diagnosis."
        )
    }
