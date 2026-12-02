{# Définitions des colonnes, réutilisées dans tous les YAML via {{ doc('NOM_COLONNE') }} #}

{% docs ID_PRET %}
Identifiant unique du prêt.
{% enddocs %}

{% docs ID_EMPRUNTEUR %}
Identifiant unique de l'emprunteur.
{% enddocs %}

{% docs ID_REMBOURSEMENT %}
Identifiant unique du remboursement.
{% enddocs %}

{% docs ID_DATE %}
Clé de la dimension date au format AAAAMMJJ (ex. 20260930).
{% enddocs %}

{% docs ID_DATE_PRET %}
Date d'octroi du prêt au format AAAAMMJJ ; clé vers `dim_date`.
{% enddocs %}

{% docs ID_DATE_REMBOURSEMENT %}
Date du remboursement au format AAAAMMJJ ; clé vers `dim_date`.
{% enddocs %}

{% docs ID_EXECUTION %}
Identifiant de l'exécution dbt (`invocation_id`) qui a produit la ligne.
{% enddocs %}

{% docs CD_TYPE_PRET %}
Code du type de prêt (TP001 étudiant, TP002 immobilier, TP003 automobile).
{% enddocs %}

{% docs LB_TYPE_PRET %}
Libellé du type de prêt (Prêt étudiant, Prêt immobilier, Prêt automobile).
{% enddocs %}

{% docs CD_STATUT_PRET %}
Code du statut du prêt (SP001 en cours, SP002 soldé, SP003 impayé).
{% enddocs %}

{% docs LB_STATUT_PRET %}
Libellé du statut du prêt (En cours, Soldé, Impayé).
{% enddocs %}

{% docs CD_PERIODICITE_REMBOURSEMENT %}
Code de la périodicité des échéances (PR001 mensuelle, PR002 trimestrielle, PR003 semestrielle, PR004 annuelle).
{% enddocs %}

{% docs LB_PERIODICITE_REMBOURSEMENT %}
Libellé de la périodicité des échéances.
{% enddocs %}

{% docs CD_MODE_REMBOURSEMENT %}
Code du mode de paiement (MR001 espèces, MR002 chèque, MR003 virement, MR004 prélèvement automatique).
{% enddocs %}

{% docs LB_MODE_REMBOURSEMENT %}
Libellé du mode de paiement.
{% enddocs %}

{% docs CD_TYPE_EMPRUNTEUR %}
Code du type d'emprunteur (TE001 étudiant, TE002 salarié, TE003 retraité, TE004 chef d'entreprise, TE005 indépendant).
{% enddocs %}

{% docs LB_TYPE_EMPRUNTEUR %}
Libellé du type d'emprunteur (situation professionnelle).
{% enddocs %}

{% docs CD_STATUT_EMPRUNTEUR %}
Code du statut de l'emprunteur (SE001 actif, SE002 suspendu, SE003 en contentieux, SE004 radié).
{% enddocs %}

{% docs LB_STATUT_EMPRUNTEUR %}
Libellé du statut de l'emprunteur.
{% enddocs %}

{% docs CD_TRANCHE_AGE %}
Code de la tranche d'âge (seed `ref_tranche_age`).
{% enddocs %}

{% docs LB_TRANCHE_AGE %}
Libellé de la tranche d'âge (ex. « 26-35 ans »).
{% enddocs %}

{% docs CD_DEPARTEMENT %}
Code INSEE du département, déduit du code postal : Corse 2A/2B, DROM sur 3 chiffres (971…). « NR » en Gold si inconnu.
{% enddocs %}

{% docs LB_DEPARTEMENT %}
Nom du département (seed `ref_departement`).
{% enddocs %}

{% docs LB_REGION %}
Région administrative (découpage 2016, seed `ref_departement`). « Non renseigné » en Gold si le code postal est manquant ou invalide.
{% enddocs %}

{% docs LB_CIVILITE_EMPRUNTEUR %}
Civilité normalisée : « M. » ou « Mme ». NULL en Silver, « Non renseigné » en Gold si absente.
{% enddocs %}

{% docs LB_NOM_EMPRUNTEUR %}
Nom de famille (casse normalisée). Donnée personnelle.
{% enddocs %}

{% docs LB_PRENOM_EMPRUNTEUR %}
Prénom (casse normalisée). Donnée personnelle.
{% enddocs %}

{% docs DT_NAISSANCE_EMPRUNTEUR %}
Date de naissance de l'emprunteur. Donnée personnelle.
{% enddocs %}

{% docs LB_EMAIL_EMPRUNTEUR %}
Adresse email en minuscules ; NULL si manquante ou syntaxiquement invalide. Donnée personnelle.
{% enddocs %}

{% docs CD_POSTAL_EMPRUNTEUR %}
Code postal à 5 chiffres ; NULL si manquant ou invalide.
{% enddocs %}

{% docs NB_AGE %}
Âge révolu de l'emprunteur à la date du jour.
{% enddocs %}

{% docs NB_AGE_EMPRUNTEUR_SOUSCRIPTION %}
Âge révolu de l'emprunteur à la date d'octroi du prêt.
{% enddocs %}

{% docs FL_EMAIL_RENSEIGNE %}
Vrai si l'emprunteur a une adresse email valide.
{% enddocs %}

{% docs FL_FICHE_COMPLETE %}
Vrai si la fiche emprunteur n'a aucune anomalie (civilité, nom, prénom, email, code postal).
{% enddocs %}

{% docs DT_PRET %}
Date d'octroi du prêt (normalisée depuis 5 formats source : JJ/MM/AAAA, AAAA-MM-JJ, JJ-MM-AAAA, JJ.MM.AAAA, JJ/MM/AA).
{% enddocs %}

{% docs MT_PRET %}
Montant emprunté (capital initial), en euros.
{% enddocs %}

{% docs TX_INTERET_PRET %}
Taux d'intérêt annuel nominal, en pourcentage (3.74 = 3,74 %).
{% enddocs %}

{% docs NB_DUREE_REMBOURSEMENT_MOIS %}
Durée totale du prêt, en mois.
{% enddocs %}

{% docs NB_DUREE_REMBOURSEMENT %}
Durée totale du prêt, en mois (valeur brute).
{% enddocs %}

{% docs NB_ECHEANCES_PAR_AN %}
Nombre d'échéances par an : 12 mensuelle, 4 trimestrielle, 2 semestrielle, 1 annuelle.
{% enddocs %}

{% docs NB_MOIS_ENTRE_ECHEANCES %}
Nombre de mois entre deux échéances.
{% enddocs %}

{% docs NB_ECHEANCES_TOTAL %}
Nombre total d'échéances du prêt = durée (mois) × échéances par an / 12.
{% enddocs %}

{% docs MT_ECHEANCE_THEORIQUE %}
Montant de l'échéance constante (annuité) : M × r / (1 − (1 + r)^−n), avec r = taux annuel / échéances par an et n le nombre total d'échéances. Correspond aux montants réellement payés.
{% enddocs %}

{% docs MT_TOTAL_DU_THEORIQUE %}
Total à rembourser sur la durée du prêt = échéance × nombre d'échéances.
{% enddocs %}

{% docs MT_COUT_TOTAL_CREDIT %}
Coût total du crédit (intérêts sur toute la durée) = total dû − capital emprunté.
{% enddocs %}

{% docs DT_FIN_PREVUE %}
Date de fin contractuelle = date d'octroi + durée.
{% enddocs %}

{% docs FL_IMPAYE %}
Vrai si le prêt est au statut « Impayé » (SP003).
{% enddocs %}

{% docs FL_ACTIF %}
Vrai si le prêt n'est pas soldé et qu'il lui reste des échéances à la date d'arrêté.
{% enddocs %}

{% docs DT_ARRETE %}
Date d'arrêté du calcul de l'encours. Variable dbt `date_arrete`, par défaut la dernière date de remboursement connue.
{% enddocs %}

{% docs NB_ECHEANCES_ECHUES %}
Nombre d'échéances arrivées à terme à la date d'arrêté, borné entre 0 et le nombre total d'échéances.
{% enddocs %}

{% docs NB_ECHEANCES_RESTANTES %}
Nombre d'échéances restant à payer à la date d'arrêté.
{% enddocs %}

{% docs MT_CAPITAL_RESTANT_DU %}
Capital restant dû THÉORIQUE à la date d'arrêté (tableau d'amortissement) : M × ((1+r)^n − (1+r)^j) / ((1+r)^n − 1), j = échéances échues. 0 si le prêt est soldé ou arrivé à terme.
{% enddocs %}

{% docs DT_REMBOURSEMENT %}
Date du paiement de l'échéance (normalisée depuis 5 formats source).
{% enddocs %}

{% docs MT_REMBOURSE %}
Montant total payé pour l'échéance, en euros (= capital + intérêts).
{% enddocs %}

{% docs MT_CAPITAL_PAYE %}
Part de capital amorti dans l'échéance, en euros.
{% enddocs %}

{% docs MT_INTERET_PAYE %}
Part d'intérêts dans l'échéance, en euros.
{% enddocs %}

{% docs NB_MOIS_DEPUIS_PRET %}
Nombre de mois écoulés entre l'octroi du prêt et le remboursement.
{% enddocs %}

{% docs NB_REMBOURSEMENTS %}
Nombre de remboursements observés.
{% enddocs %}

{% docs MT_TOTAL_REMBOURSE %}
Somme des remboursements observés, en euros. Attention : fenêtre récente uniquement.
{% enddocs %}

{% docs MT_CAPITAL_REMBOURSE %}
Capital remboursé sur les remboursements observés. Ce n'est PAS le capital amorti depuis l'origine (fenêtre récente uniquement).
{% enddocs %}

{% docs MT_INTERETS_PAYES %}
Intérêts payés sur les remboursements observés.
{% enddocs %}

{% docs DT_PREMIER_REMBOURSEMENT %}
Date du premier remboursement observé.
{% enddocs %}

{% docs DT_DERNIER_REMBOURSEMENT %}
Date du dernier remboursement observé.
{% enddocs %}

{% docs DT_JOUR %}
Jour calendaire.
{% enddocs %}

{% docs DT_MOIS %}
Premier jour du mois d'agrégation.
{% enddocs %}

{% docs NB_ANNEE %}
Année (AAAA).
{% enddocs %}

{% docs NB_TRIMESTRE %}
Trimestre (1 à 4).
{% enddocs %}

{% docs NB_MOIS %}
Mois (1 à 12).
{% enddocs %}

{% docs LB_ANNEE_MOIS %}
Année-mois au format AAAA-MM.
{% enddocs %}

{% docs LB_MOIS %}
Nom du mois en français.
{% enddocs %}

{% docs NB_JOUR_SEMAINE %}
Jour de la semaine ISO (1 = lundi … 7 = dimanche).
{% enddocs %}

{% docs LB_JOUR_SEMAINE %}
Nom du jour en français.
{% enddocs %}

{% docs FL_WEEK_END %}
Vrai le samedi et le dimanche.
{% enddocs %}

{% docs NB_PRETS %}
Nombre de prêts.
{% enddocs %}

{% docs NB_PRETS_ACTIFS %}
Nombre de prêts actifs à la date d'arrêté.
{% enddocs %}

{% docs NB_PRETS_IMPAYES %}
Nombre de prêts au statut « Impayé ».
{% enddocs %}

{% docs MT_PRODUCTION %}
Somme des montants empruntés (production de crédits), en euros.
{% enddocs %}

{% docs MT_PRET_MOYEN %}
Montant moyen emprunté, en euros.
{% enddocs %}

{% docs TX_INTERET_MOYEN_PONDERE %}
Taux d'intérêt moyen pondéré par le montant emprunté, en %.
{% enddocs %}

{% docs NB_DUREE_MOYENNE_MOIS %}
Durée moyenne des prêts, en mois.
{% enddocs %}

{% docs TX_IMPAYE %}
Part des prêts en impayé, en nombre (0,05 = 5 %).
{% enddocs %}

{% docs TX_IMPAYE_NOMBRE %}
Part des prêts en impayé, en nombre (0,05 = 5 %).
{% enddocs %}

{% docs TX_IMPAYE_ENCOURS %}
Part de l'encours portée par des prêts en impayé (0,05 = 5 %).
{% enddocs %}

{% docs MT_ENCOURS %}
Encours : somme des capitaux restants dus théoriques à la date d'arrêté, en euros.
{% enddocs %}

{% docs MT_ENCOURS_IMPAYE %}
Encours des prêts en impayé, en euros.
{% enddocs %}

{% docs MT_ENCAISSE %}
Total encaissé (capital + intérêts), en euros.
{% enddocs %}

{% docs MT_CAPITAL_ENCAISSE %}
Capital encaissé, en euros.
{% enddocs %}

{% docs MT_INTERETS_ENCAISSES %}
Intérêts encaissés, en euros.
{% enddocs %}

{% docs TX_PART_INTERETS %}
Part des intérêts dans les montants encaissés (0,25 = 25 %).
{% enddocs %}

{% docs LST_ERREURS %}
Liste (ARRAY) des erreurs bloquantes détectées sur la ligne, hors doublon.
{% enddocs %}

{% docs LST_ANOMALIES %}
Liste (ARRAY) des anomalies non bloquantes (valeur mise à NULL, ligne conservée). Ex. EMAIL_MANQUANT, CODE_POSTAL_INVALIDE.
{% enddocs %}

{% docs LST_MOTIFS_REJET %}
Liste (ARRAY) de tous les motifs de rejet de la ligne : erreurs + DOUBLON. Vide = ligne acceptée en Silver.
{% enddocs %}

{% docs LB_MOTIFS_REJET %}
Motifs de rejet séparés par des virgules (ex. « DT_PRET_INVALIDE, DOUBLON »). NULL = ligne acceptée.
{% enddocs %}

{% docs NB_MOTIFS %}
Nombre de motifs de rejet de la ligne.
{% enddocs %}

{% docs NUM_OCCURRENCE %}
Rang de la ligne parmi celles qui partagent le même identifiant ; > 1 = doublon. L'occurrence 1 est la plus valide.
{% enddocs %}

{% docs DT_REJET %}
Horodatage du rejet (exécution dbt).
{% enddocs %}

{% docs DT_CONTROLE %}
Horodatage du contrôle (exécution dbt).
{% enddocs %}

{% docs TABLE_SOURCE %}
Table Bronze contrôlée.
{% enddocs %}

{% docs TYPE_CONTROLE %}
REJET (bloquant, ligne écartée) ou ANOMALIE (non bloquant, ligne conservée).
{% enddocs %}

{% docs MOTIF %}
Code du motif de rejet ou d'anomalie (ex. MT_PRET_INVALIDE, DOUBLON, EMAIL_MANQUANT).
{% enddocs %}

{% docs NB_LIGNES %}
Nombre de lignes concernées.
{% enddocs %}

{% docs NB_LIGNES_BRONZE %}
Nombre de lignes lues dans la table Bronze.
{% enddocs %}

{% docs NB_LIGNES_ACCEPTEES %}
Nombre de lignes chargées en Silver.
{% enddocs %}

{% docs NB_LIGNES_REJETEES %}
Nombre de lignes rejetées (erreurs + doublons).
{% enddocs %}

{% docs NB_DOUBLONS %}
Nombre de lignes rejetées comme doublons.
{% enddocs %}

{% docs NB_LIGNES_INVALIDES %}
Nombre de lignes portant au moins une erreur bloquante (hors doublon).
{% enddocs %}

{% docs NB_LIGNES_AVEC_ANOMALIE %}
Nombre de lignes acceptées présentant au moins une anomalie non bloquante.
{% enddocs %}

{% docs TX_REJET %}
Taux de rejet = lignes rejetées / lignes Bronze.
{% enddocs %}

{% docs NB_AGE_MIN %}
Borne inférieure de la tranche d'âge (incluse).
{% enddocs %}

{% docs NB_AGE_MAX %}
Borne supérieure de la tranche d'âge (incluse).
{% enddocs %}

{% docs NB_ORDRE %}
Ordre d'affichage.
{% enddocs %}
