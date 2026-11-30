{#- Use the layer schema as-is (silver, gold) instead of dbt's default <target_schema>_<custom_schema>.
    Environments are separated by catalog, not by schema (ADR-0001). -#}

{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}