-- Aucune ligne ne doit se perdre : Bronze = Silver (acceptées) + rejets
with comptes as (
    select 'TB_EMPRUNTEUR' as t,
        (select count(*) from {{ source('bronze', 'TB_EMPRUNTEUR') }}) as bronze,
        (select count(*) from {{ ref('stg_emprunteur') }})             as silver,
        (select count(*) from {{ ref('rej_emprunteur') }})             as rejets
    union all
    select 'TB_PRET',
        (select count(*) from {{ source('bronze', 'TB_PRET') }}),
        (select count(*) from {{ ref('stg_pret') }}),
        (select count(*) from {{ ref('rej_pret') }})
    union all
    select 'TB_REMBOURSEMENT',
        (select count(*) from {{ source('bronze', 'TB_REMBOURSEMENT') }}),
        (select count(*) from {{ ref('stg_remboursement') }}),
        (select count(*) from {{ ref('rej_remboursement') }})
)

select * from comptes where bronze <> silver + rejets
