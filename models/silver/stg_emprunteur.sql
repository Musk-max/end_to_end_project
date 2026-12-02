-- Emprunteurs acceptés (sans motif de rejet). Règles : voir int_emprunteur_controle.
select
    ID_EMPRUNTEUR,
    LB_CIVILITE_EMPRUNTEUR,
    LB_NOM_EMPRUNTEUR,
    LB_PRENOM_EMPRUNTEUR,
    DT_NAISSANCE_EMPRUNTEUR,
    LB_EMAIL_EMPRUNTEUR,
    CD_POSTAL_EMPRUNTEUR,
    CD_DEPARTEMENT,
    CD_TYPE_EMPRUNTEUR,
    CD_STATUT_EMPRUNTEUR,
    LST_ANOMALIES
from {{ ref('int_emprunteur_controle') }}
where array_size(LST_MOTIFS_REJET) = 0
