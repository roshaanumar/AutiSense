import firebase_admin
from firebase_admin import credentials, firestore
from pathlib import Path
import os

BASE_DIR = Path(__file__).resolve().parent

CREDENTIALS_PATH = Path(
    os.getenv(
        "FIREBASE_SERVICE_ACCOUNT_PATH",
        BASE_DIR / "firebase-service-account.json"
    )
)

cred = credentials.Certificate(str(CREDENTIALS_PATH))

firebase_admin.initialize_app(cred)

db = firestore.client()