{% set NR = "'Non renseigné'" %}

with emp as (
    select
        *,
        {{ age_at('DT_NAISSANCE_EMPRUNTEUR', 'current_date()') }} as NB_AGE
    from {{ ref('stg_emprunteur') }}
)

select
    emp.ID_EMPRUNTEUR,
    -- attributs d'analyse : valeur explicite plutôt que NULL (lisible dans la BI)
    coalesce(emp.LB_CIVILITE_EMPRUNTEUR, {{ NR }})   as LB_CIVILITE_EMPRUNTEUR,
    emp.LB_NOM_EMPRUNTEUR,
    emp.LB_PRENOM_EMPRUNTEUR,
    emp.DT_NAISSANCE_EMPRUNTEUR,
    emp.NB_AGE,
    ta.CD_TRANCHE_AGE,
    ta.LB_TRANCHE_AGE,
    -- données de contact : NULL conservé + indicateur
    emp.LB_EMAIL_EMPRUNTEUR,
    emp.LB_EMAIL_EMPRUNTEUR is not null              as FL_EMAIL_RENSEIGNE,
    emp.CD_POSTAL_EMPRUNTEUR,
    coalesce(emp.CD_DEPARTEMENT, 'NR')               as CD_DEPARTEMENT,
    coalesce(dep.LB_DEPARTEMENT, {{ NR }})           as LB_DEPARTEMENT,
    coalesce(dep.LB_REGION, {{ NR }})                as LB_REGION,
    emp.CD_TYPE_EMPRUNTEUR,
    te.LB_TYPE_EMPRUNTEUR,
    emp.CD_STATUT_EMPRUNTEUR,
    se.LB_STATUT_EMPRUNTEUR,
    array_size(emp.LST_ANOMALIES) = 0                as FL_FICHE_COMPLETE
from emp
left join {{ ref('stg_type_emprunteur') }}   te  on te.CD_TYPE_EMPRUNTEUR   = emp.CD_TYPE_EMPRUNTEUR
left join {{ ref('stg_statut_emprunteur') }} se  on se.CD_STATUT_EMPRUNTEUR = emp.CD_STATUT_EMPRUNTEUR
-- seeds
left join {{ ref('ref_departement') }}       dep on dep.CD_DEPARTEMENT      = emp.CD_DEPARTEMENT
left join {{ ref('ref_tranche_age') }}       ta  on emp.NB_AGE between ta.NB_AGE_MIN and ta.NB_AGE_MAX
