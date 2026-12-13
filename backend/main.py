from fastapi import FastAPI
from routers.children import router as children_router
from routers.questionnaires import router as questionnaires_router


app = FastAPI(
    title="AutiSense API",
    description="AI-powered autism screening prototype",
    version="1.0.0"
)

app.include_router(children_router)
app.include_router(questionnaires_router)


@app.get("/")
def home():
    return {"message": "Welcome to AutiSense API"}


@app.get("/model-info")
def model_info():
    return {
        "model": "Random Forest",
        "threshold": 0.6733333333333333,
        "screening_note": "This is a screening aid, not a medical diagnosis."
    }