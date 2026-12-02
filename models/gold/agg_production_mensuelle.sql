-- Production de crédits par mois et par type de prêt
select
    date_trunc('month', DT_PRET)                 as DT_MOIS,
    CD_TYPE_PRET,
    LB_TYPE_PRET,
    count(*)                                     as NB_PRETS,
    sum(MT_PRET)                                 as MT_PRODUCTION,
    round(avg(MT_PRET), 2)                       as MT_PRET_MOYEN,
    round(sum(MT_PRET * TX_INTERET_PRET) / nullif(sum(MT_PRET), 0), 4) as TX_INTERET_MOYEN_PONDERE,
    round(avg(NB_DUREE_REMBOURSEMENT_MOIS), 1)   as NB_DUREE_MOYENNE_MOIS,
    count_if(FL_IMPAYE)                          as NB_PRETS_IMPAYES,
    round(count_if(FL_IMPAYE) / count(*), 4)     as TX_IMPAYE
from {{ ref('fct_pret') }}
group by all
