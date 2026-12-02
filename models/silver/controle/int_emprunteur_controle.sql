-- Contrôle qualité des emprunteurs : parsing + motifs de rejet (bloquants) + anomalies (non bloquantes)
with source as (
    select * from {{ source('bronze', 'TB_EMPRUNTEUR') }}
),

parsed as (
    select
        -- valeurs brutes conservées pour la table de rejets
        ID_EMPRUNTEUR           as SRC_ID_EMPRUNTEUR,
        LB_CIVILITE_EMPRUNTEUR  as SRC_LB_CIVILITE_EMPRUNTEUR,
        LB_NOM_EMPRUNTEUR       as SRC_LB_NOM_EMPRUNTEUR,
        LB_PRENOM_EMPRUNTEUR    as SRC_LB_PRENOM_EMPRUNTEUR,
        DT_NAISSANCE_EMPRUNTEUR as SRC_DT_NAISSANCE_EMPRUNTEUR,
        LB_EMAIL_EMPRUNTEUR     as SRC_LB_EMAIL_EMPRUNTEUR,
        CD_POSTAL_EMPRUNTEUR    as SRC_CD_POSTAL_EMPRUNTEUR,
        CD_TYPE_EMPRUNTEUR      as SRC_CD_TYPE_EMPRUNTEUR,
        CD_STATUT_EMPRUNTEUR    as SRC_CD_STATUT_EMPRUNTEUR,

        -- valeurs nettoyées / typées
        {{ clean_id('ID_EMPRUNTEUR') }}                as ID_EMPRUNTEUR,
        case upper({{ clean_text('LB_CIVILITE_EMPRUNTEUR') }})
            when 'M.'  then 'M.'
            when 'M'   then 'M.'
            when 'MME' then 'Mme'
        end                                            as LB_CIVILITE_EMPRUNTEUR,
        initcap({{ clean_text('LB_NOM_EMPRUNTEUR') }})    as LB_NOM_EMPRUNTEUR,
        initcap({{ clean_text('LB_PRENOM_EMPRUNTEUR') }}) as LB_PRENOM_EMPRUNTEUR,
        {{ parse_date('DT_NAISSANCE_EMPRUNTEUR') }}    as DT_NAISSANCE_EMPRUNTEUR,
        iff(regexp_like(lower({{ clean_text('LB_EMAIL_EMPRUNTEUR') }}), '[^@ ]+@[^@ ]+[.][a-z]{2,}'),
            lower({{ clean_text('LB_EMAIL_EMPRUNTEUR') }}), null)        as LB_EMAIL_EMPRUNTEUR,
        iff(regexp_like({{ clean_text('CD_POSTAL_EMPRUNTEUR') }}, '[0-9]{5}'),
            {{ clean_text('CD_POSTAL_EMPRUNTEUR') }}, null)              as CD_POSTAL_EMPRUNTEUR,
        {{ clean_code('CD_TYPE_EMPRUNTEUR') }}         as CD_TYPE_EMPRUNTEUR,
        {{ clean_code('CD_STATUT_EMPRUNTEUR') }}       as CD_STATUT_EMPRUNTEUR
    from source
),

controle as (
    select
        p.*,
        case
            when p.CD_POSTAL_EMPRUNTEUR is null then null
            -- Corse : 20000-20199 = Corse-du-Sud, 20200-20999 = Haute-Corse
            when p.CD_POSTAL_EMPRUNTEUR like '20%' then iff(p.CD_POSTAL_EMPRUNTEUR < '20200', '2A', '2B')
            -- DROM : département sur 3 chiffres (971, 972...)
            when p.CD_POSTAL_EMPRUNTEUR like '97%' then left(p.CD_POSTAL_EMPRUNTEUR, 3)
            else left(p.CD_POSTAL_EMPRUNTEUR, 2)
        end as CD_DEPARTEMENT,

        -- motifs BLOQUANTS : la ligne part en rejet
        array_construct_compact(
            {{ controle_valeur('p.SRC_ID_EMPRUNTEUR', 'p.ID_EMPRUNTEUR', 'ID_EMPRUNTEUR') }},
            {{ controle_valeur('p.SRC_DT_NAISSANCE_EMPRUNTEUR', 'p.DT_NAISSANCE_EMPRUNTEUR', 'DT_NAISSANCE') }},
            iff(p.DT_NAISSANCE_EMPRUNTEUR < '1900-01-01' or p.DT_NAISSANCE_EMPRUNTEUR > current_date(),
                'DT_NAISSANCE_HORS_BORNES', null),
            iff(p.CD_TYPE_EMPRUNTEUR is null, 'TYPE_EMPRUNTEUR_MANQUANT',
                iff(te.CD_TYPE_EMPRUNTEUR is null, 'TYPE_EMPRUNTEUR_INCONNU', null)),
            iff(p.CD_STATUT_EMPRUNTEUR is null, 'STATUT_EMPRUNTEUR_MANQUANT',
                iff(se.CD_STATUT_EMPRUNTEUR is null, 'STATUT_EMPRUNTEUR_INCONNU', null))
        ) as LST_ERREURS,

        -- anomalies NON BLOQUANTES : la ligne est conservée, la valeur est mise à NULL
        array_construct_compact(
            {{ controle_valeur('p.SRC_LB_CIVILITE_EMPRUNTEUR', 'p.LB_CIVILITE_EMPRUNTEUR', 'CIVILITE') }},
            {{ controle_valeur('p.SRC_LB_NOM_EMPRUNTEUR', 'p.LB_NOM_EMPRUNTEUR', 'NOM') }},
            {{ controle_valeur('p.SRC_LB_PRENOM_EMPRUNTEUR', 'p.LB_PRENOM_EMPRUNTEUR', 'PRENOM') }},
            {{ controle_valeur('p.SRC_LB_EMAIL_EMPRUNTEUR', 'p.LB_EMAIL_EMPRUNTEUR', 'EMAIL') }},
            {{ controle_valeur('p.SRC_CD_POSTAL_EMPRUNTEUR', 'p.CD_POSTAL_EMPRUNTEUR', 'CODE_POSTAL') }}
        ) as LST_ANOMALIES
    from parsed p
    left join {{ ref('stg_type_emprunteur') }}   te on te.CD_TYPE_EMPRUNTEUR   = p.CD_TYPE_EMPRUNTEUR
    left join {{ ref('stg_statut_emprunteur') }} se on se.CD_STATUT_EMPRUNTEUR = p.CD_STATUT_EMPRUNTEUR
),

dedup as (
    select
        *,
        -- on garde en priorité l'occurrence valide la plus complète
        row_number() over (
            partition by ID_EMPRUNTEUR
            order by array_size(LST_ERREURS), array_size(LST_ANOMALIES), SRC_DT_NAISSANCE_EMPRUNTEUR
        ) as NUM_OCCURRENCE
    from controle
),

final as (
    select
        *,
        iff(ID_EMPRUNTEUR is not null and NUM_OCCURRENCE > 1,
            array_append(LST_ERREURS, 'DOUBLON'),
            LST_ERREURS) as LST_MOTIFS_REJET
    from dedup
)

select
    *,
    nullif(array_to_string(LST_MOTIFS_REJET, ', '), '') as LB_MOTIFS_REJET,
    nullif(array_to_string(LST_ANOMALIES, ', '), '')    as LB_ANOMALIES
from final
