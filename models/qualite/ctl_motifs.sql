-- Détail des motifs : rejets (bloquants) et anomalies (non bloquantes, lignes conservées)
{% set controles = [
    ('TB_EMPRUNTEUR',    'int_emprunteur_controle'),
    ('TB_PRET',          'int_pret_controle'),
    ('TB_REMBOURSEMENT', 'int_remboursement_controle'),
] %}

with motifs as (
    {% for table_source, modele in controles %}
    select '{{ table_source }}' as TABLE_SOURCE, 'REJET' as TYPE_CONTROLE, f.value::string as MOTIF
    from {{ ref(modele) }} c, lateral flatten(input => c.LST_MOTIFS_REJET) f
    union all
    {% endfor %}
    select 'TB_EMPRUNTEUR', 'ANOMALIE', f.value::string
    from {{ ref('int_emprunteur_controle') }} c, lateral flatten(input => c.LST_ANOMALIES) f
    where array_size(c.LST_MOTIFS_REJET) = 0
)

select
    TABLE_SOURCE,
    TYPE_CONTROLE,
    MOTIF,
    count(*)            as NB_LIGNES,
    current_timestamp() as DT_CONTROLE
from motifs
group by TABLE_SOURCE, TYPE_CONTROLE, MOTIF
