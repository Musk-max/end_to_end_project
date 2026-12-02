-- Bilan du chargement Bronze -> Silver : 1 ligne par table source
{% set controles = [
    ('TB_EMPRUNTEUR',    'int_emprunteur_controle'),
    ('TB_PRET',          'int_pret_controle'),
    ('TB_REMBOURSEMENT', 'int_remboursement_controle'),
] %}

{% for table_source, modele in controles %}
select
    '{{ table_source }}'                                                   as TABLE_SOURCE,
    count(*)                                                               as NB_LIGNES_BRONZE,
    count_if(array_size(LST_MOTIFS_REJET) = 0)                             as NB_LIGNES_ACCEPTEES,
    count_if(array_size(LST_MOTIFS_REJET) > 0)                             as NB_LIGNES_REJETEES,
    count_if(array_contains('DOUBLON'::variant, LST_MOTIFS_REJET))         as NB_DOUBLONS,
    count_if(array_size(LST_ERREURS) > 0)                                  as NB_LIGNES_INVALIDES,
    {% if modele == 'int_emprunteur_controle' -%}
    count_if(array_size(LST_MOTIFS_REJET) = 0 and array_size(LST_ANOMALIES) > 0)
    {%- else -%}
    0
    {%- endif %}                                                           as NB_LIGNES_AVEC_ANOMALIE,
    round(count_if(array_size(LST_MOTIFS_REJET) > 0) / nullif(count(*), 0), 4) as TX_REJET,
    '{{ invocation_id }}'                                                  as ID_EXECUTION,
    current_timestamp()                                                    as DT_CONTROLE
from {{ ref(modele) }}
{% if not loop.last %}union all{% endif %}
{% endfor %}
