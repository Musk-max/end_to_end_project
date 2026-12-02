-- Contrôle qualité des remboursements : parsing + motifs de rejet + détection des doublons
with source as (
    select * from {{ source('bronze', 'TB_REMBOURSEMENT') }}
),

parsed as (
    select
        ID_REMBOURSEMENT      as SRC_ID_REMBOURSEMENT,
        DT_REMBOURSEMENT      as SRC_DT_REMBOURSEMENT,
        MT_REMBOURSE          as SRC_MT_REMBOURSE,
        MT_CAPITAL_PAYE       as SRC_MT_CAPITAL_PAYE,
        MT_INTERET_PAYE       as SRC_MT_INTERET_PAYE,
        CD_MODE_REMBOURSEMENT as SRC_CD_MODE_REMBOURSEMENT,
        ID_PRET               as SRC_ID_PRET,

        {{ clean_id('ID_REMBOURSEMENT') }}         as ID_REMBOURSEMENT,
        {{ parse_date('DT_REMBOURSEMENT') }}       as DT_REMBOURSEMENT,
        {{ parse_number('MT_REMBOURSE') }}         as MT_REMBOURSE,
        {{ parse_number('MT_CAPITAL_PAYE') }}      as MT_CAPITAL_PAYE,
        {{ parse_number('MT_INTERET_PAYE') }}      as MT_INTERET_PAYE,
        {{ clean_code('CD_MODE_REMBOURSEMENT') }}  as CD_MODE_REMBOURSEMENT,
        {{ clean_id('ID_PRET') }}                  as ID_PRET
    from source
),

controle as (
    select
        p.*,
        array_construct_compact(
            {{ controle_valeur('p.SRC_ID_REMBOURSEMENT', 'p.ID_REMBOURSEMENT', 'ID_REMBOURSEMENT') }},
            {{ controle_valeur('p.SRC_DT_REMBOURSEMENT', 'p.DT_REMBOURSEMENT', 'DT_REMBOURSEMENT') }},
            iff(p.DT_REMBOURSEMENT > current_date(), 'DT_REMBOURSEMENT_FUTURE', null),
            iff(p.DT_REMBOURSEMENT < pr.DT_PRET, 'DT_REMBOURSEMENT_ANTERIEURE_AU_PRET', null),
            {{ controle_valeur('p.SRC_MT_REMBOURSE', 'p.MT_REMBOURSE', 'MT_REMBOURSE') }},
            {{ controle_valeur('p.SRC_MT_CAPITAL_PAYE', 'p.MT_CAPITAL_PAYE', 'MT_CAPITAL') }},
            {{ controle_valeur('p.SRC_MT_INTERET_PAYE', 'p.MT_INTERET_PAYE', 'MT_INTERET') }},
            iff(p.MT_REMBOURSE <= 0 or p.MT_CAPITAL_PAYE < 0 or p.MT_INTERET_PAYE < 0, 'MONTANT_NEGATIF', null),
            iff(abs(p.MT_REMBOURSE - (p.MT_CAPITAL_PAYE + p.MT_INTERET_PAYE)) > 0.01, 'MONTANTS_INCOHERENTS', null),
            iff(p.CD_MODE_REMBOURSEMENT is null, 'MODE_REMBOURSEMENT_MANQUANT',
                iff(m.CD_MODE_REMBOURSEMENT is null, 'MODE_REMBOURSEMENT_INCONNU', null)),
            -- un remboursement d'un prêt rejeté est rejeté aussi (rejet en cascade)
            iff(p.ID_PRET is null, 'PRET_MANQUANT',
                iff(pr.ID_PRET is null, 'PRET_INCONNU_OU_REJETE', null))
        ) as LST_ERREURS
    from parsed p
    left join {{ ref('stg_mode_remboursement') }} m  on m.CD_MODE_REMBOURSEMENT = p.CD_MODE_REMBOURSEMENT
    left join {{ ref('stg_pret') }}               pr on pr.ID_PRET              = p.ID_PRET
),

dedup as (
    select
        *,
        row_number() over (
            partition by ID_REMBOURSEMENT
            order by array_size(LST_ERREURS), DT_REMBOURSEMENT desc nulls last, SRC_MT_REMBOURSE
        ) as NUM_OCCURRENCE
    from controle
),

final as (
    select
        *,
        iff(ID_REMBOURSEMENT is not null and NUM_OCCURRENCE > 1,
            array_append(LST_ERREURS, 'DOUBLON'),
            LST_ERREURS) as LST_MOTIFS_REJET
    from dedup
)

select
    *,
    nullif(array_to_string(LST_MOTIFS_REJET, ', '), '') as LB_MOTIFS_REJET
from final
