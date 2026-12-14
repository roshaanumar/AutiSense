# Dataset: Toddler Autism dataset (July 2018)

File: `Toddler Autism dataset July 2018.csv`

This datacard describes the dataset used to train the AutiSense screening model (`backend/train_model.py`). The model is a prototype screening aid. It is not a medical diagnosis.

## Source and licence

- The file is a public toddler autism screening dataset dated July 2018. The repository does not record the original publisher, download link, or licence.
- **Action needed:** the team should add the original source link, citation and licence terms here before the project is submitted.

## Size and collection

- 1,054 records, 18 columns, no missing values.
- Ages: 12 to 36 months (median 30 months).
- Sex: 735 male, 319 female.
- Who completed the questionnaire: family member (1,018), health care professional (29), self (4), others (3).
- Ethnicity: 11 recorded categories. The largest are White European (334), asian (299) and middle eastern (188).

The questionnaire responses are parent- or caregiver-reported. The dataset does not show clinical assessment procedures.

## Columns

| Column | Type | Used by the model | Description |
|---|---|---|---|
| `Case_No` | integer | No | Row identifier. Excluded. |
| `A1` to `A10` | binary (0 or 1) | Yes | Ten screening questionnaire items. |
| `Age_Mons` | integer | Yes | Child's age in months. |
| `Qchat-10-Score` | integer | No | Total score. Excluded because it equals the sum of A1 to A10 in all 1,054 rows, so it adds no information. |
| `Sex` | text (m/f) | No | Not used by the model. |
| `Ethnicity` | text | No | Not used by the model. |
| `Jaundice` | text (yes/no) | No | Not used by the model. |
| `Family_mem_with_ASD` | text (yes/no) | No | Not used by the model. |
| `Who completed the test` | text | No | Not used by the model. |
| `Class/ASD Traits` | text (Yes/No) | Target | Label. Yes = 728 records, No = 326 records. |

Only `Age_Mons` and `A1` to `A10` are used as model inputs. The other columns are kept in the CSV as recorded but are not used for training.

## Target

- `Class/ASD Traits` is converted to 1 (Yes) and 0 (No).
- This label records whether the dataset marks the child as showing ASD traits. It is not a clinical diagnosis, and the repository does not record how it was assigned.

## Preprocessing (from `train_model.py`)

1. Strip spaces from column names. The target column name has a trailing space in the CSV.
2. Remove exact duplicate rows with `drop_duplicates()`. **This removed 0 rows.**
3. Drop `Case_No` and `Qchat-10-Score`.
4. Convert the target to 0 and 1.
5. Keep the 11 model features and convert them to numbers.
6. Split into training, validation and test sets, stratified by the target:
   - 70% training (737 records)
   - 15% validation (158 records)
   - 15% test (159 records)
   - Random state 42.

## Known issues and limitations

- **Near-duplicate rows:** 79 rows have the same values as another row once `Case_No` is ignored. They may be repeated answers from different children, or data-entry duplicates. They are kept, and the train, validation and test splits may therefore contain near-identical records. The team should confirm which it is.
- **Class balance:** about 69% of records are labelled Yes. The model uses balanced class weights to limit the effect.
- **Label source:** the label comes from the dataset, not from a clinical assessment. Model performance describes agreement with this label, not clinical accuracy.
- **Population:** the data comes from a single collection with a mostly family-completed questionnaire. It has not been validated on a different population or in a clinical setting.
- **Small test set:** the test set has 159 records, so the performance estimates are uncertain.

## Model results on the test set

From `backend/model/metrics.json`:

- Accuracy 0.956, precision 1.000, recall 0.936, F1 0.967.
- Confusion matrix (rows = actual, columns = predicted): No: 49 correct, 0 false positives. Yes: 7 missed, 103 correct.

The decision threshold is 0.673. It was chosen on the validation set to reach a recall target of 0.90. The threshold file is `backend/model/screening_threshold.json`.

## Intended use

Screening aid for research and demonstration in the AutiSense prototype. Results are not a medical diagnosis and must not be presented as one.
