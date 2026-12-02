{# Âge révolu (en années) à une date de référence #}
{% macro age_at(birth_date, ref_date) -%}
    (
        datediff('year', {{ birth_date }}, {{ ref_date }})
        - iff(dateadd('year', datediff('year', {{ birth_date }}, {{ ref_date }}), {{ birth_date }}) > {{ ref_date }}, 1, 0)
    )
{%- endmacro %}
