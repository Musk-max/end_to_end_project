with ref as (
    {{ dedup_referentiel('TB_PERIODICITE_REMBOURSEMENT', 'CD_PERIODICITE_REMBOURSEMENT', 'LB_PERIODICITE_REMBOURSEMENT') }}
)

select
    ref.CD_PERIODICITE_REMBOURSEMENT,
    ref.LB_PERIODICITE_REMBOURSEMENT,
    -- nombre d'échéances par an : maintenu dans le seed ref_periodicite_echeances
    ech.NB_ECHEANCES_PAR_AN,
    ech.NB_MOIS_ENTRE_ECHEANCES
from ref
left join {{ ref('ref_periodicite_echeances') }} ech
    on ech.CD_PERIODICITE_REMBOURSEMENT = ref.CD_PERIODICITE_REMBOURSEMENT
