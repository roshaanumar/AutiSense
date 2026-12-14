"""Demonstrates the AutiSense screening model on sample inputs.

The profiles below are invented for demonstration. They are not patients
and no real child's data is used. Each result is an experimental
classification from the prototype model. It is not a medical diagnosis.

Run from the backend folder:
    python demo_sample_screening.py

The script prints the results and saves them to model/sample_classifications.md.
"""

from pathlib import Path
import sys

BASE_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(BASE_DIR))

from model_service import predict_screening, threshold  # noqa: E402

# Answers are binary (0 or 1) for items A1 to A10, as the model expects.
SAMPLES = [
    {
        "name": "Sample 1",
        "age_months": 12,
        "answers": {f"A{i}": 0 for i in range(1, 11)},
    },
    {
        "name": "Sample 2",
        "age_months": 18,
        "answers": {f"A{i}": 1 for i in range(1, 11)},
    },
    {
        "name": "Sample 3",
        "age_months": 24,
        "answers": {"A1": 1, "A2": 0, "A3": 1, "A4": 0, "A5": 1,
                    "A6": 0, "A7": 1, "A8": 0, "A9": 1, "A10": 0},
    },
    {
        "name": "Sample 4",
        "age_months": 30,
        "answers": {"A1": 0, "A2": 0, "A3": 0, "A4": 0, "A5": 0,
                    "A6": 0, "A7": 1, "A8": 1, "A9": 0, "A10": 0},
    },
    {
        "name": "Sample 5",
        "age_months": 36,
        "answers": {"A1": 1, "A2": 1, "A3": 1, "A4": 1, "A5": 0,
                    "A6": 0, "A7": 1, "A8": 0, "A9": 0, "A10": 1},
    },
]

DISCLAIMER = (
    "This is an experimental screening classification from a prototype model. "
    "It is not a medical diagnosis. Concerns about a child's development "
    "should be discussed with a qualified health professional."
)


def main():
    rows = []
    for sample in SAMPLES:
        result = predict_screening(sample["age_months"], sample["answers"])
        rows.append((
            sample["name"],
            sample["age_months"],
            result["probability"],
            result["prediction"],
        ))

    lines = [
        "# AutiSense sample screening classifications",
        "",
        "Invented sample profiles, used only to demonstrate the prototype model.",
        "",
        f"Decision threshold: {threshold:.4f} (a probability at or above this is a positive screening result).",
        "",
        "| Sample | Age (months) | Probability of positive screen | Experimental classification |",
        "|---|---|---|---|",
    ]
    for name, age, prob, pred in rows:
        lines.append(f"| {name} | {age} | {prob:.4f} | {pred} |")
    lines += ["", f"**Important:** {DISCLAIMER}", ""]

    text = "\n".join(lines)
    print(text)

    out_path = BASE_DIR / "model" / "sample_classifications.md"
    out_path.write_text(text, encoding="utf-8")
    print(f"Saved to {out_path}")


if __name__ == "__main__":
    main()
