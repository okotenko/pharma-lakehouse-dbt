{% macro parse_faers_date(column) -%}
    {#- FAERS dates are yyyymmdd, yyyymm or yyyy; partial dates are set to the first day of the period -#}
    case length({{ column }})
        when 8 then try_to_date({{ column }}, 'yyyyMMdd')
        when 6 then try_to_date(concat({{ column }}, '01'), 'yyyyMMdd')
        when 4 then try_to_date(concat({{ column }}, '0101'), 'yyyyMMdd')
    end
{%- endmacro %}


{% macro faers_quarter_start(column) -%}
    {#- '2024q2' -> 2024-04-01 00:00:00, used as Data Vault load date (ADR-0008) -#}
    cast(make_date(
        cast(substr({{ column }}, 1, 4) as int),
        (cast(substr({{ column }}, 6, 1) as int) - 1) * 3 + 1,
        1
    ) as timestamp)
{%- endmacro %}
