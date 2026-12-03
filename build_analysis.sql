-- Runs the whole analysis locally (without Docker). Use FULL paths:
--   psql -U postgres -d retail -v datadir="C:/path/to/project/data/raw" -f "C:/path/to/project/build_analysis.sql"
\set ON_ERROR_STOP on
\ir sql/01_load.sql
\ir sql/02_clean.sql
\ir sql/03_cohort_retention.sql
\ir sql/04_rfm.sql
\ir sql/05_ltv.sql
\ir sql/06_tests.sql
