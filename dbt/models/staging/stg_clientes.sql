

select
    id_cliente,
    id_cliente_unico,
    prefijo_codigo_postal    as codigo_postal,
    lower(trim(ciudad))      as ciudad,
    upper(trim(estado))      as estado
from {{ source('crudo', 'clientes') }}
