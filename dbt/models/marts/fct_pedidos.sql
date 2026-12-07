
select
    p.id_pedido,
    p.id_cliente,
    c.id_cliente_unico,
    c.ciudad,
    c.estado                      as estado_cliente,
    p.estado_pedido,
    p.fecha_compra,
    p.dias_hasta_entrega,
    p.dias_retraso,
    p.entregado_con_retraso,
    coalesce(i.num_items, 0)      as num_items,
    i.valor_productos,
    i.valor_flete_total,
    i.valor_total_items,
    g.valor_pagado,
    g.num_pagos,
    g.max_cuotas,
    g.tipo_pago_principal
from {{ ref('stg_pedidos') }} p
left join {{ ref('agg_items_pedido') }} i on i.id_pedido = p.id_pedido
left join {{ ref('agg_pagos_pedido') }} g on g.id_pedido = p.id_pedido
left join {{ ref('stg_clientes') }}     c on c.id_cliente = p.id_cliente
