-- Encaissements par mois, mode de remboursement et type de prêt
select
    date_trunc('month', r.DT_REMBOURSEMENT)           as DT_MOIS,
    m.LB_MODE_REMBOURSEMENT,
    p.LB_TYPE_PRET,
    count(*)                                          as NB_REMBOURSEMENTS,
    count(distinct r.ID_PRET)                         as NB_PRETS,
    sum(r.MT_REMBOURSE)                               as MT_ENCAISSE,
    sum(r.MT_CAPITAL_PAYE)                            as MT_CAPITAL_ENCAISSE,
    sum(r.MT_INTERET_PAYE)                            as MT_INTERETS_ENCAISSES,
    round(sum(r.MT_INTERET_PAYE) / nullif(sum(r.MT_REMBOURSE), 0), 4) as TX_PART_INTERETS
from {{ ref('fct_remboursement') }} r
inner join {{ ref('fct_pret') }} p                on p.ID_PRET = r.ID_PRET
left join {{ ref('dim_mode_remboursement') }} m   on m.CD_MODE_REMBOURSEMENT = r.CD_MODE_REMBOURSEMENT
group by all
