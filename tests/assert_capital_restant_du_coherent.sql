-- Le capital restant dû théorique doit rester entre 0 et le montant emprunté,
-- et être nul pour un prêt inactif (soldé ou arrivé à échéance)
select ID_PRET, MT_PRET, MT_CAPITAL_RESTANT_DU, FL_ACTIF
from {{ ref('fct_pret') }}
where MT_CAPITAL_RESTANT_DU < 0
   or MT_CAPITAL_RESTANT_DU > MT_PRET
   or (not FL_ACTIF and MT_CAPITAL_RESTANT_DU <> 0)
