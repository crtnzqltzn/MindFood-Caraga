BEGIN;

-- User-provided delicacy records. Re-running this file updates these three names
-- to the supplied values rather than creating duplicates.
INSERT INTO delicacies (
    name,
    description,
    ingredients,
    caution_message,
    source_refs,
    source_titles
)
VALUES
    (
        'Bunta''a',
        'Traditional Butuanon dish of crab stuffed with fresh young coconut and the crab''s aligue (crab fat), seasoned with fresh herbs and spices and cooked in coconut milk, giving it a rich, savory and creamy flavor.',
        ARRAY[
            'Crabs',
            'Coconut meat',
            'Crab fat (aligue)',
            'Coconut milk',
            'Ginger',
            'Garlic',
            'Onions',
            'Local herbs'
        ],
        'If you have crab or shellfish allergies please avoid eating bunta''a unless its safety has been confirmed. Always verify the ingredients and preparation method with the food vendor before consuming.',
        ARRAY[
            'https://phworldexpo.tpb.gov.ph/buntaa/'
        ],
        ARRAY[
            'BUNTAA - PH World Expo'
        ]
    ),
    (
        'Sayongsong',
        'Traditional steamed rice cake from Surigao del Norte made from ground rice, brown sugar, coconut milk and peanuts. Steamed and wrapped in banana leaves folded into a distinctive cone shape, with a soft, chewy texture and rich coconut flavor.',
        ARRAY[
            'Ground/glutinous rice',
            'Brown sugar',
            'Coconut milk',
            'Roasted peanuts'
        ],
        'If you have peanut allergies avoid eating the sayongsong unless its safety has been confirmed. Some versions may contain milk or other additional ingredients. Always verify the ingredients and preparation method with the food vendor before consuming.',
        ARRAY[
            'https://phworldexpo.tpb.gov.ph/sayongsong/',
            'https://tpb.gov.ph/wp-content/uploads/2023/10/R13-info.pdf',
            'https://www.sunstar.com.ph/more-articles/sayongsong-surigao-citys-sweet-delicacy'
        ],
        ARRAY[
            'SAYONGSONG - PH World Expo',
            'Caraga Region XIII',
            'Sayongsong: Surigao City''s Sweet Delicacy'
        ]
    ),
    (
        'Kinilaw na Isda',
        'Traditional Filipino dish of fresh raw fish or seafood cured in vinegar, usually with aromatics and souring ingredients. The word comes from the Visayan term kilaw, meaning "to be eaten raw".',
        ARRAY[
            'Fresh raw fish (tanigi, tuna)',
            'Coconut vinegar (sukang tuba)',
            'Ginger',
            'Red/purple onion',
            'Chili',
            'Calamansi',
            'Citrus micrantha (Biasong)',
            'Cucumber',
            'Salt',
            'Black pepper'
        ],
        'If you have fish allergies avoid eating kinilaw unless its safety has been confirmed. Some versions may contain other seafood such as shellfish or mollusks, while sauces and seasonings can introduce additional allergens such as soy or additional fish. Because kinilaw is made from raw or minimally cured seafood, freshness, proper handling, and preparation are also important for food safety. Always verify the ingredients and preparation method of Kinilaw.',
        ARRAY[
            'https://sites.google.com/manila.uphsl.edu.ph/pinoyfoodhub/region-xiii?pli=1&authuser=0',
            'https://www.untourism.int/kinilaw-margarita-fores'
        ],
        ARRAY[
            'PinoyFoodHub',
            'Kinilaw - Margarita Fores | UN Tourism'
        ]
    )
ON CONFLICT (name) DO UPDATE SET
    description = EXCLUDED.description,
    ingredients = EXCLUDED.ingredients,
    caution_message = EXCLUDED.caution_message,
    source_refs = EXCLUDED.source_refs,
    source_titles = EXCLUDED.source_titles;

-- Insert only the allergen names required by the supplied links. Optional
-- descriptions and affected-population fields remain NULL rather than guessed.
INSERT INTO allergens (name)
VALUES ('Shellfish'), ('Peanuts'), ('Milk'), ('Fish'), ('Soy')
ON CONFLICT (name) DO NOTHING;

-- The supplied association list is authoritative for these three rows. Replacing
DELETE FROM delicacy_allergens AS da
USING delicacies AS d
WHERE da.delicacy_id = d.id
  AND d.name IN ('Bunta''a', 'Sayongsong', 'Kinilaw na Isda');

INSERT INTO delicacy_allergens (delicacy_id, allergen_id, presence, notes)
SELECT d.id, a.id, v.presence, v.notes
FROM (
    VALUES
        ('Bunta''a', 'Shellfish', 'CONTAINS', 'Crab and crab fat (aligue)'),
        ('Sayongsong', 'Peanuts', 'CONTAINS', 'Roasted peanuts'),
        ('Sayongsong', 'Milk', 'MAY_CONTAIN', 'Some versions may contain milk'),
        ('Kinilaw na Isda', 'Fish', 'CONTAINS', 'Raw fish (tanigi, tuna)'),
        ('Kinilaw na Isda', 'Soy', 'MAY_CONTAIN', 'Sauces and seasonings may add soy')
) AS v(dname, aname, presence, notes)
JOIN delicacies AS d ON d.name = v.dname
JOIN allergens AS a ON a.name = v.aname;

COMMIT;
