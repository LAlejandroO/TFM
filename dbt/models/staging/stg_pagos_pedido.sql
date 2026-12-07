
select
    id_pedido,
    secuencia_pago,
    lower(trim(tipo_pago))           as tipo_pago,
    cuotas,
    round(valor_pago::numeric, 2)    as valor_pago
from {{ source('crudo', 'pagos_pedido') }}
