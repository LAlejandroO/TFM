
with clientes as (
    select distinct on (id_cliente_unico)
        id_cliente_unico,
        codigo_postal,
        ciudad,
        estado
    from {{ ref('stg_clientes') }}
    order by id_cliente_unico, id_cliente
),

pedidos_por_cliente as (
    select
        c.id_cliente_unico,
        count(distinct p.id_pedido) as num_pedidos
    from {{ ref('stg_clientes') }} c
    left join {{ ref('stg_pedidos') }} p
        on p.id_cliente = c.id_cliente
    group by c.id_cliente_unico
)

select
    cl.id_cliente_unico,
    cl.codigo_postal,
    cl.ciudad,
    cl.estado,
    coalesce(pc.num_pedidos, 0) as num_pedidos
from clientes cl
left join pedidos_por_cliente pc
    using (id_cliente_unico)
