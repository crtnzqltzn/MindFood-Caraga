# PostgreSQL database

`migrations/001_initial_schema.sql` creates the exact supplied PostgreSQL schema: `delicacies`, `allergens`, and `delicacy_allergens`, including the original constraints and indexes.

`data/001_seed_delicacies.sql` loads the five user-supplied delicacy records—Binaga, Bunta'a, Sayongsong, Kinilaw na Isda, and Palagsing—and their supplied source references, caution messages, and allergen associations. It inserts the required allergen names without inventing optional descriptions. Palagsing intentionally has no `delicacy_allergens` rows.

## Load order

Create an empty PostgreSQL database, then from the `MindFood_Caraga` project root run:

```powershell
psql -h localhost -p 5432 -U postgres -d mindfood -v ON_ERROR_STOP=1 -f database/migrations/001_initial_schema.sql
psql -h localhost -p 5432 -U postgres -d mindfood -v ON_ERROR_STOP=1 -f database/data/001_seed_delicacies.sql
```

The first command must succeed before the second because the seed uses the created tables. The seed is repeatable: it upserts the five records and replaces allergen links only for these five delicacies with the supplied set. The `Kinilaw na Isda` association uses the exact matching delicacy name, correcting the shorter `Kinilaw` label in the supplied association snippet so its links are not skipped.

Set `DATABASE_URL` in the local `MindFood_Caraga/.env` file for the FastAPI backend. Keep credentials out of source control. The Manus-managed project database is MySQL and is intentionally not used; this app requires PostgreSQL.

The trained PyTorch weights and exact class-index mapping are still not included. Adding database records enables the directory and detail flows, but does not make image classification operational. Only return a complete classification after a real model prediction has been verified against a database record. The app's ingredient and allergen information is not a safety guarantee; consumers should verify each vendor's preparation.