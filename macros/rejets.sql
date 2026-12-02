{#
    Construit une table de rejets à partir d'un modèle de contrôle int_*_controle :
    valeurs BRUTES d'origine (colonnes SRC_*) + motifs + traçabilité de l'exécution.
#}
{% macro select_rejets(relation_controle, colonnes_source) -%}
select
    {%- for col in colonnes_source %}
    SRC_{{ col }} as {{ col }},
    {%- endfor %}
    array_to_string(LST_MOTIFS_REJET, ', ') as LB_MOTIFS_REJET,
    LST_MOTIFS_REJET,
    array_size(LST_MOTIFS_REJET)            as NB_MOTIFS,
    NUM_OCCURRENCE,
    '{{ invocation_id }}'                   as ID_EXECUTION,
    current_timestamp()                     as DT_REJET
from {{ relation_controle }}
where array_size(LST_MOTIFS_REJET) > 0
{%- endmacro %}
