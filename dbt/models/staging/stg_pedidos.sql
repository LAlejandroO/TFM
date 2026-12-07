

select
    id_pedido,
    id_cliente,
    lower(trim(estado_pedido))                                        as estado_pedido,
    fecha_compra,
    fecha_aprobacion,
    fecha_entrega_transportista,
    fecha_entrega_cliente,
    fecha_estimada_entrega,
    round((extract(epoch from (fecha_aprobacion - fecha_compra)) / 3600.0)::numeric, 2)
                                                                      as horas_hasta_aprobacion,
    (fecha_entrega_transportista::date - fecha_compra::date)          as dias_hasta_despacho,
    (fecha_entrega_cliente::date - fecha_compra::date)                as dias_hasta_entrega,
    (fecha_entrega_cliente::date - fecha_estimada_entrega::date)      as dias_retraso,
    case
        when fecha_entrega_cliente is null then null
        when fecha_entrega_cliente > fecha_estimada_entrega then true
        else false
    end                                                               as entregado_con_retraso
from {{ source('crudo', 'pedidos') }}
