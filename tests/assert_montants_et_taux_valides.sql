-- Montants strictement positifs, taux et durées dans des bornes réalistes
select ID_PRET, MT_PRET, TX_INTERET_PRET, NB_DUREE_REMBOURSEMENT_MOIS
from {{ ref('stg_pret') }}
where MT_PRET <= 0
   or TX_INTERET_PRET < 0 or TX_INTERET_PRET > 25
   or NB_DUREE_REMBOURSEMENT_MOIS <= 0 or NB_DUREE_REMBOURSEMENT_MOIS > 480
