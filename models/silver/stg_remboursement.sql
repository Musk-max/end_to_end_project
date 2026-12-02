-- Remboursements acceptés (sans motif de rejet, dédoublonnés). Règles : voir int_remboursement_controle.
select
    ID_REMBOURSEMENT,
    DT_REMBOURSEMENT,
    MT_REMBOURSE,
    MT_CAPITAL_PAYE,
    MT_INTERET_PAYE,
    CD_MODE_REMBOURSEMENT,
    ID_PRET
from {{ ref('int_remboursement_controle') }}
where array_size(LST_MOTIFS_REJET) = 0
