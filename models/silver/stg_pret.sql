-- Prêts acceptés (sans motif de rejet, dédoublonnés). Règles : voir int_pret_controle.
select
    ID_PRET,
    DT_PRET,
    MT_PRET,
    NB_DUREE_REMBOURSEMENT_MOIS,
    TX_INTERET_PRET,
    CD_TYPE_PRET,
    ID_EMPRUNTEUR,
    CD_STATUT_PRET,
    CD_PERIODICITE_REMBOURSEMENT
from {{ ref('int_pret_controle') }}
where array_size(LST_MOTIFS_REJET) = 0
