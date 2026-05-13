"""
prep_nps_data.py
----------------
Cleans the NPS monthly visitor stats CSV and writes it to a SQLite database
as the table `nps_demo`, ready to be used by the Shiny dashboard.

Usage:
    python prep_nps_data.py

Inputs:
    nps_park_data_1979_present.csv  (place in same directory)

Outputs:
    data/nps_demo.sqlite3           (SQLite database with table nps_demo)
    tests/nps_demo_backup.csv       (CSV backup for reference / testing)
"""

import pandas as pd
import sqlite3
import os
import re

# ---------------------------------------------------------------------------
# Config
# ---------------------------------------------------------------------------

INPUT_CSV  = "data/nps_park_data_1979_present.csv"
OUTPUT_DB  = "data/nps_demo.sqlite3"
BACKUP_CSV = "tests/nps_demo_backup.csv"
TABLE_NAME = "nps_demo"

# Columns to drop (annual totals — repeated on every monthly row, not useful
# in the dashboard and nearly double the width of the table)
TOTAL_COLS = [
    "ParkNameTotal", "UnitCodeTotal", "ParkTypeTotal", "RegionTotal",
    "StateTotal", "YearTotal", "RecreationVisitsTotal",
    "NonRecreationVisitsTotal", "RecreationHoursTotal",
    "NonRecreationHoursTotal", "ConcessionerLodgingTotal",
    "ConcessionerCampingTotal", "TentCampersTotal", "RVCampersTotal",
    "BackcountryTotal", "NonRecreationOvernightStaysTotal",
    "MiscellaneousOvernightStaysTotal",
]

# Columns that are stored as comma-formatted strings and need to be numeric
COMMA_NUM_COLS = [
    "RecreationVisits",
    "RecreationHours",
]

# ---------------------------------------------------------------------------
# Snake-case helper
# ---------------------------------------------------------------------------

def to_snake(name: str) -> str:
    """Convert CamelCase or mixed strings to snake_case."""
    # Insert underscore before a capital that follows a lowercase or digit
    s = re.sub(r"([a-z0-9])([A-Z])", r"\1_\2", name)
    # Insert underscore before a capital that is followed by a lowercase
    # (handles acronyms like 'RVCampers' → 'RV_Campers')
    s = re.sub(r"([A-Z]+)([A-Z][a-z])", r"\1_\2", s)
    return s.lower()

# ---------------------------------------------------------------------------
# Load
# ---------------------------------------------------------------------------

print("Loading CSV...")
df = pd.read_csv(INPUT_CSV, low_memory=False)
print(f"  Raw shape: {df.shape}")

# ---------------------------------------------------------------------------
# Drop total columns
# ---------------------------------------------------------------------------

df = df.drop(columns=TOTAL_COLS)
print(f"  After dropping *Total columns: {df.shape}")

# ---------------------------------------------------------------------------
# Clean comma-formatted numeric columns
# ---------------------------------------------------------------------------

for col in COMMA_NUM_COLS:
    df[col] = (
        df[col]
        .astype(str)
        .str.replace(",", "", regex=False)
        .str.strip()
    )
    df[col] = pd.to_numeric(df[col], errors="coerce").fillna(0).astype(int)

# Clean all remaining numeric-looking columns that arrived as strings
NUMERIC_STR_COLS = [
    "NonRecreationVisits", "NonRecreationHours",
    "ConcessionerLodging", "ConcessionerCamping",
    "TentCampers", "RVCampers", "Backcountry",
    "NonRecreationOvernightStays", "MiscellaneousOvernightStays",
]
for col in NUMERIC_STR_COLS:
    if col in df.columns:
        df[col] = pd.to_numeric(df[col], errors="coerce").fillna(0).astype(int)

# ---------------------------------------------------------------------------
# Trim whitespace on string columns (fixes Region trailing spaces etc.)
# ---------------------------------------------------------------------------

str_cols = df.select_dtypes(include="object").columns
for col in str_cols:
    df[col] = df[col].str.strip()

# ---------------------------------------------------------------------------
# Build a visit_date column (first day of each month)
# ---------------------------------------------------------------------------

df["VisitDate"] = pd.to_datetime(
    df["Year"].astype(str) + "-" + df["Month"].astype(str).str.zfill(2) + "-01"
)

# ---------------------------------------------------------------------------
# Add CRUD columns expected by the dashboard
# ---------------------------------------------------------------------------

df["Priority"] = 0   # 0 = none, 1 = yes, 2 = maybe  (matches original logic)
df["Notes"]    = ""  # free-text notes field

# ---------------------------------------------------------------------------
# Synthetic row ID  (stable: park code + year + month)
# ---------------------------------------------------------------------------

df.insert(0, "Id", range(1, len(df) + 1))

# ---------------------------------------------------------------------------
# Rename all columns to snake_case
# ---------------------------------------------------------------------------

df.columns = [to_snake(c) for c in df.columns]

print("\nFinal column names:")
for c in df.columns:
    print(f"  {c}  ({df[c].dtype})")

print(f"\nFinal shape: {df.shape}")

# ---------------------------------------------------------------------------
# Write outputs
# ---------------------------------------------------------------------------

os.makedirs("data",  exist_ok=True)
os.makedirs("tests", exist_ok=True)

# SQLite
print(f"\nWriting SQLite → {OUTPUT_DB}")
conn = sqlite3.connect(OUTPUT_DB)
df.to_sql(TABLE_NAME, conn, if_exists="replace", index=False)
conn.close()
print("  Done.")

# Backup CSV
print(f"Writing backup CSV → {BACKUP_CSV}")
df.to_csv(BACKUP_CSV, index=False)
print("  Done.")

# ---------------------------------------------------------------------------
# Quick sanity check
# ---------------------------------------------------------------------------

conn = sqlite3.connect(OUTPUT_DB)
row_count = pd.read_sql(f"SELECT COUNT(*) AS n FROM {TABLE_NAME}", conn).iloc[0, 0]
sample    = pd.read_sql(f"SELECT * FROM {TABLE_NAME} LIMIT 3", conn)
conn.close()

print(f"\nRow count in DB: {row_count}")
print("\nSample rows:")
print(sample.to_string())
