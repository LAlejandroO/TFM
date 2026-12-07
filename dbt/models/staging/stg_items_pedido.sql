
select
    id_pedido,
    numero_item,
    id_producto,
    id_vendedor,
    fecha_limite_envio,
    round(precio::numeric, 2)                    as precio,
    round(valor_flete::numeric, 2)               as valor_flete,
    round((precio + valor_flete)::numeric, 2)    as valor_total_item
from {{ source('crudo', 'items_pedido') }}
