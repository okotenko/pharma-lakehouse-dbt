{% macro clean_text(column) -%}
    nullif(trim(regexp_replace({{ column }}, ' +', ' ')), '')
{%- endmacro %}


{% macro clean_name(column) -%}
    {#- Synthea appends digits to names: 'José Eduardo181' -#}
    nullif(trim(regexp_replace({{ column }}, '[0-9]', '')), '')
{%- endmacro %}


{% macro clean_zip(column) -%}
    {#- Normalize to 5-digit ZIP: ZIP+4 ('01752-3586') and lost leading zeros ('6156') -#}
    lpad(split({{ column }}, '-')[0], 5, '0')
{%- endmacro %}