
select
    id_pedido,
    count(*)                 as num_items,
    sum(precio)              as valor_productos,
    sum(valor_flete)         as valor_flete_total,
    sum(valor_total_item)    as valor_total_items
from {{ ref('stg_items_pedido') }}
group by id_pedido
