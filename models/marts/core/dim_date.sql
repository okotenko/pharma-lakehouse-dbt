-- Range covers oldest birth date (1909) to data end (2020) with headroom

with spine as (
    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('1909-01-01' as date)",
        end_date="cast('2031-01-01' as date)"
    ) }}
),

final as (
    select
        cast(date_format(date_day, 'yyyyMMdd') as int) as date_key,
        cast(date_day as date)                         as date_day,
        year(date_day)                                 as year,
        quarter(date_day)                              as quarter,
        month(date_day)                                as month,
        date_format(date_day, 'MMMM')                  as month_name,
        weekofyear(date_day)                           as week_of_year,
        dayofweek(date_day)                            as day_of_week,  -- 1 = Sunday (Spark)
        date_format(date_day, 'EEEE')                  as day_name,
        dayofweek(date_day) in (1, 7)                  as is_weekend
    from spine
)

select * from final