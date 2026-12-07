
select
    id_pedido,
    sum(valor_pago)     as valor_pagado,
    count(*)            as num_pagos,
    max(cuotas)         as max_cuotas,
    (array_agg(tipo_pago order by valor_pago desc, secuencia_pago asc))[1]
                        as tipo_pago_principal
from {{ ref('stg_pagos_pedido') }}
group by id_pedido
