-- Contrôle qualité des prêts : parsing + motifs de rejet + détection des doublons
with source as (
    select * from {{ source('bronze', 'TB_PRET') }}
),

parsed as (
    select
        ID_PRET                      as SRC_ID_PRET,
        DT_PRET                      as SRC_DT_PRET,
        MT_PRET                      as SRC_MT_PRET,
        NB_DUREE_REMBOURSEMENT       as SRC_NB_DUREE_REMBOURSEMENT,
        TX_INTERET_PRET              as SRC_TX_INTERET_PRET,
        CD_TYPE_PRET                 as SRC_CD_TYPE_PRET,
        ID_EMPRUNTEUR                as SRC_ID_EMPRUNTEUR,
        CD_STATUT_PRET               as SRC_CD_STATUT_PRET,
        CD_PERIODICITE_REMBOURSEMENT as SRC_CD_PERIODICITE_REMBOURSEMENT,

        {{ clean_id('ID_PRET') }}                                 as ID_PRET,
        {{ parse_date('DT_PRET') }}                               as DT_PRET,
        {{ parse_number('MT_PRET') }}                             as MT_PRET,
        try_to_number({{ clean_text('NB_DUREE_REMBOURSEMENT') }}) as NB_DUREE_REMBOURSEMENT_MOIS,
        {{ parse_number('TX_INTERET_PRET', 9, 4) }}               as TX_INTERET_PRET,
        {{ clean_code('CD_TYPE_PRET') }}                          as CD_TYPE_PRET,
        {{ clean_id('ID_EMPRUNTEUR') }}                           as ID_EMPRUNTEUR,
        {{ clean_code('CD_STATUT_PRET') }}                        as CD_STATUT_PRET,
        {{ clean_code('CD_PERIODICITE_REMBOURSEMENT') }}          as CD_PERIODICITE_REMBOURSEMENT
    from source
),

controle as (
    select
        p.*,
        array_construct_compact(
            {{ controle_valeur('p.SRC_ID_PRET', 'p.ID_PRET', 'ID_PRET') }},
            {{ controle_valeur('p.SRC_DT_PRET', 'p.DT_PRET', 'DT_PRET') }},
            iff(p.DT_PRET < '2000-01-01' or p.DT_PRET > current_date(), 'DT_PRET_HORS_BORNES', null),
            {{ controle_valeur('p.SRC_MT_PRET', 'p.MT_PRET', 'MT_PRET') }},
            iff(p.MT_PRET <= 0, 'MT_PRET_NEGATIF_OU_NUL', null),
            {{ controle_valeur('p.SRC_TX_INTERET_PRET', 'p.TX_INTERET_PRET', 'TX_INTERET') }},
            iff(p.TX_INTERET_PRET < 0 or p.TX_INTERET_PRET > 25, 'TX_INTERET_HORS_BORNES', null),
            {{ controle_valeur('p.SRC_NB_DUREE_REMBOURSEMENT', 'p.NB_DUREE_REMBOURSEMENT_MOIS', 'DUREE') }},
            iff(p.NB_DUREE_REMBOURSEMENT_MOIS <= 0 or p.NB_DUREE_REMBOURSEMENT_MOIS > 480, 'DUREE_HORS_BORNES', null),
            iff(p.CD_TYPE_PRET is null, 'TYPE_PRET_MANQUANT',
                iff(tp.CD_TYPE_PRET is null, 'TYPE_PRET_INCONNU', null)),
            iff(p.CD_STATUT_PRET is null, 'STATUT_PRET_MANQUANT',
                iff(sp.CD_STATUT_PRET is null, 'STATUT_PRET_INCONNU', null)),
            iff(p.CD_PERIODICITE_REMBOURSEMENT is null, 'PERIODICITE_MANQUANTE',
                iff(per.CD_PERIODICITE_REMBOURSEMENT is null, 'PERIODICITE_INCONNUE', null)),
            -- intégrité référentielle : l'emprunteur doit exister ET avoir été accepté
            iff(p.ID_EMPRUNTEUR is null, 'EMPRUNTEUR_MANQUANT',
                iff(e.ID_EMPRUNTEUR is null, 'EMPRUNTEUR_INCONNU_OU_REJETE', null))
        ) as LST_ERREURS
    from parsed p
    left join {{ ref('stg_type_pret') }}                 tp  on tp.CD_TYPE_PRET   = p.CD_TYPE_PRET
    left join {{ ref('stg_statut_pret') }}               sp  on sp.CD_STATUT_PRET = p.CD_STATUT_PRET
    left join {{ ref('stg_periodicite_remboursement') }} per on per.CD_PERIODICITE_REMBOURSEMENT = p.CD_PERIODICITE_REMBOURSEMENT
    left join {{ ref('stg_emprunteur') }}                e   on e.ID_EMPRUNTEUR   = p.ID_EMPRUNTEUR
),

dedup as (
    select
        *,
        row_number() over (
            partition by ID_PRET
            order by array_size(LST_ERREURS), DT_PRET desc nulls last, SRC_MT_PRET
        ) as NUM_OCCURRENCE
    from controle
),

final as (
    select
        *,
        iff(ID_PRET is not null and NUM_OCCURRENCE > 1,
            array_append(LST_ERREURS, 'DOUBLON'),
            LST_ERREURS) as LST_MOTIFS_REJET
    from dedup
)

select
    *,
    nullif(array_to_string(LST_MOTIFS_REJET, ', '), '') as LB_MOTIFS_REJET
from final
