# iPret — entrepôt de données des prêts (dbt + Snowflake)

Architecture médaillon dans la base `IPRET` :

| Couche | Schéma | Contenu | Où |
|---|---|---|---|
| Bronze | `BRONZE` | Tables brutes `TB_*`, toutes en TEXT, chargées hors dbt | `models/bronze/sources.yml` |
| Silver | `SILVER` | 1 modèle `stg_*` par table : typé, nettoyé, dédoublonné | `models/silver/` |
| Gold | `GOLD` | Modèle en étoile + agrégats pour la BI | `models/gold/` |

## Silver — règles de nettoyage (`macros/cleaning.sql`)
- `clean_text` : trim ; `''`, `N/A`, `NULL`, `-` → NULL
- `parse_date` : formats `DD/MM/YYYY`, `YYYY-MM-DD`, `DD-MM-YYYY`, `DD.MM.YYYY`, `DD/MM/YY` (détectés par regex avant conversion)
- `parse_number` : `17 600,00`, `17600.00`, `6,71 %` → NUMBER
- Référentiels dédoublonnés (`dedup_referentiel`), prêts dédoublonnés sur `ID_PRET`
- Emprunteurs : civilité normalisée (`M.` / `Mme`), emails et codes postaux invalides → NULL

## Gestion des rejets (schéma `QUALITE`)
```
Bronze ─► int_<table>_controle  (valeurs brutes SRC_* + nettoyées + motifs)
            ├─► stg_<table>     lignes sans motif                 → SILVER
            └─► rej_<table>     valeurs brutes + LB_MOTIFS_REJET  → QUALITE
ctl_bilan_chargement : lignes lues / acceptées / rejetées / doublons par table
ctl_motifs           : nombre de lignes par motif
```
- **Rejet (bloquant)** : identifiant, date ou montant manquant/invalide, valeur hors bornes,
  code référentiel inconnu, clé étrangère absente du Silver (rejet en cascade), montants
  incohérents, **DOUBLON** (on garde l'occurrence la plus valide).
- **Anomalie (non bloquante)** : civilité, nom, prénom, email, code postal manquant/invalide
  → valeur à NULL en Silver, `'Non renseigné'` en Gold, ligne conservée (`LST_ANOMALIES`).
- Garde-fous : `assert_conservation_des_lignes` (Bronze = Silver + rejets),
  `assert_taux_rejet_acceptable` (alerte > 5 %), tests unitaires des règles
  (`models/silver/controle/_controle__unit_tests.yml`).

Consulter : `select * from IPRET.QUALITE.CTL_BILAN_CHARGEMENT;`

## Seeds — référentiels internes (`seeds/*.csv`, chargés dans `SILVER`)
| Seed | Rôle | Utilisé par |
|---|---|---|
| `ref_departement` | 101 départements → libellé + région | `dim_emprunteur` |
| `ref_periodicite_echeances` | périodicité → nb d'échéances / an | `stg_periodicite_remboursement` → `fct_pret` |
| `ref_tranche_age` | bornes des tranches d'âge | `dim_emprunteur` |

Pour modifier un référentiel : éditer le CSV, puis `dbt seed` (ou `dbt build`).

## Gold
- `dim_date`, `dim_emprunteur`, `dim_mode_remboursement`
- `fct_pret` (1 ligne par prêt) : échéance théorique (annuité constante), coût total du crédit, agrégats des remboursements observés
  + **encours théorique** à la date d'arrêté (`MT_CAPITAL_RESTANT_DU`, `NB_ECHEANCES_ECHUES`, `FL_ACTIF`)
- `fct_remboursement` (1 ligne par remboursement)
- `agg_production_mensuelle` : production par mois × type de prêt
- `agg_portefeuille_segment` : production, encours et impayés par type de prêt × région × type d'emprunteur × tranche d'âge
- `agg_encaissements_mensuels` : encaissements (capital / intérêts) par mois × mode × type de prêt

Date d'arrêté de l'encours : par défaut la dernière date de remboursement connue,
modifiable avec `dbt build --vars '{date_arrete: "2026-06-30"}'`.

> Les remboursements disponibles ne couvrent qu'une fenêtre récente (août–sept. 2026) :
> ne pas en déduire un capital restant dû.

## Environnements (macro `generate_schema_name`)
| Target dbt | Schémas utilisés | Usage |
|---|---|---|
| `prod` | `SILVER`, `GOLD`, `QUALITE` | job de production dbt Cloud |
| autre (dev, CI) | `<schéma du target>_SILVER`, `_GOLD`, `_QUALITE` | ex. `DBT_HERVE_GOLD`, `DBT_CLOUD_PR_12_GOLD` |

Un build de développement n'écrase donc jamais la production.

## dbt Cloud
1. **Connexion Snowflake** : compte `MMUQEXL-TP57217`, base `IPRET`, warehouse `COMPUTE_WH`.
   Utiliser de préférence un utilisateur de service dédié (rôle limité, authentification par clé) plutôt qu'`ACCOUNTADMIN`.
2. **Dépôt** : connecter le dépôt GitHub du projet.
3. **Environnement de développement** : identifiants personnels, schéma `DBT_<PRENOM>`.
4. **Environnement de production** (deployment) : **Target name = `prod`** (obligatoire pour écrire dans SILVER / GOLD), schéma par défaut `ANALYTICS`.
5. **Job de production** : `dbt build` (planifié, ex. chaque nuit) + « Generate docs on run ».
6. **Job de CI** (optionnel) : déclenché sur les pull requests, `dbt build --select state:modified+`.

## Commandes
```bash
dbt build                    # modèles + tests
dbt build -s silver          # une seule couche
dbt docs generate            # site statique dans target/
dbt docs serve --port 8080   # http://localhost:8080
```

## Tests unitaires (`dbt test --select "test_type:unit"`)
Données d'entrée fictives → résultat attendu, sans toucher aux vraies données.

| Test | Modèle | Ce qui est vérifié |
|---|---|---|
| `ut_referentiel_dedoublonnage` | `stg_type_pret` | doublons, trim/majuscules, codes vides écartés |
| `ut_periodicite_enrichie_par_seed` | `stg_periodicite_remboursement` | jointure avec le seed |
| `ut_pret_parsing_des_formats` | `int_pret_controle` | 5 formats de date, montants FR/US, taux avec % |
| `ut_pret_regles_de_rejet` | `int_pret_controle` | chaque motif de rejet, doublon |
| `ut_remboursement_regles_de_rejet` | `int_remboursement_controle` | incohérence, cascade, date |
| `ut_emprunteur_anomalies_et_rejets` | `int_emprunteur_controle` | anomalies vs rejets, Corse/DROM, doublon |
| `ut_fct_pret_echeance_et_encours` | `fct_pret` | annuité, coût, CRD, soldé/échu/futur, âge |
| `ut_dim_emprunteur_valeurs_manquantes` | `dim_emprunteur` | « Non renseigné », région, tranche d'âge |
| `ut_agg_production_mensuelle` | `agg_production_mensuelle` | taux pondéré, taux d'impayé |

Les montants doivent rester en `NUMBER(18,2)` : sur une colonne FLOAT, le comparateur
des tests unitaires ignore les écarts d'un centime.

## Documentation
- Page d'accueil : `models/docs/overview.md` (`__overview__`)
- Définitions des colonnes : `models/docs/colonnes.md`, une par colonne métier, réutilisée
  dans tous les YAML via `{{ doc('NOM_COLONNE') }}`. Modifier une définition la met à jour partout.
- `persist_docs` est activé : les descriptions sont aussi écrites en `COMMENT` dans Snowflake.
- Toute nouvelle colonne doit être déclarée dans le YAML de son modèle avec sa description.
