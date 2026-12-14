
import json
from pathlib import Path

import numpy as np
import pandas as pd
import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt

from sklearn.ensemble import RandomForestRegressor
from sklearn.linear_model import LinearRegression
from sklearn.metrics import (
    mean_absolute_error,
    mean_squared_error,
    r2_score,
    mean_absolute_percentage_error,
)

# ==========================================
# 1. Project paths
# ==========================================

ROOT = Path(__file__).resolve().parents[1]

DATA = ROOT / "ml/data/AmesHousing.csv"
OUTPUT = ROOT / "ml/outputs"
ASSETS = ROOT / "assets/models"

OUTPUT.mkdir(parents=True, exist_ok=True)
ASSETS.mkdir(parents=True, exist_ok=True)

print("Starting PropertyPulse ML training...")

# ==========================================
# 2. Load and preprocess dataset
# ==========================================

df = pd.read_csv(DATA)

df.columns = (
    df.columns.str.lower()
    .str.replace(r"[^a-z0-9]", "", regex=True)
)

FEATURES = [
    "grlivarea",
    "bedroomabvgr",
    "fullbath",
]

TARGET = "saleprice"

required = FEATURES + [
    TARGET,
    "yrsold",
    "mosold",
    "neighborhood",
]

missing = [
    col for col in required
    if col not in df.columns
]

if missing:
    raise ValueError(f"Missing columns: {missing}")

df = df.dropna(subset=required).copy()

df = df[
    (df[TARGET] > 0)
    & (df["grlivarea"] > 0)
    & (df["bedroomabvgr"] >= 0)
    & (df["fullbath"] >= 0)
].copy()

df = df.sort_values(
    ["yrsold", "mosold"]
).reset_index(drop=True)

# ==========================================
# 3. Chronological dataset splitting
# ==========================================

train = df[df["yrsold"] <= 2008]
validation = df[df["yrsold"] == 2009]
test = df[df["yrsold"] == 2010]

if min(len(train), len(validation), len(test)) == 0:
    raise ValueError("A chronological split is empty.")

X_train = train[FEATURES]
y_train = train[TARGET]

X_val = validation[FEATURES]
y_val = validation[TARGET]

X_test = test[FEATURES]
y_test = test[TARGET]

print("\n====================================")
print("DATASET SUMMARY")
print("====================================")

print("Total usable records:", len(df))
print("Training records:", len(train))
print("Validation records:", len(validation))
print("Testing records:", len(test))

# ==========================================
# 4. Define ML models
# ==========================================

models = {
    "Linear Regression": LinearRegression(),

    "Random Forest": RandomForestRegressor(
        n_estimators=100,
        max_depth=8,
        min_samples_leaf=5,
        random_state=42,
        n_jobs=-1,
    ),
}


def metrics(actual, predicted):
    return {
        "MAE": float(
            mean_absolute_error(actual, predicted)
        ),

        "RMSE": float(
            np.sqrt(
                mean_squared_error(actual, predicted)
            )
        ),

        "R2": float(
            r2_score(actual, predicted)
        ),

        "MAPE": float(
            mean_absolute_percentage_error(
                actual, predicted
            ) * 100
        ),
    }


# ==========================================
# 5. Train and validate models
# ==========================================

validation_results = {}

for name, model in models.items():

    print(f"\nTraining {name}...")

    model.fit(X_train, y_train)

    predictions = model.predict(X_val)

    validation_results[name] = metrics(
        y_val, predictions
    )

    print("Validation results:")

    for key, value in validation_results[name].items():
        print(f"{key}: {value:,.2f}")

# Select best model using validation MAE only.

best_name = min(
    validation_results,
    key=lambda name: validation_results[name]["MAE"],
)

best_model = models[best_name]

print("\nSELECTED MODEL:", best_name)

# ==========================================
# 6. Prediction interval calibration
# ==========================================

val_predictions = best_model.predict(X_val)

residuals = np.abs(
    y_val.to_numpy() - val_predictions
)

alpha = 0.10

rank = min(
    len(residuals),
    int(
        np.ceil(
            (len(residuals) + 1) * (1 - alpha)
        )
    ),
)

interval_radius = float(
    np.sort(residuals)[rank - 1]
)

# ==========================================
# 7. Held-out test evaluation
# ==========================================

results = {}

print("\n====================================")
print("HELD-OUT TEST RESULTS")
print("====================================")

for name, model in models.items():

    predictions = model.predict(X_test)

    results[name] = metrics(
        y_test, predictions
    )

    print(f"\n{name}")

    for key, value in results[name].items():
        print(f"{key}: {value:,.2f}")

predictions = best_model.predict(X_test)

lower = np.maximum(
    0, predictions - interval_radius
)

upper = predictions + interval_radius

coverage = float(
    np.mean(
        (y_test.to_numpy() >= lower)
        & (y_test.to_numpy() <= upper)
    ) * 100
)

baseline_mae = results["Linear Regression"]["MAE"]

selected_mae = results[best_name]["MAE"]

improvement = (
    (baseline_mae - selected_mae)
    / baseline_mae * 100
    if baseline_mae > 0 else 0
)

# ==========================================
# 8. Geographic error analysis
# ==========================================

audit = test[
    [
        "neighborhood",
        "yrsold",
        "mosold",
        TARGET,
    ]
].copy()

audit["prediction"] = predictions

audit["lower_bound"] = lower
audit["upper_bound"] = upper

audit["absolute_error"] = np.abs(
    audit[TARGET] - audit["prediction"]
)

audit["covered"] = (
    (audit[TARGET] >= lower)
    & (audit[TARGET] <= upper)
)

regional = (
    audit.groupby("neighborhood")
    .agg(
        samples=("absolute_error", "size"),
        MAE=("absolute_error", "mean"),
        coverage=("covered", "mean"),
    )
    .reset_index()
)

regional["coverage"] *= 100

regional = regional.sort_values(
    "MAE", ascending=False
)

regional.to_csv(
    OUTPUT / "neighborhood_errors.csv",
    index=False,
)

# ==========================================
# 9. Temporal error analysis
# ==========================================

monthly = (
    audit.groupby("mosold")
    .agg(
        samples=("absolute_error", "size"),
        MAE=("absolute_error", "mean"),
    )
    .reset_index()
)

monthly.to_csv(
    OUTPUT / "monthly_errors.csv",
    index=False,
)

audit.to_csv(
    OUTPUT / "test_predictions.csv",
    index=False,
)

# ==========================================
# 10. Save evaluation results
# ==========================================

summary = {
    "dataset": "Ames Housing - OpenML 42165",
    "location": "Ames, Iowa, USA",
    "total_samples": len(df),

    "training_years": "2006-2008",
    "validation_year": 2009,
    "test_year": 2010,

    "training_samples": len(train),
    "validation_samples": len(validation),
    "test_samples": len(test),

    "features": FEATURES,

    "selected_model": best_name,

    "validation_metrics": validation_results,
    "test_metrics": results,

    "mae_improvement_percent": improvement,

    "target_interval_coverage": 90,
    "observed_test_coverage": coverage,
    "interval_radius": interval_radius,

    "limitations": [
        "Historical sales from Ames, Iowa only.",
        "Not suitable for current nationwide valuations.",
        "Limited to three property features.",
        "Prediction intervals may be affected by temporal drift.",
        "Demographic proxy fairness has not been established.",
    ],
}

with open(
    OUTPUT / "evaluation_results.json",
    "w",
    encoding="utf-8",
) as file:

    json.dump(summary, file, indent=2)

# ==========================================
# 11. Export model for Flutter inference
# ==========================================

export = {
    "model_name": best_name,
    "features": FEATURES,

    "supported_city": "Ames",
    "supported_state": "Iowa",
    "historical_only": True,
    "reference_year": 2010,

    "interval_radius": interval_radius,
    "observed_test_coverage": coverage,
    "test_mae": selected_mae,

    "feature_bounds": {
        feature: {
            "min": float(train[feature].min()),
            "max": float(train[feature].max()),
        }
        for feature in FEATURES
    },
}

if best_name == "Linear Regression":

    export["intercept"] = float(
        best_model.intercept_
    )

    export["coefficients"] = (
        best_model.coef_.tolist()
    )

else:

    trees = []

    for estimator in best_model.estimators_:

        tree = estimator.tree_

        trees.append({
            "children_left":
                tree.children_left.tolist(),

            "children_right":
                tree.children_right.tolist(),

            "feature":
                tree.feature.tolist(),

            "threshold":
                tree.threshold.tolist(),

            "value":
                tree.value[:, 0, 0].tolist(),
        })

    export["trees"] = trees

with open(
    ASSETS / "valuation_model.json",
    "w",
    encoding="utf-8",
) as file:

    json.dump(export, file)

# ==========================================
# 12. Graph: Model comparison
# ==========================================

plt.figure(figsize=(8, 5))

bars = plt.bar(
    list(results.keys()),
    [item["MAE"] for item in results.values()],
    color=["#94A3B8", "#245C48"],
)

plt.bar_label(
    bars,
    fmt="$%.0f",
    padding=3,
)

plt.ylabel("Mean Absolute Error ($)")
plt.title("PropertyPulse: Model Comparison")

plt.ylim(
    0,
    max(item["MAE"] for item in results.values()) * 1.2
)

plt.tight_layout()

plt.savefig(
    OUTPUT / "model_comparison.png",
    dpi=200,
)

plt.close()

# ==========================================
# 13. Graph: Actual vs predicted
# ==========================================

plt.figure(figsize=(7, 6))

plt.scatter(
    y_test,
    predictions,
    alpha=0.5,
    color="#245C48",
)

minimum = min(
    float(y_test.min()),
    float(predictions.min()),
)

maximum = max(
    float(y_test.max()),
    float(predictions.max()),
)

plt.plot(
    [minimum, maximum],
    [minimum, maximum],
    linestyle="--",
    color="red",
    label="Perfect prediction",
)

plt.xlabel("Actual sale price ($)")
plt.ylabel("Predicted sale price ($)")

plt.title(
    f"Actual vs Predicted: {best_name}"
)

plt.legend()
plt.tight_layout()

plt.savefig(
    OUTPUT / "actual_vs_predicted.png",
    dpi=200,
)

plt.close()

# ==========================================
# 14. Graph: Neighborhood errors
# ==========================================

eligible = regional[
    regional["samples"] >= 5
].head(10)

plt.figure(figsize=(10, 6))

plt.barh(
    eligible["neighborhood"],
    eligible["MAE"],
    color="#245C48",
)

plt.xlabel("Mean Absolute Error ($)")
plt.title("Neighborhood Error Audit")

plt.gca().invert_yaxis()
plt.tight_layout()

plt.savefig(
    OUTPUT / "neighborhood_errors.png",
    dpi=200,
)

plt.close()

# ==========================================
# 15. Graph: Interval coverage
# ==========================================

plt.figure(figsize=(7, 5))

bars = plt.bar(
    [
        "Target coverage",
        "Observed coverage",
    ],
    [90, coverage],
    color=["#94A3B8", "#245C48"],
)

plt.bar_label(
    bars,
    fmt="%.1f%%",
    padding=3,
)

plt.ylim(0, 110)
plt.ylabel("Coverage (%)")
plt.title("Prediction Interval Evaluation")

plt.tight_layout()

plt.savefig(
    OUTPUT / "interval_coverage.png",
    dpi=200,
)

plt.close()

# ==========================================
# 16. Graph: Monthly errors
# ==========================================

plt.figure(figsize=(8, 5))

plt.plot(
    monthly["mosold"],
    monthly["MAE"],
    marker="o",
    color="#245C48",
)

plt.xlabel("Sale month in 2010")
plt.ylabel("Mean Absolute Error ($)")
plt.title("Temporal Error Analysis")

plt.grid(alpha=0.2)
plt.tight_layout()

plt.savefig(
    OUTPUT / "monthly_errors.png",
    dpi=200,
)

plt.close()

# ==========================================
# 17. Final summary
# ==========================================

print("\n====================================")
print("FINAL EVALUATION")
print("====================================")

print(f"Selected model: {best_name}")

print(
    f"MAE improvement over baseline: "
    f"{improvement:.2f}%"
)

print(
    f"Observed interval coverage: "
    f"{coverage:.2f}%"
)

print(
    f"Interval radius: "
    f"${interval_radius:,.2f}"
)

print("\nWorst neighborhood errors:")

print(
    eligible.to_string(index=False)
)

print("\n====================================")
print("TRAINING COMPLETED SUCCESSFULLY")
print("====================================")

print("Model:", ASSETS / "valuation_model.json")
print("Evaluation results:", OUTPUT)

print(
    "\nWARNING: This model estimates historical "
    "Ames housing prices, not current market values."
)
