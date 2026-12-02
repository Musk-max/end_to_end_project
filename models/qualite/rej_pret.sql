-- Prêts rejetés : valeurs brutes Bronze + motifs
{{ select_rejets(ref('int_pret_controle'), ['ID_PRET','DT_PRET','MT_PRET','NB_DUREE_REMBOURSEMENT','TX_INTERET_PRET','CD_TYPE_PRET','ID_EMPRUNTEUR','CD_STATUT_PRET','CD_PERIODICITE_REMBOURSEMENT']) }}
