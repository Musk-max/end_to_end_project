{{ config(severity = 'warn', warn_if = '>0') }}

-- Alerte si plus de 5 % des lignes d'une table sont rejetées (hors doublons)
select *
from {{ ref('ctl_bilan_chargement') }}
where (NB_LIGNES_REJETEES - NB_DOUBLONS) / nullif(NB_LIGNES_BRONZE, 0) > 0.05
