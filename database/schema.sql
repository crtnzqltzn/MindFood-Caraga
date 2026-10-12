----------
-- SCHEMA
----------

DROP TABLE IF EXISTS delicacy_allergens CASCADE;
DROP TABLE IF EXISTS allergens CASCADE;
DROP TABLE IF EXISTS delicacies CASCADE;

CREATE TABLE delicacies (
    id               SERIAL PRIMARY KEY,
    name             VARCHAR(255) NOT NULL,
    description      TEXT NOT NULL,
    region           VARCHAR(100) NOT NULL DEFAULT 'Caraga Region'
                     CHECK (region = 'Caraga Region'),
    origin           VARCHAR(255),
    ingredients      TEXT[] NOT NULL,
    allergen_status  VARCHAR(20) NOT NULL DEFAULT 'UNVERIFIED'
                     CHECK (allergen_status IN ('HAS_ALLERGENS', 'NONE_IDENTIFIED', 'UNVERIFIED')),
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

-----------
-- DATASET
-----------

-- Allergens used by your data
INSERT INTO allergens (name, description, affected_population) VALUES
('Shellfish', 'Crustaceans and mollusks such as crab, shrimp and shellfish.', 'People with shellfish allergy'),
('Fish',      'Finned fish and fish-based products such as fermented fish.', 'People with fish allergy'),
('Peanuts',   'Legume that can cause severe allergic reactions.', 'People with peanut allergy'),
('Milk',      'Dairy proteins found in milk and milk-based ingredients.', 'People with milk allergy'),
('Soy',       'Soybeans and soy-based products such as soy sauce.', 'People with soy allergy');

-- Delicacies
INSERT INTO delicacies
(name, description, origin, ingredients, allergen_status, caution_message, source_refs) VALUES

('Bunta''a',
 'Traditional Butuanon dish of crab stuffed with fresh young coconut and the crab''s aligue (crab fat), seasoned with fresh herbs and spices and cooked in coconut milk, giving it a rich, savory and creamy flavor.',
 'Butuan',
 ARRAY['Crabs','Coconut meat','Crab fat (aligue)','Coconut milk','Ginger','Garlic','Onions','Local herbs'],
 'HAS_ALLERGENS',
 'If you have crab or shellfish allergies please avoid eating bunta''a unless its safety has been confirmed. Always verify the ingredients and preparation method with the food vendor before consuming.',
 ARRAY['https://phworldexpo.tpb.gov.ph/ph-scrim-caraga/']),

('Palagsing',
 'Traditional Butuanon delicacy made from unaw, a starch extracted from the inner part of the lumbia or sago palm. It is mixed with young coconut meat and brown sugar, wrapped in banana leaves, and steamed or boiled until soft, sticky and chewy. Traditionally enjoyed with coffee or hot chocolate.',
 'Butuan',
 ARRAY['Unaw (sago palm starch)','Young coconut meat','Brown sugar'],
 'NONE_IDENTIFIED',
 'No common allergens identified in the typical recipe. Ingredients vary by vendor, so always ask before eating.',
 ARRAY['https://phworldexpo.tpb.gov.ph/palagsing/',
       'https://caraga.dost.gov.ph/barangay-maug-women-create-livelihoods-through-value-added-unaw-products/',
       'https://sites.google.com/view/panaw-butuan/explore/food-delicacies?pli=1&authuser=0']),

('Sayongsong',
 'Traditional steamed rice cake from Surigao del Norte made from ground rice, brown sugar, coconut milk and peanuts. Steamed and wrapped in banana leaves folded into a distinctive cone shape, with a soft, chewy texture and rich coconut flavor.',
 'Surigao del Norte',
 ARRAY['Ground/glutinous rice','Brown sugar','Coconut milk','Roasted peanuts'],
 'HAS_ALLERGENS',
 'If you have peanut allergies avoid eating the sayongsong unless its safety has been confirmed. Some versions may contain milk or other additional ingredients. Always verify the ingredients and preparation method with the food vendor before consuming.',
 ARRAY['https://phworldexpo.tpb.gov.ph/sayongsong/',
       'https://tpb.gov.ph/wp-content/uploads/2023/10/R13-info.pdf',
       'https://www.sunstar.com.ph/more-articles/sayongsong-surigao-citys-sweet-delicacy']),

('Binaga',
 'Traditional Surigao delicacy of fermented fish. Fresh haluan (mudfish) is preserved with sea salt and other ingredients, producing a savory, salty and slightly sour fermented fish product.',
 'Surigao',
 ARRAY['Fresh haluan (mudfish)','Sea salt','Onion','Ginger','Vinegar','Chili peppers'],
 'HAS_ALLERGENS',
 'If you have fish allergies avoid eating binaga unless its safety has been confirmed. Check the specific product label and preparation method for additional ingredients and possible cross-contact.',
 ARRAY['https://www.scribd.com/document/422586451/REGION-13-CARAGAAAAAAA-docx']),

('Kinilaw',
 'Traditional Filipino dish of fresh raw fish or seafood cured in vinegar, usually with aromatics and souring ingredients. The word comes from the Visayan term kilaw, meaning "to be eaten raw".',
 NULL,
 ARRAY['Fresh raw fish (tanigi, tuna)','Coconut vinegar (sukang tuba)','Ginger','Red/purple onion','Chili','Calamansi','Salt','Black pepper'],
 'HAS_ALLERGENS',
 'If you have fish allergies avoid eating kinilaw unless its safety has been confirmed. Some versions may contain other seafood such as shellfish or mollusks, while sauces and seasonings can introduce additional allergens such as soy or additional fish. Because kinilaw is made from raw or minimally cured seafood, freshness, proper handling, and preparation are also important for food safety. Always verify the ingredients and preparation method of Kinilaw.',
 ARRAY['https://www.untourism.int/kinilaw-margarita-fores',
       'https://sites.google.com/manila.uphsl.edu.ph/pinoyfoodhub/region-xiii?pli=1&authuser=0']);

-- Delicacy-allergen links (Palagsing intentionally has none)
INSERT INTO delicacy_allergens (delicacy_id, allergen_id, presence, notes)
SELECT d.id, a.id, v.presence, v.notes
FROM (VALUES
  ('Bunta''a',    'Shellfish', 'CONTAINS',    'Crab and crab fat (aligue)'),
  ('Sayongsong',  'Peanuts',   'CONTAINS',    'Roasted peanuts'),
  ('Sayongsong',  'Milk',      'MAY_CONTAIN', 'Some versions may contain milk'),
  ('Binaga',      'Fish',      'CONTAINS',    'Fermented haluan (mudfish)'),
  ('Kinilaw',     'Fish',      'CONTAINS',    'Raw fish (tanigi, tuna)'),
  ('Kinilaw',     'Shellfish', 'MAY_CONTAIN', 'Some versions include other seafood or mollusks'),
  ('Kinilaw',     'Soy',       'MAY_CONTAIN', 'Sauces and seasonings may add soy')
) AS v(dname, aname, presence, notes)
JOIN delicacies d ON d.name = v.dname
JOIN allergens  a ON a.name = v.aname;

---------
-- VERIFY
---------
-- 1. Overview: every delicacy with its status and allergens
SELECT d.name, d.allergen_status,
       COALESCE(string_agg(a.name || ' (' || da.presence || ')', ', '), '-') AS allergens
FROM delicacies d
LEFT JOIN delicacy_allergens da ON da.delicacy_id = d.id
LEFT JOIN allergens a ON a.id = da.allergen_id
GROUP BY d.id, d.name, d.allergen_status
ORDER BY d.name;

-- 2. Consistency check: this should return ZERO rows
SELECT d.name, d.allergen_status
FROM delicacies d
LEFT JOIN delicacy_allergens da ON da.delicacy_id = d.id
GROUP BY d.id, d.name, d.allergen_status
HAVING (d.allergen_status = 'HAS_ALLERGENS'   AND COUNT(da.allergen_id) = 0)
    OR (d.allergen_status = 'NONE_IDENTIFIED' AND COUNT(da.allergen_id) > 0);
