# RSF mod — gameplay & history patch (changes for review)

A set of community edits made on top of the RSF mod (EU5 / Project Caesar, 1337 start),
shared for your review and possible integration. Focus areas: historical accuracy for the
Rus' principalities and Lithuania, and a few AI/behaviour fixes (steppe-horde colonization,
Romuva forced conversion, independence-movement pile-ons).

Paths below are relative to the mod root. "New file" = a fresh file (trivial to merge);
"override" = a same-path copy of a base-game file with small edits; "TRY_INJECT" = your
in-place merge directive; "edit" = a change inside an existing mod setup file.

> Encoding note: `main_menu/setup/start/*.txt` are kept **BOM-free** (a BOM there crashes
> setup parsing); `.yml` localisation keeps its UTF-8 BOM; `in_game/common` files tolerate either.

---

## 1. Russian/Ruthenian succession → partible inheritance
**Files:** `main_menu/setup/start/10_countries.txt` (edit)

Every Russian/Ruthenian **monarchy** principality is switched from `cognatic_primogeniture`
to **`partition_inheritance`** (the historical Rus' *rota*/partible system). Applied to all
blocks that `include` a `russian_principality*` / `ruthenian_principality*` / `limited_russian` /
`west_russian` template (~53 tags incl. MOS, VLR, TVE, RYA, SMO, KIE, HAL, VOL, POK, VBK …).
Merchant **republics** (Novgorod, Pskov = `veche_selection`) are left untouched.

*Why:* primogeniture is ahistorical for the 14th-c. Rus'; partition drives the realistic
fragmentation/reunification dynamic.

---

## 2. Russian noble families (characters & dynasties)
**Files:** `main_menu/setup/start/05_characters.txt` (edit),
`main_menu/localization/english/dynasties_boyars_RSF_l_english.yml` (new file)

- **Dynasty localisation** for `rurikovich_dynasty` + all 36 boyar/Lithuanian houses defined in
  `04_dynasties_RSF.txt` (Velyaminov, Morozov, Koshkin, …) — previously these showed as raw IDs.
- **Ruler spouses + children** added for six princely families that lacked them: **YRV, GLM,
  KCH, NSL, SMO, KIE** (wife + son + daughter each, reciprocal `spouse=`, correct culture/religion,
  parents-before-children ordering).
- **~36 boyar households (~145 characters)** populating *every* defined boyar dynasty, so the
  noble class / marriage pool isn't empty (heirs could not previously marry locally). Seven houses
  use **documented historical members**; the rest are plausible reconstructions:

  | House | Real members |
  |---|---|
  | Velyaminov (Moscow) | Vasily Velyaminov + **Alexandra** (future wife of Ivan II, mother of Dmitry Donskoy) + Vasily the last tysyatsky |
  | Koshkin (Moscow) | **Andrei Kobyla** (Romanov ancestor) |
  | Byakontov (Moscow) | **Fyodor Byakont** (father of Metropolitan Alexius) |
  | Kvashnin (Moscow) | **Rodion Nestorovich** (boyar of Ivan Kalita) |
  | Akinfov (Tver) | **Fyodor Akinfovich** (son of Akinf the Great) |
  | Mishinich (Novgorod) | **Varfolomey Yuryevich** → Luka → **Ontsifor Lukinich** (posadniks) |
  | Dedko (Galicia) | **Dmytro Dedko** (Galician viceroy, 1340s) |

*Note:* most famous boyars belong to the Donskoy generation (post-1337), so only these few have
documented members of marriageable age at the start; the rest are placeholders for the pool.

---

## 3. Lithuanian ruling house — skills & traits
**File:** `main_menu/setup/start/05_characters.txt` (edit)

Hand-set stats/traits for the Gediminids (most had none → random):
- **Gediminas** — `ruler_trait = tolerant`, `silver_tongue`, `health_trait = healthy` (kept his 90/78/89).
- **Algirdas** — `adm 82 dip 84 mil 86`, `conqueror`, `tactical_genius`, `healthy`.
- **Kęstutis** — `adm 58 dip 70 mil 90`, `bold_fighter`, `just`, `healthy`.
- **Karijotas / Narimantas / Liubartas** — appanage-appropriate skills.

(`healthy` is valid on adults at setup — base game's Edward III uses it.)

---

## 4. Lithuania — surviving the Northern Crusade (1337)
The opening crusade (Teutonic Order + subjects + Livonian Order vs Lithuania) was very hard for
the AI Grand Duchy, which often lost its core — ahistorical. These organic buffs aim for
"can hold/win with effort," not a steamroll. **Currently in balance testing.**

- **Starting war exhaustion 5 → 2** — `10_countries.txt` (edit). Eases the morale/economy
  penalty Lithuania opens with.
- **Advance `lit_the_wildnis`** (`global_hostile_attrition = 1`) — the depopulated forest/marsh
  frontier wears down crusader *reisen*. `RSF_advances.txt`.
- **Advance `lit_hardened_warriors`** (`discipline = 0.05`) — `RSF_advances.txt`.
- **Unique light-cavalry levy** — Lithuanian noble levies are raised as light horse instead of
  mailed knights (historically the GDL fought mounted, not as Western knights):
  - Unit `a_lithuanian_cavalry` (`in_game/common/unit_types/RSF_lithuania_units.txt`, new file):
    light cavalry, small forest/woods combat bonus, **fragile** in pitched battle (extra casualties),
    `levy = yes`.
  - Levy `levy_lithuanian_cavalry` (`in_game/common/levies/000_RSF_lithuania_levies.txt`, new file):
    `allowed_pop_type = nobles`, cultures aukstaitian/samogitian, **size 0.15**, gated to Age 1.
    The `000_` filename sorts it above the generic noble levies so it wins the "pick-first" list.
  - Unlock advance `unlock_lithuanian_cavalry_advance` (`RSF_advances.txt`, `requires = horse_riding_advance`,
    `unlock_levy = levy_lithuanian_cavalry`) — like the English longbow advances, the levy is locked
    until researched.
  - Loc: `units_RSF_l_english.yml` (new) + advance loc in `advances_RSF_l_english.yml`.

*Tried and reverted:* a unique starting reform `lit_great_war_levy` (replacing patrimonialism with
+levy/+manpower and historical debuffs) — it made Lithuania win too easily, so it was dropped;
Lithuania keeps default `patrimonialism`.

*Currently disabled (commented out) pending testing:* a pre-built `sergeantry` in Vilnius
(would give Lithuania a small standing army at start, like ENG/FRA/CAS). Easy to enable if the
above proves too weak.

---

## 5. Baltic disease resistance
**Files:** `RSF_advances.txt`, `advances_RSF_l_english.yml`

New advance **`baltic_hardiness_advance`** (mirrors the nomads' Nomadic Legacy):
`rural_disease_resistance = 0.25`, age 1, `requires = agriculture_advance`,
`potential = { culture = { has_culture_group = culture_group:baltic_group } NOT = { culture = culture:german_baltic } }`
(native Balts only; excludes the German colonists).

---

## 6. Steppe hordes can no longer colonise (Siberia)
**File:** `RSF_advances.txt` (TRY_INJECT)

The Golden Horde was settler-colonising empty Siberia from 1337 (Ermak-style, ahistorical).
The click-to-colonise mechanic is gated by the `can_colonize` modifier, which is granted **only**
by the base `colonies` advance. We gate that advance away from hordes:

```
TRY_INJECT:colonies = {
    potential = {
        NOT = { government_type = government_type:steppe_horde }
    }
}
```

Steppe hordes can never research `colonies` → never get `can_colonize` → can't colonise.
(That advance grants nothing else, so there are no side effects.)

---

## 7. Romuva AI no longer force-converts its vassals
**File:** `in_game/common/country_interactions/enforce_religion.txt` (override)

The pagan Grand Duchy was famously tolerant and did not impose Romuva on its Orthodox/Ruthenian
subjects. We gate the interaction's AI weight so a **Romuva** overlord never chooses it:

```
ai_will_do = {
    if = {
        limit = {
            scope:actor = {
                at_war = no
                NOT = { religion = religion:romuva }   # pagan tolerance
            }
        }
        add = { value = 10 }
    }
}
```

AI-only (human players are unaffected). The restriction naturally lifts if Lithuania converts.

---

## 8. Independence-movement AI scoring rework
**Files:** `in_game/common/international_organizations/independence_movement.txt` (override),
`international_organizations_RSF_l_english.yml` (new file, two loc keys)

Previously uninvolved third parties (e.g. Serbia, Bulgaria, Wallachia) and tiny scared tributaries
piled into hopeless independence movements (e.g. Kyiv vs the Golden Horde). Reworked `ai_desire_to_join`:

- **Non-subjects of the target** get a flat **`NOT_FELLOW_SUBJECT = -100`**, and the "resentment of
  overlord" (`OPINION_OF_TARGET`) is moved inside the co-subject branch — outsiders have no stake.
- **Co-subjects allied with the rebel leader** get **`ALLIED_WITH_LEADER = +50`** (committed
  co-conspirators).
- **Relative-strength "fear"** amplified ~×5 (range ≈ −250…+50) so hopeless, badly-outmatched
  movements are strongly deterred; **loyalty weight** softened (×5 → ×3).

Net: third parties stay out, scared minors stay out until a coalition is genuinely strong,
committed allied co-subjects join — much closer to plausible behaviour.

---

## Quick file index

| Area | New files | Edited / overridden base or setup files |
|---|---|---|
| Succession | — | `setup/start/10_countries.txt` |
| Boyar families | `dynasties_boyars_RSF_l_english.yml` | `setup/start/05_characters.txt` |
| LIT rulers | — | `setup/start/05_characters.txt` |
| LIT crusade | `unit_types/RSF_lithuania_units.txt`, `levies/000_RSF_lithuania_levies.txt`, `units_RSF_l_english.yml` | `RSF_advances.txt`, `advances_RSF_l_english.yml`, `setup/start/10_countries.txt`, `setup/start/07_cities_and_buildings.txt` (sergeantry, currently off) |
| Baltic | — | `RSF_advances.txt`, `advances_RSF_l_english.yml` |
| Horde colonisation | — | `RSF_advances.txt` (TRY_INJECT) |
| Romuva tolerance | — | `country_interactions/enforce_religion.txt` (override) |
| Independence movement | `international_organizations_RSF_l_english.yml` | `international_organizations/.../independence_movement.txt` (override) |

Happy to adjust values, split these into separate optional modules, or convert the base-file
overrides (sections 6–8) into whatever form fits the mod best.
