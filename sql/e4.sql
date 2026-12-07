CREATE TABLE crudo_e4.pedidos AS
SELECT * FROM crudo.pedidos
UNION ALL
SELECT id_pedido || '_b', id_cliente || '_b', estado_pedido, fecha_compra, fecha_aprobacion,
       fecha_entrega_transportista, fecha_entrega_cliente, fecha_estimada_entrega
FROM crudo.pedidos;

CREATE TABLE crudo_e4.items_pedido AS
SELECT * FROM crudo.items_pedido
UNION ALL
SELECT id_pedido || '_b', numero_item, id_producto, id_vendedor, fecha_limite_envio, precio, valor_flete
FROM crudo.items_pedido;

CREATE TABLE crudo_e4.pagos_pedido AS
SELECT * FROM crudo.pagos_pedido
UNION ALL
SELECT id_pedido || '_b', secuencia_pago, tipo_pago, cuotas, valor_pago
FROM crudo.pagos_pedido;

CREATE TABLE crudo_e4.clientes AS
SELECT * FROM crudo.clientes
UNION ALL
SELECT id_cliente || '_b', id_cliente_unico, prefijo_codigo_postal, ciudad, estado
FROM crudo.clientes;
;
