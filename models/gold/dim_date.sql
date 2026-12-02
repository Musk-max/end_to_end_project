-- Calendrier couvrant toutes les dates de prêts et de remboursements
with bornes as (
    select
        date_trunc('year', min(d))                    as dt_min,
        last_day(dateadd('year', 1, max(d)), 'year')  as dt_max
    from (
        select DT_PRET as d from {{ ref('stg_pret') }}
        union all
        select DT_REMBOURSEMENT from {{ ref('stg_remboursement') }}
    )
),

jours as (
    select dateadd('day', row_number() over (order by seq4()) - 1, b.dt_min) as DT_JOUR, b.dt_max
    from table(generator(rowcount => 20000)), bornes b
)

select
    DT_JOUR,
    to_number(to_char(DT_JOUR, 'YYYYMMDD'))  as ID_DATE,
    year(DT_JOUR)                            as NB_ANNEE,
    quarter(DT_JOUR)                         as NB_TRIMESTRE,
    month(DT_JOUR)                           as NB_MOIS,
    to_char(DT_JOUR, 'YYYY-MM')              as LB_ANNEE_MOIS,
    decode(month(DT_JOUR),
        1, 'Janvier', 2, 'Février', 3, 'Mars', 4, 'Avril', 5, 'Mai', 6, 'Juin',
        7, 'Juillet', 8, 'Août', 9, 'Septembre', 10, 'Octobre', 11, 'Novembre', 12, 'Décembre'
    )                                        as LB_MOIS,
    dayofweekiso(DT_JOUR)                    as NB_JOUR_SEMAINE,
    decode(dayofweekiso(DT_JOUR),
        1, 'Lundi', 2, 'Mardi', 3, 'Mercredi', 4, 'Jeudi', 5, 'Vendredi', 6, 'Samedi', 7, 'Dimanche'
    )                                        as LB_JOUR_SEMAINE,
    dayofweekiso(DT_JOUR) >= 6               as FL_WEEK_END
from jours
where DT_JOUR <= dt_max
