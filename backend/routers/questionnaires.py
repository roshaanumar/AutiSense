
from datetime import datetime, timezone
from typing import List, Literal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field, field_validator

from firebase_config import db
from firebase_auth import verify_firebase_token
from model_service import predict_screening


router = APIRouter(
    prefix="/children",
    tags=["Questionnaires"]
)


class QuestionnaireAnswer(BaseModel):
    question_id: str = Field(pattern=r"^Q(10|[1-9])$")
    answer: Literal["A", "B", "C", "D", "E"]


class QuestionnaireSubmission(BaseModel):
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

def get_latest_submission(child_ref):
    submissions = list(child_ref.collection("questionnaires").stream())

    if not submissions:
        raise HTTPException(
            status_code=404,
            detail="No questionnaire responses saved for this child"
        )

    # shortcut: compares ISO timestamp strings, not parsed dates; fine while only this code writes them in UTC
    return max(submissions, key=lambda doc: doc.to_dict()["submitted_at"])


# Draft grouping, to be agreed with Rafey before release
SUMMARY_GROUPS = {
    "communication": ["A3", "A8", "A9"],
    "social_interaction": ["A1", "A2", "A4", "A5", "A6", "A7"],
    "behaviour": ["A10"],
}


@router.post("/{child_id}/responses")
def submit_questionnaire(
    child_id: str,
    submission: QuestionnaireSubmission,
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

    submission_data = {
        "child_id": child_id,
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


@router.get("/{child_id}/responses")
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


@router.post("/{child_id}/screen")
def screen_child(
    child_id: str,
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

    age_months = child_doc.to_dict()["age_months"]

    if not 12 <= age_months <= 36:
        raise HTTPException(
            status_code=400,
            detail="Screening is only for children aged 12 to 36 months"
        )

    latest = get_latest_submission(child_ref)

    model_answers = convert_responses_to_model_inputs(
        latest.to_dict()["responses"]
    )

    try:
        result = predict_screening(age_months, model_answers)
    except Exception:
        raise HTTPException(
            status_code=500,
            detail="Unable to generate screening result"
        )

    child_ref.collection("screenings").document().set({
        **result,
        "submission_id": latest.id,
        "model_inputs": model_answers,
        "screened_at": datetime.now(timezone.utc).isoformat()
    })

    return result


@router.get("/{child_id}/summary")
def get_summary(
    child_id: str,
    current_user: dict = Depends(verify_firebase_token)
):
    child_ref = get_parent_children_collection(
        current_user["uid"]
    ).document(child_id)

    if not child_ref.get().exists:
        raise HTTPException(
            status_code=404,
            detail="Child profile not found"
        )

    latest = get_latest_submission(child_ref)

    model_answers = convert_responses_to_model_inputs(
        latest.to_dict()["responses"]
    )

    return {
        "submission_id": latest.id,
        "groups": {
            group: {
                "flagged": sum(model_answers[item] for item in items),
                "total": len(items)
            }
            for group, items in SUMMARY_GROUPS.items()
        }
    }
