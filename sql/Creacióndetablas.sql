
CREATE TABLE crudo.pedidos (
  id_pedido text,
  id_cliente text,
  estado_pedido text,
  fecha_compra timestamp,
  fecha_aprobacion timestamp,
  fecha_entrega_transportista timestamp,
  fecha_entrega_cliente timestamp,
  fecha_estimada_entrega timestamp
);

CREATE TABLE crudo.items_pedido (
  id_pedido text,
  numero_item integer,
  id_producto text,
  id_vendedor text,
  fecha_limite_envio timestamp,
  precio numeric(10,2),
  valor_flete numeric(10,2)
);

CREATE TABLE crudo.clientes (
  id_cliente text,
  id_cliente_unico text,
  prefijo_codigo_postal text,
  ciudad text,
  estado text
);

CREATE TABLE crudo.pagos_pedido (
  id_pedido text,
  secuencia_pago integer,
  tipo_pago text,
  cuotas integer,
  valor_pago numeric(10,2)
);