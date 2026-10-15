CREATE TABLE delicacies (
    id               SERIAL PRIMARY KEY,
    name             VARCHAR(255) NOT NULL,
    description      TEXT NOT NULL,
    ingredients      TEXT[] NOT NULL,
    caution_message  TEXT NOT NULL,
    source_refs      TEXT[],
    image_ref        VARCHAR(255),
    created_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_delicacy_name UNIQUE (name)
);

CREATE TABLE allergens (
    id                  SERIAL PRIMARY KEY,
    name                VARCHAR(100) NOT NULL UNIQUE,
    description         TEXT,
    affected_population TEXT
);

CREATE TABLE delicacy_allergens (
    delicacy_id INTEGER NOT NULL REFERENCES delicacies(id) ON DELETE CASCADE,
    allergen_id INTEGER NOT NULL REFERENCES allergens(id) ON DELETE CASCADE,
    presence    VARCHAR(12) NOT NULL
                CHECK (presence IN ('CONTAINS', 'MAY_CONTAIN')),
    notes       TEXT,
    PRIMARY KEY (delicacy_id, allergen_id)
);

CREATE INDEX idx_delicacies_name_lower ON delicacies (LOWER(name));
CREATE INDEX idx_delicacy_allergens_allergen ON delicacy_allergens (allergen_id);
