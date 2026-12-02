{{ config(severity = 'warn') }}

-- L'échéance calculée doit correspondre aux remboursements réellement observés
select r.ID_REMBOURSEMENT, r.MT_REMBOURSE, p.MT_ECHEANCE_THEORIQUE
from {{ ref('fct_remboursement') }} r
join {{ ref('fct_pret') }} p on p.ID_PRET = r.ID_PRET
where abs(r.MT_REMBOURSE - p.MT_ECHEANCE_THEORIQUE) > 0.05
