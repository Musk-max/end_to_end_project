-- Remboursements rejetés : valeurs brutes Bronze + motifs
{{ select_rejets(ref('int_remboursement_controle'), ['ID_REMBOURSEMENT','DT_REMBOURSEMENT','MT_REMBOURSE','MT_CAPITAL_PAYE','MT_INTERET_PAYE','CD_MODE_REMBOURSEMENT','ID_PRET']) }}
