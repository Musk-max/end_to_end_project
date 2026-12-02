-- Grain : 1 ligne par remboursement
select
    r.ID_REMBOURSEMENT,
    r.ID_PRET,
    p.ID_EMPRUNTEUR,
    r.DT_REMBOURSEMENT,
    to_number(to_char(r.DT_REMBOURSEMENT, 'YYYYMMDD'))   as ID_DATE_REMBOURSEMENT,
    r.CD_MODE_REMBOURSEMENT,
    p.CD_TYPE_PRET,
    r.MT_REMBOURSE,
    r.MT_CAPITAL_PAYE,
    r.MT_INTERET_PAYE,
    datediff('month', p.DT_PRET, r.DT_REMBOURSEMENT)     as NB_MOIS_DEPUIS_PRET
from {{ ref('stg_remboursement') }} r
inner join {{ ref('stg_pret') }} p on p.ID_PRET = r.ID_PRET
