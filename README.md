# AutiSense

**AI-Powered Autism Early Detection & Monitoring Application**

AutiSense is a Final Year Project (FYP) focused on developing an AI-powered application to support early autism screening and developmental monitoring in children.

**Team Members:** Roshaan Umar, Amna Tajamal, Muhammad Rafey Rana

## Project Architecture

AutiSense follows a mobile application and backend architecture.

- **Frontend:** Flutter (Android mobile application)
- **Backend:** FastAPI (Python)
- **Machine Learning:** Scikit-learn, Random Forest
- **Database:** Firebase Cloud Firestore
- **Authentication:** Firebase Authentication and Firebase Admin SDK
- **Backend Hosting:** Render

### System Workflow

1. Parents access the application and authenticate using Firebase Authentication.
2. The application communicates with the FastAPI backend.
3. The backend verifies Firebase ID tokens.
4. Child profiles, questionnaire submissions and screening results are stored in Cloud Firestore.
5. The machine learning model processes the questionnaire answers and returns a screening result.

**Important:** AutiSense provides screening assistance, not a medical diagnosis.

## Implemented Features

### Backend and Machine Learning

- FastAPI backend setup and deployment.
- Random Forest screening model, trained on the public toddler screening dataset.
- Data preprocessing, model evaluation, and a saved model pipeline with its threshold and metrics.
- Firebase Admin SDK integration and Firebase ID token verification.
- Firestore integration.
- Parent-specific child profile management:
  - Create child profile.
  - Retrieve all child profiles.
  - Retrieve a specific child profile.
  - Update child profile.
  - Delete child profile, including its questionnaire and screening records.
- Questionnaire APIs:
  - Submit the ten questionnaire answers for a child.
  - Retrieve the submission history for a child.
  - Run a screening from the latest submission.
  - Retrieve a summary of flagged items by group.

### Frontend

- Flutter application structure.
- Firebase integration.
- Login and registration screens.
- Child profile screens: list, add, and edit.
- Frontend-to-backend communication.

## Live Backend Deployment

- **Backend API:** https://autisense-api-roshaan.onrender.com
- **API Documentation (Swagger):** https://autisense-api-roshaan.onrender.com/docs

The backend is hosted on Render's free tier. The service may spin down after inactivity, so the first request can take additional time to respond.

## Project Structure

```text
AutiSense/
│
├── backend/
│   ├── data/                       Public toddler screening dataset (CSV)
│   ├── model/                      Saved model, threshold, metrics and charts
│   ├── routers/
│   │   ├── children.py             Child profile endpoints
│   │   └── questionnaires.py       Questionnaire, screening and summary endpoints
│   ├── firebase_auth.py            Firebase ID token verification
│   ├── firebase_config.py          Firebase Admin SDK setup
│   ├── main.py                     FastAPI app and general endpoints
│   ├── model_service.py            Loads the saved model and returns predictions
│   ├── train_model.py              Trains and saves the screening model
│   ├── requirements.txt
│   └── .gitignore
│
├── frontend/                       Flutter application
│
└── README.md
```

Additional files may be added as development continues.

## Local Development Setup

### Prerequisites

Install the following:

- Git
- Python 3.11 or later
- Flutter SDK
- Android Studio or another supported Android development environment
- Firebase project access

### 1. Clone the Repository

```bash
git clone https://github.com/roshaanumar/AutiSense.git
cd AutiSense
```

### 2. Create a Feature Branch

Do not commit directly to `main`.

```bash
git checkout -b yourname/feature-name
```

### 3. Backend Setup

Navigate to the backend directory:

```powershell
cd backend
```

Create a virtual environment:

```powershell
python -m venv .venv
```

Activate it:

```powershell
.venv\Scripts\Activate.ps1
```

Install dependencies:

```powershell
pip install -r requirements.txt
```

Start the FastAPI development server:

```powershell
uvicorn main:app --reload
```

The local backend will be available at:

```text
http://127.0.0.1:8000
```

Swagger API documentation:

```text
http://127.0.0.1:8000/docs
```

### 4. Firebase Backend Configuration

The backend uses Firebase Admin SDK to authenticate requests and access Firestore.

For local development:

1. Obtain Firebase service account credentials from the Firebase project administrator.
2. Save the file in the backend directory as `firebase-service-account.json`. The backend finds it there by default.
3. If you store the file somewhere else, set the environment variable to its path:

```powershell
$env:FIREBASE_SERVICE_ACCOUNT_PATH="C:\path\to\firebase-service-account.json"
```

4. Never commit service account credentials to GitHub.

For Render deployment, configure the Firebase service account as a Secret File and set the environment variable to its mounted path:

```text
FIREBASE_SERVICE_ACCOUNT_PATH=/etc/secrets/firebase-service-account.json
```

### 5. Frontend Setup

Navigate to the frontend directory:

```powershell
cd frontend
```

Install Flutter dependencies:

```powershell
flutter pub get
```

Check the Flutter environment:

```powershell
flutter doctor
```

Run the application on an available Android emulator or connected Android device:

```powershell
flutter run
```

## API Endpoints

### General

| Method | Endpoint | Description |
|---|---|---|
| GET | `/` | Backend welcome message |
| GET | `/model-info` | Machine learning model information |

### Child Profiles

All child-profile endpoints require a valid Firebase ID token.

| Method | Endpoint | Description |
|---|---|---|
| POST | `/children/` | Create a child profile |
| GET | `/children/` | Retrieve all child profiles |
| GET | `/children/{child_id}` | Retrieve a specific child |
| PUT | `/children/{child_id}` | Update a child profile |
| DELETE | `/children/{child_id}` | Delete a child profile and its questionnaire and screening records |

### Questionnaires and Screening

All endpoints require a valid Firebase ID token.

| Method | Endpoint | Description |
|---|---|---|
| POST | `/children/{child_id}/responses` | Submit the ten questionnaire answers (A to E) |
| GET | `/children/{child_id}/responses` | Retrieve the child's questionnaire submissions |
| POST | `/children/{child_id}/screen` | Run a screening from the latest submission (child must be 12 to 36 months old) |
| GET | `/children/{child_id}/summary` | Count flagged items for each summary group |

Authentication header:

```text
Authorization: Bearer <FIREBASE_ID_TOKEN>
```

Child profiles are stored under the authenticated parent's Firestore collection.

```text
parents/
    parent_uid/
        children/
            child_id/
                questionnaires/
                screenings/
```

## Git Workflow

The `main` branch is the shared stable branch.

Follow this workflow when contributing:

1. Pull the latest changes from `main`.
2. Create a separate feature branch.
3. Implement and test your changes.
4. Commit your changes.
5. Push your branch to GitHub.
6. Create a Pull Request targeting `main`.
7. Review and merge the Pull Request.

Example:

```bash
git checkout main
git pull origin main
git checkout -b yourname/feature-name

git add .
git commit -m "Describe your changes"
git push -u origin yourname/feature-name
```

## Security Notes

- Never commit Firebase service account JSON files.
- Never commit passwords, private keys, or authentication tokens.
- Keep local virtual environments and generated build files out of Git.
- Backend endpoints use Firebase ID token verification.
- Child profile and questionnaire operations are scoped to the authenticated parent's UID.
- Review Firestore security rules before using real user data.
- Screening predictions must not be presented as medical diagnoses.

## Project Status

AutiSense is under active development as a Final Year Project.

The backend includes the FastAPI API, the Random Forest screening model, Firebase authentication, Firestore integration, child profile management, and the questionnaire, screening and summary endpoints.

On `main`, the frontend includes the login, registration and child profile screens. The questionnaire screen, the results screen and Emotion Mirror are in progress on separate branches and will be merged after review.

---

**Repository:** https://github.com/roshaanumar/AutiSense
