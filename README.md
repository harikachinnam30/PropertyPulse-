# PropertyPulse – AI-Powered Real Estate Marketplace

**Graduate Final Project | Mobile Application Development**  
Georgia State University – Department of Computer Science  
**Developer:** Harika Chinnam  
**Semester:** Fall 2026  
**Team:** Individual Project

## 1. Project Overview

PropertyPulse is an intelligent real estate marketplace developed using Flutter, Firebase and machine learning. The application connects property buyers and sellers through a centralized platform that supports property discovery, listing management, personalized recommendations, direct messaging and appointment scheduling.

The application incorporates an explainable property recommendation algorithm and a locally executed Random Forest model for historical property valuation research.

## 2. Core Features

### Buyer Features

- Email and password authentication
- Google Sign-In integration
- Property browsing and advanced filtering
- Search by location, property type and price
- Property details and image galleries
- Persistent favorites
- Side-by-side comparison of up to three properties
- Property recommendations with similarity scores
- Historical AI property valuation
- Direct communication with sellers
- Property viewing appointments
- Appointment cancellation

### Seller Features

- Seller account registration
- Property listing creation
- Property editing and publishing
- Draft and archived listing management
- Property image URL management
- Communication with prospective buyers
- Viewing appointment management

## 3. Technology Stack

| Component | Technology |
|---|---|
| Frontend | Flutter, Dart |
| Authentication | Firebase Authentication |
| Database | Cloud Firestore |
| Notifications | Firebase Cloud Messaging integration |
| Analytics | Firebase Analytics integration |
| Error Monitoring | Firebase Crashlytics integration |
| Feature Management | Firebase Remote Config |
| Machine Learning | Python, Scikit-learn |
| Data Processing | Pandas, NumPy |
| Visualization | Matplotlib |
| Version Control | Git, GitHub |
| Testing | Flutter Test |
| Continuous Integration | GitHub Actions |

## 4. System Architecture

The application follows a layered architecture that separates presentation, business logic, data access and machine learning inference.

```text
Flutter User Interface
          |
          v
Feature Screens and Widgets
          |
          v
Services and Repositories
     |             |
     v             v
Firebase       Local AI Engine
     |             |
     v             v
Firestore      Recommendation
Authentication Random Forest
Messaging      Model JSON
```

This separation improves maintainability, modularity and testability.

## 5. AI Property Recommendation System

PropertyPulse implements an explainable content-based recommendation algorithm that evaluates similarities between properties.

### Feature Weights

| Feature | Weight |
|---|---:|
| Location | 25% |
| Property type | 25% |
| Price similarity | 15% |
| Area similarity | 15% |
| Bedroom similarity | 10% |
| Amenity similarity | 10% |

The algorithm generates a normalized similarity score and provides explanations for recommended properties.

The recommendation system excludes unpublished properties, invalid property values and the reference property itself.

### Baseline Evaluation

The recommendation algorithm is compared against a price-only ranking baseline using:

- Precision@3
- Normalized Discounted Cumulative Gain (NDCG@3)

The evaluation uses a controlled synthetic scenario. Its results demonstrate ranking behavior but do not establish real-world recommendation accuracy.

## 6. Machine Learning Property Valuation

The valuation module compares Linear Regression and Random Forest models using historical Ames housing sales data.

### Dataset

- Dataset: Ames Housing, OpenML dataset 42165
- Total records: 1,460
- Training records: 947
- Validation records: 338
- Testing records: 175

### Input Features

- Above-ground living area
- Number of bedrooms
- Number of full bathrooms

### Temporal Data Partition

| Partition | Period |
|---|---|
| Training | 2006–2008 |
| Validation | 2009 |
| Testing | 2010 |

Temporal splitting reduces the risk of training on future sales information.

### Held-Out Test Results

| Metric | Linear Regression | Random Forest |
|---|---:|---:|
| MAE | $36,208.99 | $34,498.66 |
| RMSE | $51,345.87 | $48,205.68 |
| R² | 0.5903 | 0.6389 |
| MAPE | 23.46% | 21.33% |

### Key Findings

- Selected model: Random Forest
- MAE improvement over baseline: 4.72%
- Target prediction interval coverage: 90%
- Observed test coverage: 92.57%
- Prediction interval radius: approximately $85,397

The trained model is exported into JSON format and executed locally within Flutter without requiring an external prediction API.

### Responsible Valuation

The model supports historical Ames, Iowa housing research only. Unsupported locations, out-of-range inputs and requests for current market valuations are rejected.

The model is not intended for professional property appraisal or financial decision-making.

## 7. Firebase Database Design

The application uses the following Firestore collections:

```text
users/
  {userId}/
    favorites/

properties/
  {propertyId}

chats/
  {chatId}/
    messages/

bookings/
  {bookingId}
```

### Security Design

- Authentication-based access control
- Buyer and seller role validation
- Property ownership restrictions
- Private user profiles
- Participant-only messaging access
- Input validation
- Immutable ownership identifiers
- Transaction-based appointment booking
- Deterministic booking identifiers to prevent duplicate slots

## 8. Installation and Setup

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio or VS Code
- Android emulator or physical Android device
- Firebase account
- Python 3 for model training

### Clone Repository

```bash
git clone https://github.com/harikachinnam30/PropertyPulse-.git
cd PropertyPulse-
```

### Install Dependencies

```bash
flutter pub get
```

### Firebase Configuration

Configure Firebase for the appropriate target platform.

```bash
flutterfire configure
```

Enable Firebase Authentication and Cloud Firestore. Configure the required authentication providers and deploy the appropriate Firestore security rules.

Google Sign-In requires platform-specific configuration and signing certificate fingerprints.

### Run Application

```bash
flutter run
```

### Build Release APK

```bash
flutter build apk --release
```

APK output location:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## 9. Machine Learning Reproduction

Create a Python virtual environment.

```powershell
python -m venv ml_env
.\ml_env\Scripts\Activate.ps1
```

Install dependencies.

```bash
pip install pandas numpy scikit-learn matplotlib joblib
```

Download the dataset.

```bash
python -c "from sklearn.datasets import fetch_openml; d=fetch_openml(data_id=42165, as_frame=True); d.frame.to_csv('ml/data/AmesHousing.csv', index=False)"
```

Train and evaluate the model.

```bash
python ml/train_model.py
```

### Generated Artifacts

```text
ml/outputs/evaluation_results.json
ml/outputs/test_predictions.csv
ml/outputs/neighborhood_errors.csv
ml/outputs/monthly_errors.csv
ml/outputs/model_comparison.png
ml/outputs/actual_vs_predicted.png
ml/outputs/neighborhood_errors.png
ml/outputs/interval_coverage.png
ml/outputs/monthly_errors.png
assets/models/valuation_model.json
```

## 10. Testing and Quality Assurance

The automated testing suite covers:

| Test Category | Planned Test Count |
|---|---:|
| Authentication widget tests | 3 |
| Recommendation unit tests | 10 |
| Valuation unit tests | 10 |
| Recommendation baseline evaluation | 1 |
| Total | 24 |

Run static analysis:

```bash
flutter analyze
```

Run automated tests:

```bash
flutter test --reporter expanded
```

Actual execution results should be reviewed in the testing evidence directory.

```text
docs/evidence/
```

Manual security and booking checks include unauthorized access, ownership restrictions, appointment creation, duplicate slot rejection and cancellation.

GitHub Actions is configured to execute static analysis and automated tests. Successful CI execution must be verified through the repository's Actions tab.

## 11. Project Structure

```text
PropertyPulse/
├── lib/
│   ├── core/
│   ├── models/
│   ├── repositories/
│   ├── services/
│   ├── features/
│   └── main.dart
├── assets/
│   └── models/
├── ml/
│   ├── data/
│   ├── outputs/
│   └── train_model.py
├── test/
│   ├── unit/
│   └── widget_test.dart
├── docs/
│   └── evidence/
├── .github/
│   └── workflows/
├── firestore.rules
├── pubspec.yaml
├── AI_Usage_Log.md
└── README.md
```

## 12. Known Limitations

- Historical valuation is limited to Ames housing data.
- Recommendation evaluation uses synthetic relevance labels.
- Firebase Storage and Cloud Functions are not deployed because of billing restrictions.
- Property images currently use external URLs.
- Search filtering is primarily client-side.
- Calendar synchronization, message read receipts and user blocking remain incomplete.
- Notification delivery, Crashlytics reporting and CI execution require end-to-end verification.
- Appointment booking prevents duplicate property slots but does not implement comprehensive seller availability management.

## 13. Future Enhancements

- Current and geographically diverse housing datasets
- Geographic distance-based recommendations
- Secure Firebase Storage image uploads
- Cloud Functions notification triggers
- Notification deep linking
- Calendar synchronization
- Chat read receipts and blocking
- Server-side indexed search and pagination
- Expanded accessibility and security testing
- Improved model calibration and fairness evaluation


## 16. Conclusion

PropertyPulse demonstrates the integration of mobile application development, cloud-based data management and explainable machine learning within a real estate marketplace.

The project combines practical property management workflows with intelligent recommendation and historical valuation capabilities while recognizing the importance of security, transparency, reliability and responsible AI deployment.

---

Developed by Harika Chinnam  
Master of Science in Computer Science  
Georgia State University | Fall 2026