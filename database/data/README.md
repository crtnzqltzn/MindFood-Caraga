# PostgreSQL seed data
`001_seed_delicacies.sql` contains the three delicacy records and allergen links supplied by the project owner. Apply `../migrations/001_initial_schema.sql` first, then run this seed from the project root:

```powershell
psql -h localhost -p 5432 -U postgres -d mindfood -v ON_ERROR_STOP=1 -f database/data/001_seed_delicacies.sql
```

The seed is transactional and repeatable. It updates the supplied fields for Bunta'a, Sayongsong, and Kinilaw na Isda; inserts only the needed allergen names; and sets the provided allergen links for these three records. The submitted `Kinilaw` join label was normalized to the exact delicacy record name, `Kinilaw na Isda`, so its two links resolve. The API exposes only these three current scope names; any legacy rows from an earlier seed are not returned by search, detail, or classification lookup.

Do not add invented food facts or unreviewed citations. Do not place private, restricted, or personally identifying training data in this directory. Training datasets belong under `backend/datasets/` after rights/privacy review; trained weights belong under `backend/models/`.
