{% macro clean_text(column) -%}
    nullif(trim(regexp_replace({{ column }}, ' +', ' ')), '')
{%- endmacro %}


{% macro clean_name(column) -%}
    {#- Synthea appends digits to names: 'José Eduardo181' -#}
    nullif(trim(regexp_replace({{ column }}, '[0-9]', '')), '')
{%- endmacro %}