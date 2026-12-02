{% docs __overview__ %}
# iPret — entrepôt de données des prêts

Projet dbt sur Snowflake (base `IPRET`) organisé en **architecture médaillon**.

| Couche | Schéma | Contenu |
|---|---|---|
| **Bronze** | `BRONZE` | Tables brutes `TB_*` chargées hors dbt, toutes les colonnes en TEXT |
| **Silver** | `SILVER` | `stg_*` : données typées, nettoyées, dédoublonnées · `ref_*` : référentiels internes (seeds) |
| **Qualité** | `QUALITE` | `int_*_controle` : diagnostic ligne à ligne · `rej_*` : lignes rejetées · `ctl_*` : bilans |
| **Gold** | `GOLD` | Modèle en étoile (`dim_*`, `fct_*`) et agrégats (`agg_*`) pour la BI |

## Flux

```
TB_EMPRUNTEUR ─► int_emprunteur_controle ─┬► stg_emprunteur ─► dim_emprunteur
                                          └► rej_emprunteur
TB_PRET ───────► int_pret_controle ───────┬► stg_pret ─────────► fct_pret ─► agg_*
                                          └► rej_pret
TB_REMBOURSEMENT ► int_remboursement_controle ┬► stg_remboursement ► fct_remboursement
                                              └► rej_remboursement
```

## Règles de qualité
- **Rejet (bloquant)** : identifiant, date ou montant manquant ou invalide, valeur hors bornes,
  code référentiel inconnu, clé étrangère absente du Silver (rejet en cascade),
  montants incohérents, doublon. La ligne brute est conservée dans `rej_*` avec ses motifs.
- **Anomalie (non bloquante)** : civilité, nom, prénom, email, code postal manquant ou invalide.
  La ligne est gardée ; la valeur vaut NULL en Silver et « Non renseigné » en Gold.
- Bronze = Silver + rejets (test `assert_conservation_des_lignes`).

## Conventions de nommage des colonnes
| Préfixe | Signification | Exemple |
|---|---|---|
| `ID_` | identifiant | `ID_PRET` |
| `CD_` | code | `CD_TYPE_PRET` |
| `LB_` | libellé | `LB_TYPE_PRET` |
| `DT_` | date | `DT_PRET` |
| `MT_` | montant en euros | `MT_PRET` |
| `TX_` | taux | `TX_INTERET_PRET` |
| `NB_` | nombre / quantité | `NB_ECHEANCES_TOTAL` |
| `FL_` | indicateur booléen | `FL_IMPAYE` |
| `LST_` | liste (ARRAY) | `LST_MOTIFS_REJET` |
| `SRC_` | valeur brute Bronze avant nettoyage | `SRC_MT_PRET` |

## Points d'attention
- Les remboursements ne couvrent qu'une fenêtre récente (août–sept. 2026). L'encours
  (`MT_CAPITAL_RESTANT_DU`) est donc **théorique**, calculé par le tableau d'amortissement.
- Date d'arrêté : variable `date_arrete` (`dbt build --vars '{date_arrete: "2026-06-30"}'`),
  par défaut la dernière date de remboursement connue.
{% enddocs %}
