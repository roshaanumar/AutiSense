from fastapi import APIRouter, HTTPException, Depends
from pydantic import BaseModel, Field
from typing import Optional

from firebase_config import db
from firebase_auth import verify_firebase_token

router = APIRouter(
    prefix="/children",
    tags=["Child Profiles"]
)


class ChildProfile(BaseModel):
    name: str = Field(min_length=1)
    age_months: int = Field(ge=12, le=60)
    developmental_history: Optional[str] = None


def get_parent_children_collection(parent_uid: str):
    return (
        db.collection("parents")
        .document(parent_uid)
        .collection("children")
    )


@router.post("/")
def create_child(
    profile: ChildProfile,
    current_user: dict = Depends(verify_firebase_token)
):
    parent_uid = current_user["uid"]
    children_collection = get_parent_children_collection(parent_uid)

    child_data = profile.model_dump()

    doc_ref = children_collection.document()
    doc_ref.set(child_data)

    return {
        "message": "Child profile created successfully",
        "child": {
            "id": doc_ref.id,
            **child_data
        }
    }


@router.get("/")
def get_children(
    current_user: dict = Depends(verify_firebase_token)
):
    parent_uid = current_user["uid"]
    children_collection = get_parent_children_collection(parent_uid)

    children = []

    for doc in children_collection.stream():
        child = doc.to_dict()
        child["id"] = doc.id
        children.append(child)

    return {"children": children}


@router.get("/{child_id}")
def get_child(
    child_id: str,
    current_user: dict = Depends(verify_firebase_token)
):
    parent_uid = current_user["uid"]
    doc_ref = get_parent_children_collection(parent_uid).document(child_id)

    doc = doc_ref.get()

    if not doc.exists:
        raise HTTPException(
            status_code=404,
            detail="Child profile not found"
        )

    return {
        "id": doc.id,
        **doc.to_dict()
    }


@router.put("/{child_id}")
def update_child(
    child_id: str,
    profile: ChildProfile,
    current_user: dict = Depends(verify_firebase_token)
):
    parent_uid = current_user["uid"]
    doc_ref = get_parent_children_collection(parent_uid).document(child_id)

    if not doc_ref.get().exists:
        raise HTTPException(
            status_code=404,
            detail="Child profile not found"
        )

    child_data = profile.model_dump()
    doc_ref.update(child_data)

    return {
        "message": "Child profile updated successfully",
        "child": {
            "id": child_id,
            **child_data
        }
    }


@router.delete("/{child_id}")
def delete_child(
    child_id: str,
    current_user: dict = Depends(verify_firebase_token)
):
    parent_uid = current_user["uid"]
    doc_ref = get_parent_children_collection(parent_uid).document(child_id)

    doc = doc_ref.get()

    if not doc.exists:
        raise HTTPException(
            status_code=404,
            detail="Child profile not found"
        )

    deleted_child = {
        "id": doc.id,
        **doc.to_dict()
    }

    for sub in ("questionnaires", "screenings"):
        for item in doc_ref.collection(sub).stream():
            item.reference.delete()

    doc_ref.delete()

    return {
        "message": "Child profile deleted successfully",
        "child": deleted_child
    }