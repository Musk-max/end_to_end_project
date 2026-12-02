select
    CD_MODE_REMBOURSEMENT,
    LB_MODE_REMBOURSEMENT
from {{ ref('stg_mode_remboursement') }}
