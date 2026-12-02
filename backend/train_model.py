
import json
from pathlib import Path

import joblib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

from sklearn.compose import ColumnTransformer
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import (
    accuracy_score,
    confusion_matrix,
    f1_score,
    precision_score,
    recall_score,
)
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder


# --------------------------------------------------
# 1. Paths and configuration
# --------------------------------------------------

BASE_DIR = Path(__file__).resolve().parent
DATA_PATH = BASE_DIR / "data" / "Toddler Autism dataset July 2018.csv"
MODEL_DIR = BASE_DIR / "model"

MODEL_DIR.mkdir(exist_ok=True)

RANDOM_STATE = 42
TARGET_RECALL = 0.90


# --------------------------------------------------
# 2. Load and clean dataset
# --------------------------------------------------

df = pd.read_csv(DATA_PATH, encoding="utf-8-sig")

# Remove unnecessary spaces from column names
df.columns = df.columns.str.strip()

# Remove duplicate records, if any
df = df.drop_duplicates().copy()

# Remove columns that must not be used as predictors
df = df.drop(columns=["Case_No", "Qchat-10-Score"])

target_column = "Class/ASD Traits"

# Convert target labels into binary values
df[target_column] = (
    df[target_column]
    .astype(str)
    .str.strip()
    .str.lower()
    .map({"yes": 1, "no": 0})
)

if df[target_column].isna().any():
    raise ValueError("Unexpected values found in target column.")

X = df.drop(columns=[target_column])
y = df[target_column]

# Separate numerical and categorical features
numeric_features = [
    "Age_Mons",
    "A1", "A2", "A3", "A4", "A5",
    "A6", "A7", "A8", "A9", "A10"
]

categorical_features = [
    "Sex",
    "Ethnicity",
    "Jaundice",
    "Family_mem_with_ASD",
    "Who completed the test"
]

# Ensure all expected features exist
expected_features = numeric_features + categorical_features

missing_features = set(expected_features) - set(X.columns)

if missing_features:
    raise ValueError(f"Missing expected features: {missing_features}")

# Convert categorical features to strings
for column in categorical_features:
    X[column] = X[column].astype(str).str.strip().str.lower()

# Convert numerical feature to numeric
X["Age_Mons"] = pd.to_numeric(X["Age_Mons"], errors="raise")


# --------------------------------------------------
# 3. Stratified train / validation / test split
# --------------------------------------------------

X_train, X_temp, y_train, y_temp = train_test_split(
    X,
    y,
    test_size=0.30,
    random_state=RANDOM_STATE,
    stratify=y,
)

X_validation, X_test, y_validation, y_test = train_test_split(
    X_temp,
    y_temp,
    test_size=0.50,
    random_state=RANDOM_STATE,
    stratify=y_temp,
)

print("\nDATA SPLIT")
print("Training records:", len(X_train))
print("Validation records:", len(X_validation))
print("Testing records:", len(X_test))


# --------------------------------------------------
# 4. Preprocessing
# --------------------------------------------------

preprocessor = ColumnTransformer(
    transformers=[
        ("numeric", "passthrough", numeric_features),
        (
            "categorical",
            OneHotEncoder(handle_unknown="ignore"),
            categorical_features,
        ),
    ]
)


# --------------------------------------------------
# 5. Train Random Forest
# --------------------------------------------------

model = Pipeline(
    steps=[
        ("preprocessor", preprocessor),
        (
            "classifier",
            RandomForestClassifier(
                n_estimators=300,
                random_state=RANDOM_STATE,
                class_weight="balanced",
                n_jobs=-1,
            ),
        ),
    ]
)

print("\nTraining Random Forest model...")

model.fit(X_train, y_train)

print("Training completed.")


# --------------------------------------------------
# 6. Select threshold using validation data
# --------------------------------------------------

validation_probabilities = model.predict_proba(X_validation)[:, 1]

threshold_candidates = np.unique(
    np.concatenate(([0.0], validation_probabilities))
)

threshold_results = []

for threshold in threshold_candidates:
    validation_predictions = (
        validation_probabilities >= threshold
    ).astype(int)

    recall = recall_score(
        y_validation,
        validation_predictions,
        zero_division=0,
    )

    precision = precision_score(
        y_validation,
        validation_predictions,
        zero_division=0,
    )

    threshold_results.append(
        {
            "threshold": float(threshold),
            "recall": float(recall),
            "precision": float(precision),
        }
    )

eligible_thresholds = [
    result
    for result in threshold_results
    if result["recall"] >= TARGET_RECALL
]

if eligible_thresholds:
    selected = max(
        eligible_thresholds,
        key=lambda result: (
            result["precision"],
            result["threshold"],
        ),
    )
    threshold_status = "Target recall achieved on validation data."
else:
    selected = max(
        threshold_results,
        key=lambda result: (
            result["recall"],
            result["precision"],
        ),
    )
    threshold_status = (
        "Target recall could not be achieved on validation data."
    )

selected_threshold = selected["threshold"]

print("\nTHRESHOLD SELECTION")
print("Selected threshold:", selected_threshold)
print("Validation recall:", selected["recall"])
print("Validation precision:", selected["precision"])
print(threshold_status)


# --------------------------------------------------
# 7. Final test evaluation
# --------------------------------------------------

test_probabilities = model.predict_proba(X_test)[:, 1]

test_predictions = (
    test_probabilities >= selected_threshold
).astype(int)

test_accuracy = accuracy_score(y_test, test_predictions)
test_precision = precision_score(
    y_test, test_predictions, zero_division=0
)
test_recall = recall_score(
    y_test, test_predictions, zero_division=0
)
test_f1 = f1_score(
    y_test, test_predictions, zero_division=0
)

test_confusion_matrix = confusion_matrix(
    y_test,
    test_predictions,
    labels=[0, 1],
)

print("\nFINAL TEST RESULTS")
print(f"Accuracy:  {test_accuracy:.4f}")
print(f"Precision: {test_precision:.4f}")
print(f"Recall:    {test_recall:.4f}")
print(f"F1-score:  {test_f1:.4f}")

print("\nConfusion Matrix")
print(test_confusion_matrix)


# --------------------------------------------------
# 8. Save model and threshold
# --------------------------------------------------

model_path = MODEL_DIR / "autisense_rf_pipeline.joblib"

joblib.dump(model, model_path)

threshold_data = {
    "threshold": selected_threshold,
    "target_recall": TARGET_RECALL,
    "validation_recall": selected["recall"],
    "validation_precision": selected["precision"],
    "status": threshold_status,
}

with open(
    MODEL_DIR / "screening_threshold.json",
    "w",
    encoding="utf-8",
) as file:
    json.dump(threshold_data, file, indent=4)


# --------------------------------------------------
# 9. Save evaluation metrics
# --------------------------------------------------

metrics = {
    "dataset_records_after_deduplication": len(df),
    "training_records": len(X_train),
    "validation_records": len(X_validation),
    "testing_records": len(X_test),
    "model": "Random Forest",
    "random_state": RANDOM_STATE,
    "selected_threshold": selected_threshold,
    "test_accuracy": test_accuracy,
    "test_precision": test_precision,
    "test_recall": test_recall,
    "test_f1_score": test_f1,
    "test_confusion_matrix": test_confusion_matrix.tolist(),
    "excluded_columns": ["Case_No", "Qchat-10-Score"],
    "target_column": target_column,
    "note": (
        "Screening aid only. Results are not a medical diagnosis."
    ),
}

with open(
    MODEL_DIR / "metrics.json",
    "w",
    encoding="utf-8",
) as file:
    json.dump(metrics, file, indent=4)


# --------------------------------------------------
# 10. Feature importance chart
# --------------------------------------------------

fitted_preprocessor = model.named_steps["preprocessor"]
classifier = model.named_steps["classifier"]

feature_names = fitted_preprocessor.get_feature_names_out()
importances = classifier.feature_importances_

importance_df = pd.DataFrame(
    {
        "Feature": feature_names,
        "Importance": importances,
    }
).sort_values(
    by="Importance",
    ascending=False,
).head(15)

plt.figure(figsize=(10, 7))

plt.barh(
    importance_df["Feature"],
    importance_df["Importance"],
)

plt.gca().invert_yaxis()
plt.xlabel("Feature Importance")
plt.title("AutiSense Random Forest - Top 15 Features")
plt.tight_layout()

plt.savefig(
    MODEL_DIR / "feature_importance.png",
    dpi=300,
)

plt.close()


# --------------------------------------------------
# 11. Confusion matrix chart
# --------------------------------------------------

plt.figure(figsize=(6, 5))

plt.imshow(test_confusion_matrix)

plt.title("AutiSense - Test Confusion Matrix")
plt.xlabel("Predicted Label")
plt.ylabel("Actual Label")

plt.xticks([0, 1], ["No", "Yes"])
plt.yticks([0, 1], ["No", "Yes"])

for row in range(2):
    for column in range(2):
        plt.text(
            column,
            row,
            str(test_confusion_matrix[row, column]),
            ha="center",
            va="center",
        )

plt.tight_layout()

plt.savefig(
    MODEL_DIR / "confusion_matrix.png",
    dpi=300,
)

plt.close()


# --------------------------------------------------
# 12. Completion summary
# --------------------------------------------------

print("\nAll files saved successfully.")

print("Model:", model_path)
print("Threshold:", MODEL_DIR / "screening_threshold.json")
print("Metrics:", MODEL_DIR / "metrics.json")
print("Feature importance:", MODEL_DIR / "feature_importance.png")
print("Confusion matrix:", MODEL_DIR / "confusion_matrix.png")

print("\nIMPORTANT:")
print("This model is a screening aid, not a medical diagnosis.")
