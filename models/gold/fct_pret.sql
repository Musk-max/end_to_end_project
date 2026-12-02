-- Grain : 1 ligne par prêt
with pret as (
    select * from {{ ref('stg_pret') }}
),

remb as (
    select
        ID_PRET,
        count(*)               as NB_REMBOURSEMENTS,
        sum(MT_REMBOURSE)      as MT_TOTAL_REMBOURSE,
        sum(MT_CAPITAL_PAYE)   as MT_CAPITAL_REMBOURSE,
        sum(MT_INTERET_PAYE)   as MT_INTERETS_PAYES,
        min(DT_REMBOURSEMENT)  as DT_PREMIER_REMBOURSEMENT,
        max(DT_REMBOURSEMENT)  as DT_DERNIER_REMBOURSEMENT
    from {{ ref('stg_remboursement') }}
    group by ID_PRET
),

enrichi as (
    select
        pret.*,
        tp.LB_TYPE_PRET,
        sp.LB_STATUT_PRET,
        per.LB_PERIODICITE_REMBOURSEMENT,
        per.NB_ECHEANCES_PAR_AN,
        (pret.NB_DUREE_REMBOURSEMENT_MOIS * per.NB_ECHEANCES_PAR_AN / 12)::number(5, 0) as NB_ECHEANCES_TOTAL,
        pret.TX_INTERET_PRET / 100 / per.NB_ECHEANCES_PAR_AN             as TX_PERIODIQUE
    from pret
    left join {{ ref('stg_type_pret') }}                 tp  on tp.CD_TYPE_PRET   = pret.CD_TYPE_PRET
    left join {{ ref('stg_statut_pret') }}               sp  on sp.CD_STATUT_PRET = pret.CD_STATUT_PRET
    left join {{ ref('stg_periodicite_remboursement') }} per on per.CD_PERIODICITE_REMBOURSEMENT = pret.CD_PERIODICITE_REMBOURSEMENT
),

calcule as (
    select
        enrichi.*,
        -- annuité constante : M * r / (1 - (1 + r)^-n)
        -- power() renvoie un FLOAT : on repasse en NUMBER(18,2) pour les montants
        round(
            iff(TX_PERIODIQUE = 0,
                MT_PRET / NB_ECHEANCES_TOTAL,
                MT_PRET * TX_PERIODIQUE / (1 - power(1 + TX_PERIODIQUE, -NB_ECHEANCES_TOTAL))
            ), 2)::number(18, 2)                                      as MT_ECHEANCE_THEORIQUE
    from enrichi
),

-- Date d'arrêté : variable dbt `date_arrete`, sinon dernière date de remboursement connue
--   dbt build --vars '{date_arrete: "2026-06-30"}'
arrete as (
    {% if var('date_arrete', none) %}
    select '{{ var("date_arrete") }}'::date as DT_ARRETE
    {% else %}
    select max(DT_REMBOURSEMENT) as DT_ARRETE from {{ ref('stg_remboursement') }}
    {% endif %}
),

echeancier as (
    select
        calcule.*,
        a.DT_ARRETE,
        -- échéance j tombe à j x (12 / échéances par an) mois après la date du prêt
        least(greatest(
            floor(datediff('month', DT_PRET, a.DT_ARRETE) * NB_ECHEANCES_PAR_AN / 12), 0
        ), NB_ECHEANCES_TOTAL)::number(5, 0)                          as NB_ECHEANCES_ECHUES
    from calcule
    cross join arrete a
)

select
    c.ID_PRET,
    c.ID_EMPRUNTEUR,
    c.DT_PRET,
    to_number(to_char(c.DT_PRET, 'YYYYMMDD'))                         as ID_DATE_PRET,
    dateadd('month', c.NB_DUREE_REMBOURSEMENT_MOIS, c.DT_PRET)        as DT_FIN_PREVUE,

    c.CD_TYPE_PRET,
    c.LB_TYPE_PRET,
    c.CD_STATUT_PRET,
    c.LB_STATUT_PRET,
    c.CD_STATUT_PRET = 'SP003'                                        as FL_IMPAYE,
    c.CD_PERIODICITE_REMBOURSEMENT,
    c.LB_PERIODICITE_REMBOURSEMENT,

    -- caractéristiques du prêt
    c.MT_PRET,
    c.TX_INTERET_PRET,
    c.NB_DUREE_REMBOURSEMENT_MOIS,
    c.NB_ECHEANCES_PAR_AN,
    c.NB_ECHEANCES_TOTAL,
    c.MT_ECHEANCE_THEORIQUE,
    round(c.MT_ECHEANCE_THEORIQUE * c.NB_ECHEANCES_TOTAL, 2)             as MT_TOTAL_DU_THEORIQUE,
    round(c.MT_ECHEANCE_THEORIQUE * c.NB_ECHEANCES_TOTAL - c.MT_PRET, 2) as MT_COUT_TOTAL_CREDIT,

    -- situation théorique à la date d'arrêté (tableau d'amortissement)
    c.DT_ARRETE,
    c.NB_ECHEANCES_ECHUES,
    c.NB_ECHEANCES_TOTAL - c.NB_ECHEANCES_ECHUES                      as NB_ECHEANCES_RESTANTES,
    c.CD_STATUT_PRET <> 'SP002'
        and c.NB_ECHEANCES_ECHUES < c.NB_ECHEANCES_TOTAL              as FL_ACTIF,
    -- CRD après j échéances = M x ((1+r)^n - (1+r)^j) / ((1+r)^n - 1) ; 0 si soldé
    (case
        when c.CD_STATUT_PRET = 'SP002'                    then 0
        when c.NB_ECHEANCES_ECHUES >= c.NB_ECHEANCES_TOTAL then 0
        when c.TX_PERIODIQUE = 0
            then round(c.MT_PRET * (c.NB_ECHEANCES_TOTAL - c.NB_ECHEANCES_ECHUES) / c.NB_ECHEANCES_TOTAL, 2)
        else round(
            c.MT_PRET
            * (power(1 + c.TX_PERIODIQUE, c.NB_ECHEANCES_TOTAL) - power(1 + c.TX_PERIODIQUE, c.NB_ECHEANCES_ECHUES))
            / (power(1 + c.TX_PERIODIQUE, c.NB_ECHEANCES_TOTAL) - 1), 2)
    end)::number(18, 2)                                               as MT_CAPITAL_RESTANT_DU,

    -- âge de l'emprunteur à la souscription
    {{ age_at('e.DT_NAISSANCE_EMPRUNTEUR', 'c.DT_PRET') }}            as NB_AGE_EMPRUNTEUR_SOUSCRIPTION,

    -- remboursements observés
    coalesce(r.NB_REMBOURSEMENTS, 0)                                  as NB_REMBOURSEMENTS,
    coalesce(r.MT_TOTAL_REMBOURSE, 0)                                 as MT_TOTAL_REMBOURSE,
    coalesce(r.MT_CAPITAL_REMBOURSE, 0)                               as MT_CAPITAL_REMBOURSE,
    coalesce(r.MT_INTERETS_PAYES, 0)                                  as MT_INTERETS_PAYES,
    r.DT_PREMIER_REMBOURSEMENT,
    r.DT_DERNIER_REMBOURSEMENT
from echeancier c
left join remb r                         on r.ID_PRET = c.ID_PRET
left join {{ ref('stg_emprunteur') }} e  on e.ID_EMPRUNTEUR = c.ID_EMPRUNTEUR
