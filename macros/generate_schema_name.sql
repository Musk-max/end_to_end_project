{#
    Choix du schéma Snowflake selon l'environnement :
      - target 'prod' (job de production dbt Cloud) : SILVER, GOLD, QUALITE
      - tout autre target (dev, CI)                 : <schéma du target>_<schéma>
            ex. développeur  -> DBT_HERVE_GOLD
                CI d'une PR  -> DBT_CLOUD_PR_123_45_GOLD
    Ainsi un build de développement n'écrase jamais les tables de production.
    Dans dbt Cloud, l'environnement de production doit avoir le "Target name" = prod.
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema | trim | upper }}
    {%- elif target.name == 'prod' -%}
        {{ custom_schema_name | trim | upper }}
    {%- else -%}
        {{ (target.schema ~ '_' ~ custom_schema_name) | trim | upper }}
    {%- endif -%}
{%- endmacro %}
