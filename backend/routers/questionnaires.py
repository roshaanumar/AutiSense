
from datetime import datetime, timezone
from typing import List, Literal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field, field_validator

from firebase_config import db
from firebase_auth import verify_firebase_token
from model_service import predict_screening


router = APIRouter(
    prefix="/questionnaires",
    tags=["Questionnaires"]
)


class QuestionnaireAnswer(BaseModel):
    question_id: str = Field(pattern=r"^Q(10|[1-9])$")
    answer: Literal["A", "B", "C", "D", "E"]


class QuestionnaireSubmission(BaseModel):
    child_id: str = Field(min_length=1)
    age_months: int = Field(ge=18, le=24)
    questionnaire_version: str = "1.0.0"
    responses: List[QuestionnaireAnswer] = Field(
        min_length=10,
        max_length=10
    )
    @field_validator("responses")
    @classmethod
    def validate_question_ids(cls, responses):
        expected_ids = {f"Q{i}" for i in range(1, 11)}
        received_ids = [response.question_id for response in responses]

        if set(received_ids) != expected_ids or len(received_ids) != 10:
            raise ValueError(
                "Each question from Q1 to Q10 must be answered exactly once."
            )

        return responses

def convert_responses_to_model_inputs(responses):
    answer_map = {
        response["question_id"]: response["answer"]
        for response in responses
    }

    model_answers = {}

    for i in range(1, 10):
        answer = answer_map[f"Q{i}"]
        model_answers[f"A{i}"] = (
            0 if answer in ["A", "B"] else 1
        )

    q10_answer = answer_map["Q10"]
    model_answers["A10"] = (
        1 if q10_answer in ["A", "B", "C"] else 0
    )

    return model_answers

def get_parent_children_collection(parent_uid: str):
    return (
        db.collection("parents")
        .document(parent_uid)
        .collection("children")
    )

@router.post("/submit")
def submit_questionnaire(
    submission: QuestionnaireSubmission,
    current_user: dict = Depends(verify_firebase_token)
):
    parent_uid = current_user["uid"]

    child_ref = get_parent_children_collection(
        parent_uid
    ).document(submission.child_id)

    child_doc = child_ref.get()

    if not child_doc.exists:
        raise HTTPException(
            status_code=404,
            detail="Child profile not found"
        )

    child_data = child_doc.to_dict()

    if child_data.get("age_months") != submission.age_months:
        raise HTTPException(
            status_code=400,
            detail="Submitted age does not match the child's saved profile"
        )

    question_ids = [
        response.question_id
        for response in submission.responses
    ]

    expected_ids = {f"Q{i}" for i in range(1, 11)}

    if len(set(question_ids)) != 10 or set(question_ids) != expected_ids:
        raise HTTPException(
            status_code=400,
            detail="Exactly one answer is required for each question Q1-Q10"
        )

    submission_data = {
        "child_id": submission.child_id,
        "age_months": submission.age_months,
        "questionnaire_version": submission.questionnaire_version,
        "responses": [
            response.model_dump()
            for response in submission.responses
        ],
        "submitted_at": datetime.now(timezone.utc).isoformat(),
        "status": "responses_saved_pending_scoring"
    }

    questionnaire_ref = child_ref.collection(
        "questionnaires"
    ).document()

    questionnaire_ref.set(submission_data)

    return {
        "message": "Questionnaire responses saved successfully",
        "submission_id": questionnaire_ref.id,
        **submission_data
    }


@router.post("/{child_id}/{submission_id}/predict")
def predict_questionnaire(
    child_id: str,
    submission_id: str,
    current_user: dict = Depends(verify_firebase_token)
):
    parent_uid = current_user["uid"]

    child_ref = get_parent_children_collection(
        parent_uid
    ).document(child_id)

    child_doc = child_ref.get()

    if not child_doc.exists:
        raise HTTPException(
            status_code=404,
            detail="Child profile not found"
        )

    questionnaire_ref = child_ref.collection(
        "questionnaires"
    ).document(submission_id)

    questionnaire_doc = questionnaire_ref.get()

    if not questionnaire_doc.exists:
        raise HTTPException(
            status_code=404,
            detail="Questionnaire submission not found"
        )

    questionnaire_data = questionnaire_doc.to_dict()

    if questionnaire_data.get("status") == "scored":
        return {
            "message": "Prediction already exists",
            "submission_id": submission_id,
            "result": questionnaire_data.get("prediction")
        }

    age_months = questionnaire_data["age_months"]

    if not 18 <= age_months <= 24:
        raise HTTPException(
            status_code=400,
            detail="Questionnaire is only supported for ages 18-24 months"
        )

    responses = questionnaire_data["responses"]

    model_answers = convert_responses_to_model_inputs(
        responses
    )

    try:
        prediction_result = predict_screening(
            age_months,
            model_answers
        )
    except Exception:
        raise HTTPException(
            status_code=500,
            detail="Unable to generate screening result"
        )

    scored_at = datetime.now(timezone.utc).isoformat()

    questionnaire_ref.update({
        "model_inputs": model_answers,
        "prediction": prediction_result,
        "scored_at": scored_at,
        "status": "scored"
    })

    return {
        "message": "Screening prediction generated successfully",
        "submission_id": submission_id,
        "result": prediction_result,
        "scored_at": scored_at
    }


@router.get("/{child_id}")
def get_questionnaires(
    child_id: str,
    current_user: dict = Depends(verify_firebase_token)
):
    parent_uid = current_user["uid"]

    child_ref = get_parent_children_collection(
        parent_uid
    ).document(child_id)

    if not child_ref.get().exists:
        raise HTTPException(
            status_code=404,
            detail="Child profile not found"
        )

    submissions = []

    for doc in child_ref.collection("questionnaires").stream():
        submissions.append({
            "submission_id": doc.id,
            **doc.to_dict()
        })

    return {"submissions": submissions}
