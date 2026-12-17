# Проектирование баз данных и Telco Churn

**PostgreSQL, DuckDB, R**

**Данные** · [Telco Churn](https://www.kaggle.com/datasets/blastchar/telco-customer-churn) · [Отзывы о товарах](https://www.kaggle.com/datasets/mexwell/womens-e-commerce-clothing-reviews) · [ВЦИОМ 2024](https://wciom.ru/analytical-reviews/analiticheskii-obzor/schaste-v-rossii-monitoring-20112024) · [ВЦИОМ 2025](https://wciom.ru/analytical-reviews/analiticheskii-obzor/schaste-v-rossii-monitoring-16042025)

Для SQL нужен только CSV Telco. Отзывы и опросы ВЦИОМ использованы в двух отдельных заданиях по проектированию баз. [Файлы и условия доступа](data/README.md)

Как разложить плоскую выгрузку из 7 043 строк и 21 столбца по связанным таблицам? В [отчете Telco](telco_report.pdf) разбираю словари, связи, типы данных и аналитические запросы.

Два самостоятельных примера проектирования представлены в формате draw.io. [Товары и отзывы](design/products.drawio) связывают товары, покупателей и оценки. [Мониторинг](design/survey.drawio) показывает, как сопоставлять вопросы из разных волн. В [папке со схемами](design/) лежат словари 2024 и 2025 годов.

## Как повторить расчет

Используйте пустую тестовую БД PostgreSQL. Скрипт DDL удаляет одноименные таблицы. Создайте схему task2 и выполните `SET search_path TO task2;` перед [DDL](telco_ddl.sql) и [запросами](queries.sql). Между ними запустите [загрузку на R](r_bonus.R) с DBI и RPostgres. Задайте PGDATABASE, PGUSER и PGPASSWORD для локального подключения. Для отдельного варианта запустите [SQL для DuckDB](duckdb_bonus.sql) из папки проекта.

<details>
<summary>Источники данных и цитирование</summary>

- BlastChar. [Telco Customer Churn](https://www.kaggle.com/datasets/blastchar/telco-customer-churn). Kaggle. Пример данных IBM.
- mexwell. [Women’s E-Commerce Clothing Reviews](https://www.kaggle.com/datasets/mexwell/womens-e-commerce-clothing-reviews). Kaggle. Пример данных для схемы базы отзывов.
- ВЦИОМ. «Счастье в России: мониторинг». Материалы от [20 ноября 2024 года](https://wciom.ru/analytical-reviews/analiticheskii-obzor/schaste-v-rossii-monitoring-20112024) и [16 апреля 2025 года](https://wciom.ru/analytical-reviews/analiticheskii-obzor/schaste-v-rossii-monitoring-16042025).

</details>
