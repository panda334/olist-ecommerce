# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A dbt project (`olist_transform/`) that transforms the Brazilian Olist e-commerce dataset in **BigQuery**. Raw tables are already loaded into BigQuery; this repo only contains the transformation layer. It is not a git repository.

## Layout and environment

- `venv/` (workspace root): Python virtualenv with `dbt-core` 1.13 beta + `dbt-bigquery` 1.12. Activate it before running dbt: `venv\Scripts\activate` (PowerShell) or `source venv/Scripts/activate` (Git Bash).
- `olist_transform/`: the dbt project. Run all dbt commands from this directory.
- `vast-reality-512218-t5-*.json` (workspace root): GCP service-account key used by dbt. Never read, print, or copy it.
- The connection profile lives outside the repo in `~/.dbt/profiles.yml` under the `olist_transform` profile: BigQuery project `vast-reality-512218-t5`, target dataset `olist_staging`, location **US** (it must match `olist_raw`, which is in US; BigQuery cannot query across regions), single `dev` target.

## Commands

Run these from `olist_transform/` with the venv active:

```
dbt deps                                 # install packages (dbt_utils); needed after a fresh checkout
dbt debug                                # check the BigQuery connection/credentials
dbt build                                # run all models and all tests in DAG order
dbt run                                  # build all models
dbt run --select stg_orders              # build a single model
dbt run --select staging                 # build everything in models/staging/
dbt test                                 # run all data tests (including source tests)
dbt test --select source:olist_raw       # test only the raw sources
dbt test --select source:olist_raw.orders
dbt test --select stg_orders             # all tests on one model
dbt test --select unique_stg_orders_order_id   # one test, by its generated name (see `dbt ls --resource-type test`)
dbt build --select stg_orders+           # run and test a model plus its downstream models
dbt compile --select stg_orders          # render the SQL into target/compiled/ without running it
dbt show --select stg_orders --limit 10  # preview a model's rows
dbt show --inline "select ... from {{ source('olist_raw', 'orders') }}"   # ad-hoc query against BigQuery
```

There is no linter or SQL formatter configured.

## Architecture

- **Sources**: `models/staging/source.yml` declares source `olist_raw` (database `vast-reality-512218-t5`, dataset `olist_raw`) with tables `customers`, `orders`, `order_items`, `order_payments`, `order_reviews`, `products`, `sellers`, plus column-level unique/not_null tests on the keys. The raw dataset also has `geolocation`, which is not declared yet.
- **Staging**: `models/staging/stg_*.sql`, one model per source table, each written as a `source` CTE then a `renamed` CTE. They cast the raw STRING dates to TIMESTAMP/DATE (`_at` suffix for timestamps, `_date` for dates) and money columns to NUMERIC, and trim/lowercase text. `stg_reviews` reads `order_reviews`. They are configured as **views** in `dbt_project.yml` and built in the `olist_staging` dataset (US).
- **Model tests**: `models/staging/_stg_models.yml` holds primary-key, `relationships`, `accepted_values` and grain tests. Grain tests use `dbt_utils.unique_combination_of_columns` (installed through `packages.yml`, so run `dbt deps` after a fresh checkout). Generic test arguments go under an `arguments:` key, the dbt 1.10+ syntax.
- No marts/intermediate layer, macros, seeds or snapshots exist yet. `olist_transform/README.md` is the unchanged `dbt init` boilerplate.

## Data quirks

- `order_reviews.review_id` is not unique on its own (one review can cover several orders). The grain is `review_id` + `order_id`.
- `customer_id` is per order. Use `customer_unique_id` to count real customers.
- Every date/time column in `olist_raw` is a STRING in `YYYY-MM-DD HH:MM:SS` form; a plain `cast(... as timestamp)` parses it.
- The `accepted_values` lists for `order_status` and `payment_type` in `_stg_models.yml` mirror the values currently in the raw data. A new value in the source makes those tests fail on purpose.
- The raw products columns are misspelled (`product_name_lenght`, `product_description_lenght`). `stg_products` renames them to `_length`.

## Known issues

- Earlier `dbt debug` runs in `logs/dbt.log` failed with DNS/timeout errors reaching `oauth2.googleapis.com`. When a connection fails, check network access before you suspect the credentials.
