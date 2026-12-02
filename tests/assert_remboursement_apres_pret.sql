{{ config(severity = 'warn') }}

-- Un remboursement ne doit pas précéder la date d'octroi du prêt
select r.ID_REMBOURSEMENT, r.DT_REMBOURSEMENT, p.DT_PRET
from {{ ref('stg_remboursement') }} r
join {{ ref('stg_pret') }} p on p.ID_PRET = r.ID_PRET
where r.DT_REMBOURSEMENT < p.DT_PRET
