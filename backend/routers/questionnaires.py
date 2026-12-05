
from datetime import datetime, timezone
from typing import List, Literal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from firebase_config import db
from firebase_auth import verify_firebase_token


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
