{#
    Macros de nettoyage des colonnes Bronze (toutes en TEXT).
#}

{# Trim + conversion des valeurs "vides" ('', 'N/A', 'NULL', '-', ...) en NULL #}
{% macro clean_text(col) -%}
    case
        when upper(trim({{ col }})) in ('', 'N/A', 'NA', 'NULL', 'NONE', '-', '?')
            then null
        else trim({{ col }})
    end
{%- endmacro %}

{# Codes référentiels : trim + majuscules #}
{% macro clean_code(col) -%}
    upper({{ clean_text(col) }})
{%- endmacro %}

{# Identifiants numériques #}
{% macro clean_id(col) -%}
    try_to_number({{ clean_text(col) }})
{%- endmacro %}

{#
    Nombres au format FR ou US : '17 600,00', '17600.00', '6,71 %', '622,97 '
    On garde chiffres / séparateur décimal, puis ',' -> '.'
    (aucun séparateur de milliers '.' n'existe dans les données source)
#}
{% macro parse_number(col, precision=18, scale=2) -%}
    try_to_number(
        replace(regexp_replace({{ col }}, '[^0-9,.-]', ''), ',', '.'),
        {{ precision }}, {{ scale }}
    )
{%- endmacro %}

{#
    Dates multi-formats : DD/MM/YYYY, YYYY-MM-DD, DD-MM-YYYY, DD.MM.YYYY, DD/MM/YY
    Le format est détecté par regex AVANT conversion : sinon 'DD/MM/YYYY'
    accepte '02/04/16' et produit l'an 0016.
#}
{% macro parse_date(col) -%}
    case
        when regexp_like(trim({{ col }}), '[0-9]{2}/[0-9]{2}/[0-9]{4}') then try_to_date(trim({{ col }}), 'DD/MM/YYYY')
        when regexp_like(trim({{ col }}), '[0-9]{4}-[0-9]{2}-[0-9]{2}') then try_to_date(trim({{ col }}), 'YYYY-MM-DD')
        when regexp_like(trim({{ col }}), '[0-9]{2}-[0-9]{2}-[0-9]{4}') then try_to_date(trim({{ col }}), 'DD-MM-YYYY')
        when regexp_like(trim({{ col }}), '[0-9]{2}[.][0-9]{2}[.][0-9]{4}') then try_to_date(trim({{ col }}), 'DD.MM.YYYY')
        when regexp_like(trim({{ col }}), '[0-9]{2}/[0-9]{2}/[0-9]{2}') then try_to_date(trim({{ col }}), 'DD/MM/YY')
    end
{%- endmacro %}

{#
    Contrôle d'une colonne : renvoie '<LABEL>_MANQUANT' si la valeur brute est vide,
    '<LABEL>_INVALIDE' si elle est renseignée mais non convertible, sinon NULL.
#}
{% macro controle_valeur(raw_col, parsed_col, label) -%}
    case
        when {{ clean_text(raw_col) }} is null then '{{ label }}_MANQUANT'
        when {{ parsed_col }} is null          then '{{ label }}_INVALIDE'
    end
{%- endmacro %}

{# Dédoublonnage générique d'un référentiel code / libellé #}
{% macro dedup_referentiel(source_table, code_col, label_col) -%}
    select
        {{ clean_code(code_col) }}  as {{ code_col }},
        {{ clean_text(label_col) }} as {{ label_col }}
    from {{ source('bronze', source_table) }}
    where {{ clean_code(code_col) }} is not null
    qualify row_number() over (
        partition by {{ clean_code(code_col) }}
        order by {{ clean_text(label_col) }} nulls last
    ) = 1
{%- endmacro %}
