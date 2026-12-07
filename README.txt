# ETL y ELT: comparativa de soluciones para la integración de datos


Comparación de un flujo ETL construido con Apache Hop y un flujo ELT construido con dbt,
los dos sobre PostgreSQL, usando datos reales de comercio electrónico de Olist en cuatro
escenarios de volumen: 25 %, 50 %, 100 % y 200 %.

## Herramientas y versiones

PostgreSQL 17, Apache Hop 2.15, dbt Core 1.12.6, dbt-postgres 1.11.0 y Python 3.14.4,
en Windows 10.

## Contenido del repositorio

hop: proyecto tfm_etl_elt con los 5 pipelines y el workflow workflowscompleto.

dbt: proyecto tfm_elt con los 8 modelos (staging y marts), las pruebas (schema.yml),
las fuentes (sources.yml) y un perfil de conexión de referencia sin contraseña.

sql: carga de los CSV al esquema crudo, creación de los escenarios E1, E2 y E4,
y consultas de validación.

medicion: script de medición correr_pruebas.ps1, resumen de corridas, medianas
y logs de cada corrida.

## Datos

Se usa el Brazilian E-Commerce Public Dataset by Olist, publicado en Kaggle con licencia
CC BY-NC-SA 4.0:

Los archivos no se incluyen en el repositorio. Se descargan desde Kaggle y se puede
comprobar que son los mismos con la huella SHA-256 indicada en el documento del TFM.
Se usan los archivos de pedidos, ítems del pedido, clientes y pagos.

## Escenarios

E1 (25 %): esquema crudo_e1, 103.884 filas de entrada.
E2 (50 %): esquema crudo_e2, 207.393 filas de entrada.
E3 (100 %): esquema crudo, 415.418 filas de entrada.
E4 (200 %): esquema crudo_e4, 830.836 filas de entrada.

## Cómo repetir las pruebas

1. Descargar los archivos de Olist desde Kaggle.
2. Crear la base de datos tfm_etl_elt en PostgreSQL.
3. Ejecutar sql/01_carga_crudo.sql con psql, ajustando la ruta de los archivos.
4. Ejecutar los scripts de los escenarios E1, E2 y E4.
5. En Apache Hop, crear el proyecto tfm_etl_elt con la carpeta hop y configurar la
   conexión a PostgreSQL. Las tablas finales quedan en el esquema destino_etl.
6. En dbt, copiar profiles_referencia.yml como profiles.yml en la carpeta .dbt del
   usuario y definir la variable PGPASSWORD. Las tablas finales quedan en el esquema elt.
7. Ajustar las rutas al inicio de medicion/correr_pruebas.ps1 y ejecutarlo en
   PowerShell como administrador con: .\correr_pruebas.ps1 -Escenario TODOS
8. Los resultados quedan en resumen_corridas.csv y medianas.csv.