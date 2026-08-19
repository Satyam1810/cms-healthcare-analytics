-- test_is_positive.sql
-- Custom generic test: validates that a numeric column has no negative values.
-- Usage in schema.yml:
--   tests:
--     - is_positive

{% test is_positive(model, column_name) %}

select
    {{ column_name }},
    count(*) as failing_rows
from {{ model }}
where {{ column_name }} < 0
group by {{ column_name }}
having count(*) > 0

{% endtest %}
