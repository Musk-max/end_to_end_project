-- Garde-fou contre un mauvais parsing de date (ex. '02/04/16' lu en an 0016)
select 'pret' as source, ID_PRET as id, DT_PRET as dt
from {{ ref('stg_pret') }}
where DT_PRET < '2000-01-01' or DT_PRET > current_date()
union all
select 'remboursement', ID_REMBOURSEMENT, DT_REMBOURSEMENT
from {{ ref('stg_remboursement') }}
where DT_REMBOURSEMENT < '2000-01-01' or DT_REMBOURSEMENT > current_date()
union all
select 'naissance', ID_EMPRUNTEUR, DT_NAISSANCE_EMPRUNTEUR
from {{ ref('stg_emprunteur') }}
where DT_NAISSANCE_EMPRUNTEUR < '1900-01-01' or DT_NAISSANCE_EMPRUNTEUR > current_date()
