
from fastapi import FastAPI
from routers.children import router as children_router
from routers.questionnaires import router as questionnaires_router

from model_service import predict_screening

from pydantic import BaseModel, Field


app = FastAPI(
    title="AutiSense API",
    description="AI-powered autism screening prototype",
    version="1.0.0"
)

app.include_router(children_router)
app.include_router(questionnaires_router)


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


@app.get("/")
def home():
    return {"message": "Welcome to AutiSense API"}


@app.get("/model-info")
def model_info():
    return {
        "model": "Random Forest",
        "threshold": 0.6733333333333333,
        "screening_note": (
            "Experimental dataset-based screening aid, "
            "not a medical diagnosis."
        )
    }


@app.post("/screen")
def screen_child(request: ScreeningRequest):
    answers = {
        f"A{i}": getattr(request, f"A{i}")
        for i in range(1, 11)
    }

    return predict_screening(
        request.Age_Mons,
        answers
    )
