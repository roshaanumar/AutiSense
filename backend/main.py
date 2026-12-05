from pathlib import Path
import json
import joblib
import pandas as pd
from routers.children import router as children_router
from routers.questionnaires import router as questionnaires_router
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

app = FastAPI(
    title="AutiSense API",
    description="AI-powered autism screening prototype",
    version="1.0.0"
)
app.include_router(children_router)
app.include_router(questionnaires_router)

# Load trained model and threshold
BASE_DIR = Path(__file__).resolve().parent
MODEL_DIR = BASE_DIR / "model"

model = joblib.load(MODEL_DIR / "autisense_rf_pipeline.joblib")

with open(MODEL_DIR / "screening_threshold.json", "r") as file:
    threshold_data = json.load(file)

threshold = threshold_data["threshold"]


class ScreeningRequest(BaseModel):
    Age_Mons: int = Field(ge=12, le=36)

    A1: int = Field(ge=0, le=1)
    A2: int = Field(ge=0, le=1)
    A3: int = Field(ge=0, le=1)
    A4: int = Field(ge=0, le=1)
    A5: int = Field(ge=0, le=1)
    A6: int = Field(ge=0, le=1)
    A7: int = Field(ge=0, le=1)
    A8: int = Field(ge=0, le=1)
    A9: int = Field(ge=0, le=1)
    A10: int = Field(ge=0, le=1)

    Sex: str
    Ethnicity: str
    Jaundice: str
    Family_mem_with_ASD: str
    Who_completed_the_test: str


@app.get("/")
def home():
    return {"message": "Welcome to AutiSense API"}


@app.get("/model-info")
def model_info():
    return {
        "model": "Random Forest",
        "threshold": threshold,
        "screening_note": "This is a screening aid, not a medical diagnosis."
    }


@app.post("/screen")
def screen_child(request: ScreeningRequest):
    try:
        input_data = request.model_dump()

        input_data["Who completed the test"] = input_data.pop(
            "Who_completed_the_test"
        )

        # Normalize categorical values
        categorical_columns = [
            "Sex",
            "Ethnicity",
            "Jaundice",
            "Family_mem_with_ASD",
            "Who completed the test"
        ]

        for column in categorical_columns:
            input_data[column] = input_data[column].strip().lower()

        # Convert input into a DataFrame
        input_df = pd.DataFrame([input_data])

        # Generate prediction probability
        prediction_probability = model.predict_proba(
            input_df
        )[0][1]

        prediction = int(prediction_probability >= threshold)

        return {
            "prediction": (
                "Positive screening result"
                if prediction == 1
                else "Negative screening result"
            ),
            "prediction_value": prediction,
            "probability": round(float(prediction_probability), 4),
            "threshold": threshold,
            "screening_note": (
                "This is a screening aid, not a medical diagnosis."
            )
        }

    except Exception as error:
        raise HTTPException(
            status_code=500,
            detail=f"Screening failed: {str(error)}"
        )
