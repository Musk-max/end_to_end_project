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
| `prod`, **ou** environnement dbt Cloud de type *Production* (hors job de CI) | `SILVER`, `GOLD`, `QUALITE` | job de production dbt Cloud |
| autre (dev, CI) | `<schéma du target>_SILVER`, `_GOLD`, `_QUALITE` | ex. `DBT_MUSKMAX_GOLD`, `DBT_CLOUD_PR_12_GOLD` |

La production est détectée par `target.name == 'prod'` ou par les variables dbt Cloud
`DBT_CLOUD_ENVIRONMENT_TYPE = prod` et `DBT_CLOUD_INVOCATION_CONTEXT <> ci` (macro `is_production`).

Un build de développement n'écrase donc jamais la production.

## dbt Cloud
1. **Connexion Snowflake** : compte `MMUQEXL-TP57217`, base `IPRET`, warehouse `COMPUTE_WH`.
   Utiliser de préférence un utilisateur de service dédié (rôle limité, authentification par clé) plutôt qu'`ACCOUNTADMIN`.
2. **Dépôt** : connecter le dépôt GitHub du projet.
3. **Environnement de développement** : identifiants personnels, schéma `DBT_<PRENOM>`.
4. **Environnement de production** (deployment) : **Target name = `prod`** (obligatoire pour écrire dans SILVER / GOLD), schéma par défaut `ANALYTICS`.
5. **Jobs** : voir « Orchestration » ci-dessous.

## Orchestration des jobs dbt Cloud
```
Talend (chargement BRONZE, ~05h45 UTC)
   └─► build_ipret (prod)   dbt source freshness → dbt build → docs
            └─► (si échec) notification e-mail
Pull request GitHub
   └─► ci_ipret (CI)        dbt build --select state:modified+  (schéma DBT_CLOUD_PR_*)
```

| Job | Environnement | Déclencheur | Commandes | Options |
|---|---|---|---|---|
| `build_ipret` | Production (`prod`) | Planifié `0 6 * * *` (UTC, 7 h Paris l'hiver / 8 h l'été) ou appel API par Talend | `dbt source freshness` puis `dbt build` | Generate docs on run, notification sur échec |
| `ci_ipret` | CI (deployment, target `ci`) | Run on pull requests | `dbt build --select state:modified+` | Defer to Production |
| `full_refresh_ipret` (optionnel) | Production | Manuel | `dbt build --full-refresh` | — |

- **Fraîcheur des sources** (`models/bronze/sources.yml`) : alerte si une table Bronze n'a pas été
  modifiée depuis 26 h, **erreur au-delà de 50 h → le `dbt build` n'est pas lancé**.
  Basée sur la date de modification Snowflake (pas de colonne de chargement).
- **Ordre** : dans un job, les commandes s'exécutent dans l'ordre et le job s'arrête à la
  première en erreur. Un test en `error` arrête aussi les modèles qui en dépendent (`dbt build`).
- **Notifications** : Account settings → Notifications → e-mail sur « Fails » pour `build_ipret`.

### Déclencher le job depuis Talend (recommandé plutôt qu'un horaire fixe)
En fin de job Talend (composant `tRESTClient` ou `tSystem`), appeler l'API dbt Cloud avec un
**service token** (Account settings → Service tokens, permission « Job Runner ») :
```bash
curl -X POST "https://<ACCESS_URL>/api/v2/accounts/<ACCOUNT_ID>/jobs/<JOB_ID>/run/" \
     -H "Authorization: Token <SERVICE_TOKEN>" \
     -H "Content-Type: application/json" \
     -d '{"cause": "Chargement Talend terminé"}'
```
`ACCOUNT_ID` et `JOB_ID` figurent dans l'URL du job. Le token se stocke dans le contexte Talend,
jamais dans ce dépôt.

## Tableau de bord Power BI (`powerbi/iPret.pbip`)
Projet Power BI au format texte (PBIP : modèle TMDL + rapport PBIR), versionnable dans Git.
Ouvrir `powerbi/iPret.pbip` avec Power BI Desktop, puis **Accueil → Actualiser** et saisir
les identifiants Snowflake (jamais stockés dans le dépôt).

- **Modèle en étoile** (import) : `Prêts` et `Remboursements` reliés à `Calendrier`,
  `Emprunteurs`, `Type de prêt`, `Mode de remboursement` + tables `Contrôle chargement` /
  `Contrôle motifs` (schéma QUALITE). Pas de nom, prénom ni e-mail importés.
- **Paramètres** (Transformer les données → Gérer les paramètres) : serveur, warehouse,
  base, rôle Snowflake.
- **Pages** : Synthèse, Portefeuille, Encaissements, Qualité des données.
- Mesures DAX principales : `Production`, `Encours`, `Taux impayé (encours)`,
  `Taux moyen pondéré`, `Encaissements`, `Taux de rejet global`.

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
