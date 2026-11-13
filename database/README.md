# PostgreSQL database

`migrations/001_initial_schema.sql` creates the exact supplied PostgreSQL schema: `delicacies`, `allergens`, and `delicacy_allergens`, including the original constraints and indexes.

`data/001_seed_delicacies.sql` loads the three user-supplied delicacy records—Bunta'a, Sayongsong, and Kinilaw na Isda—and their supplied source references, caution messages, and allergen associations. It inserts the required allergen names without inventing optional descriptions. 

## Load order

Create an empty PostgreSQL database, then from the `MindFood_Caraga` project root run:

```powershell
psql -h localhost -p 5432 -U postgres -d mindfood -v ON_ERROR_STOP=1 -f database/migrations/001_initial_schema.sql
psql -h localhost -p 5432 -U postgres -d mindfood -v ON_ERROR_STOP=1 -f database/data/001_seed_delicacies.sql
```

The first command must succeed before the second because the seed uses the created tables. The seed is repeatable: it upserts the three records and replaces allergen links only for these three delicacies with the supplied set. The `Kinilaw na Isda` association uses the exact matching delicacy name, correcting the shorter `Kinilaw` label in the supplied association snippet so its links are not skipped.

Set `DATABASE_URL` in the local `MindFood_Caraga/.env` file for the FastAPI backend. Keep credentials out of source control. The Manus-managed project database is MySQL and is intentionally not used; this app requires PostgreSQL.

The trained MobileNetV2 checkpoint and matching class-index map are included under `backend/models/`. The API returns a complete photo result only when a prediction reaches the configured match-score threshold and its exact delicacy name resolves to a supported record. The app's ingredient and allergen information is not a safety guarantee; consumers should verify each vendor's preparation.
