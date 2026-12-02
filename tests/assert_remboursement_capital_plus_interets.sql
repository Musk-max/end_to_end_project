-- Le montant remboursé doit être égal à capital + intérêts (tolérance d'un centime)
select *
from {{ ref('stg_remboursement') }}
where abs(MT_REMBOURSE - (MT_CAPITAL_PAYE + MT_INTERET_PAYE)) > 0.01
