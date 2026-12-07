CREATE SCHEMA crudo_e1;
CREATE TABLE crudo_e1.pedidos AS SELECT * FROM crudo.pedidos WHERE abs(hashtext(id_pedido)) % 100 < 25;
CREATE TABLE crudo_e1.items_pedido AS SELECT i.* FROM crudo.items_pedido i JOIN crudo_e1.pedidos p ON i.id_pedido = p.id_pedido;
CREATE TABLE crudo_e1.pagos_pedido AS SELECT g.* FROM crudo.pagos_pedido g JOIN crudo_e1.pedidos p ON g.id_pedido = p.id_pedido;
CREATE TABLE crudo_e1.clientes AS SELECT * FROM crudo.clientes WHERE id_cliente IN (SELECT id_cliente FROM crudo_e1.pedidos);
