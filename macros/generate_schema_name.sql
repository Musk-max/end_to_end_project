{#
    Choix du schéma Snowflake selon l'environnement :
      - production : SILVER, GOLD, QUALITE
      - tout le reste (dev, CI) : <schéma du target>_<schéma>
            ex. développeur  -> DBT_MUSKMAX_GOLD
                CI d'une PR  -> DBT_CLOUD_PR_123_45_GOLD
    Ainsi un build de développement n'écrase jamais les tables de production.

    Un run est considéré comme de production si :
      - le target s'appelle 'prod' (profil local ou "Target name" dbt Cloud), ou
      - dbt Cloud indique un environnement de type Production (DBT_CLOUD_ENVIRONMENT_TYPE = prod)
        et qu'il ne s'agit pas d'un job de CI (DBT_CLOUD_INVOCATION_CONTEXT <> ci).
#}
{% macro is_production() -%}
    {{ return(
        target.name == 'prod'
        or (env_var('DBT_CLOUD_ENVIRONMENT_TYPE', '') | lower == 'prod'
            and env_var('DBT_CLOUD_INVOCATION_CONTEXT', '') | lower != 'ci')
    ) }}
{%- endmacro %}

{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema | trim | upper }}
    {%- elif is_production() -%}
        {{ custom_schema_name | trim | upper }}
    {%- else -%}
        {{ (target.schema ~ '_' ~ custom_schema_name) | trim | upper }}
    {%- endif -%}
{%- endmacro %}
