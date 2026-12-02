-- Portefeuille et risque par segment, à la date d'arrêté
-- Grain : type de prêt x région x type d'emprunteur x tranche d'âge
select
    p.LB_TYPE_PRET,
    e.LB_REGION,
    e.LB_TYPE_EMPRUNTEUR,
    e.LB_TRANCHE_AGE,
    any_value(p.DT_ARRETE)                                       as DT_ARRETE,

    -- production
    count(*)                                                     as NB_PRETS,
    sum(p.MT_PRET)                                               as MT_PRODUCTION,
    round(sum(p.MT_PRET * p.TX_INTERET_PRET) / nullif(sum(p.MT_PRET), 0), 4) as TX_INTERET_MOYEN_PONDERE,

    -- encours
    count_if(p.FL_ACTIF)                                         as NB_PRETS_ACTIFS,
    sum(p.MT_CAPITAL_RESTANT_DU)                                 as MT_ENCOURS,

    -- risque
    count_if(p.FL_IMPAYE)                                        as NB_PRETS_IMPAYES,
    sum(iff(p.FL_IMPAYE, p.MT_CAPITAL_RESTANT_DU, 0))            as MT_ENCOURS_IMPAYE,
    round(count_if(p.FL_IMPAYE) / count(*), 4)                   as TX_IMPAYE_NOMBRE,
    round(sum(iff(p.FL_IMPAYE, p.MT_CAPITAL_RESTANT_DU, 0))
          / nullif(sum(p.MT_CAPITAL_RESTANT_DU), 0), 4)          as TX_IMPAYE_ENCOURS
from {{ ref('fct_pret') }} p
inner join {{ ref('dim_emprunteur') }} e on e.ID_EMPRUNTEUR = p.ID_EMPRUNTEUR
group by p.LB_TYPE_PRET, e.LB_REGION, e.LB_TYPE_EMPRUNTEUR, e.LB_TRANCHE_AGE
