-- Запрос 1 тип Мощность и степень
-- Цель: посчитать количество строк во всех таблицах схемы + степень таблицы customers
-- Ключевые операторы information_schema.tables/columns, COUNT(*), UNION ALL


-- мощность (число строк) таблиц схемы
select 'genders' as table_name, count(*) as row_count from genders
union all
select 'internet_types', count(*) from internet_types
union all
select 'contract_types', count(*) from contract_types
union all
select 'payment_methods', count(*) from payment_methods
union all
select 'customers', count(*) from customers
union all
select 'extra_phone', count(*) from extra_phone
union all
select 'extra_internet', count(*) from extra_internet;

-- результат1

--table_name     |row_count|
---------------+---------+
--genders        |        2|
--internet_types |        3|
--contract_types |        3|
--payment_methods|        4|
--customers      |     7043|
--extra_phone    |     6361|
--extra_internet |     5517|

-- степень (число столбцов) таблицы customers
select count(*) as customers_degree
from information_schema.columns
where table_schema = 'task2'
  and table_name = 'customers';

-- результат 

--customers_degree|
----------------+
--              14|

-- интерпретация: в customers 7043 клиента и 14 столбцов. телефон есть у 6361, интернет у 5517,
-- справочники, разумеется, маленькие - от 2 до 4 строк. их наличие позволяет экономить память избавлясь от дублирования текстовых данныз



-- Запрос 2 тип Агрегат+ GROUP BY
-- Цель: для каждого значения is_senior посчитать количество клиентов, средний monthly_charges, средний tenure_months и долю churn
-- Ключевые операторы GROUP BY, AVG, COUNT, CASE WHEN

select
	senior_citizen,
	count(*) as count_customers,
	round(avg(monthly_charges), 2) as avg_m_charges,
	round(avg(tenure), 2) as avg_tenure,
	round(avg(case when churn then 1.0 else 0 end), 3) as churn_rate
from customers 
group by senior_citizen 
order by senior_citizen desc;

-- результат
--senior_citizen|count_customers|avg_m_charges|avg_tenure|churn_rate|
--------------+---------------+-------------+----------+----------+
--true          |           1142|        79.82|     33.30|      0.417|
--false         |           5901|        61.85|     32.19|      0.236|

-- интерпретация: пожилых клиентов 1142, это примерно 1/6 всех пользователей. платят они больше (79.82 против 61.85),
-- срок обслуживания почти одинаковый (33.3 и 32.2 месяца), а уходят заметно чаще - 0,417 против 0,236.



-- Запрос 3 тип CTAS/VIEW
-- Цель: создать витрину vit_senior_churn: агрегат по (is_senior, contract_code)
-- Ключевые операторы CREATE TABLE AS SELECT или CREATE VIEW

drop view if exists vit_senior_churn;

create view vit_senior_churn as
select c.senior_citizen,
       ct.name as contract_type,
       count(*) as count_customers,
       round(avg(c.monthly_charges), 2) as avg_m_charges,
       round(avg(case when c.churn then 1.0 else 0 end), 3) as churn_rate
from customers c
join contract_types ct on ct.contract_type_id = c.contract_type_id
group by c.senior_citizen, c.contract_type_id, ct.name
order by c.senior_citizen desc, contract_type;

-- результат
--senior_citizen|contract_type |count_customers|avg_m_charges|churn_rate|
--------------+--------------+---------------+-------------+----------+
--true          |Month-to-month|            807|        78.88|     0.546|
--true          |One year      |            190|        83.46|     0.153|
--true          |Two year      |            145|        80.29|     0.041|
--false         |Month-to-month|           3068|        63.12|     0.396|
--false         |One year      |           1283|        62.32|     0.107|
--false         |Two year      |           1550|        58.94|     0.027|

-- интерпретация: чем длиннее договор, тем меньше доля ушедших клиентов. у пожилых с помесячным договором
-- она равна 0.546, с годовым 0.153, с двухлетним 0.041. помесячный договор у большинства пожилых клиентов:
-- 807 против 190 и 145. у остальных клиентов то же самое, но доли ниже: 0.396, 0.107 и 0.027.



-- Запрос 4 тип WHERE+шаблоны
-- Цель: найти пожилых клиентов, у которых customer_id заканчивается на '99' и payment_method содержит слово 'automatic'
-- Ключевые операторы LIKE, ILIKE, AND

select c.customer_id 
from customers c
join payment_methods pm using(payment_method_id) 
where c.senior_citizen and c.customer_id like '%99' and pm.name ilike '%automatic%';

-- результат 
--customer_id|
-------------+

-- интерпретация: пустой результат связан с форматом id - он выглядят как 4цифры-5букв,
-- и ни один из 7043 id не заканчивается цифрой. запрос сформулирован некорректно



-- Запрос 5 тип UPDATE/ALTER
-- Цель добавить колонку age_band через ALTER TABLE и заполнить через UPDATE ... CASE (senior / young) в транзакции
-- Ключевые операторы ALTER TABLE, UPDATE, CASE, BEGIN/ROLLBACK

begin;
alter table customers add column age_band varchar(10);
update customers set age_band = case when senior_citizen then 'senior' else 'young' end;

select age_band, senior_citizen, count(*) as count_customers
from customers 
group by age_band, senior_citizen;

rollback;

-- резульатат
--age_band|senior_citizen|count_customers|
----------+--------------+---------------+
--senior  |true          |           1142|
--young   |false         |           5901|

-- интерпретация колонка появилась и заполнилась для всех 7043 клиентов (1142 + 5901). rollback откатил все изменения с начала транзакции



-- Запрос 6 тип Подзапрос/CTE
-- Цель: пожилые клиенты с tenure_months выше среднего по всем пожилым
-- Ключевые операторы CTE с AVG, коррелированный подзапрос

select c2.customer_id, c2.senior_citizen, c2.tenure 
from customers c2 
where c2.senior_citizen and c2.tenure > 
(select avg(c1.tenure)
from customers c1
where c1.senior_citizen)
order by tenure desc, c2.customer_id
limit 5;

-- результат
--customer_id|senior_citizen|tenure|
-------------+--------------+------+
--0336-PIKEI |true          |    72|
--0795-XCCTE |true          |    72|
--0917-EZOLA |true          |    72|
--1162-ECVII |true          |    72|
--1480-BKXGA |true          |    72|

-- интерпретация: запрос выводит пожилых клиентов, у которых срок обслуживания больше среднего по пожилым (33.3 месяца, считается в подзапросе).\
-- список отсортирован по убыванию срока, сверху клиенты с максимальным сроком 72 месяца. минимальный - 33.3 месяца



-- Запрос 7 тип Для R/Python
-- Цель: выборка для scatter - tenure_months + monthly_charges для пожилых клиентов
-- Ключевые операторы SELECT с WHERE is_senior=TRUE, подготовка для ggplot2

select senior_citizen, tenure, monthly_charges 
from customers
where senior_citizen;

-- результат 
--senior_citizen|tenure|monthly_charges|
----------------+------+---------------+
--true          |     1|          39.65|
--true          |    71|          96.35|
--true          |     2|          95.50|
--true          |     1|          45.25|
--true          |    43|          90.25|

-- интерпретация: запрос оставляет только пожилых клиентов (senior_citizen = true) и выводит их срок
-- обслуживания и ежемесячный платеж. одна строка это один клиент, то есть одна точка на диаграмме рассеяния -
-- для R это будет выглядеть как срок на оси X, платеж на оси Y.
--
--   seniors <- dbGetQuery(con, "select senior_citizen, tenure, monthly_charges
--                               from customers
--                               where senior_citizen")
--   ggplot(seniors, aes(x = tenure, y = monthly_charges)) + geom_point()



-- Запрос 8 тип Простые JOIN
-- Цель: Пожилые клиенты: соединить customers + genders + internet_services + contract_types
-- Ключевые операторы JOIN, WHERE is_senior=TRUE


select c.customer_id, g.name as gender, it.name as internet_type, ct.name as contract_type,
       c.tenure, c.monthly_charges
from customers c
join genders g using (gender_id)
join internet_types it using (internet_type_id)
join contract_types ct using (contract_type_id)
where c.senior_citizen = true
order by c.customer_id;

-- результат
--customer_id|gender|internet_type|contract_type |tenure|monthly_charges|
-------------+------+-------------+--------------+------+---------------+
--0011-IGKFF |Male  |Fiber optic  |Month-to-month|    13|          98.00|
--0013-EXCHZ |Female|Fiber optic  |Month-to-month|     3|          83.90|
--0013-SMEOE |Female|Fiber optic  |Two year      |    71|         109.70|
--0015-UOCOJ |Female|DSL          |Month-to-month|     7|          48.20|
--0021-IKXGC |Female|Fiber optic  |Month-to-month|     1|          72.10|

-- интерпретация: запрос соединяет четыре таблицы (customers, genders, internet_types, contract_types)
-- и выводит пожилых клиентов с расшифровкой: вместо кодов пола, типа интернета и типа договора
-- стоят их названия. для каждого клиента также показаны срок обслуживания и ежемесячный платеж.
-- строки отсортированы по customer_id



-- Запрос 9 тип Сложный JOIN+экспорт
-- Цель: Полная аналитика пожилых клиентов: все словари + COPY TO CSV
-- Ключевые операторы LEFT JOIN, CTAS, COPY

drop table if exists vit_senior_full;
 
create table vit_senior_full as
select c.customer_id, g.name as gender, c.partner, c.dependents, c.tenure,
       it.name as internet_type, c.phone_service, ep.multiple_lines,
       ei.online_security, ei.online_backup, ei.device_protection,
       ei.tech_support, ei.streaming_tv, ei.streaming_movies,
       ct.name as contract_type, c.paperless_billing, pm.name as payment_method,
       c.monthly_charges, c.total_charges, c.churn
from customers c
left join genders g on g.gender_id = c.gender_id
left join internet_types it on it.internet_type_id = c.internet_type_id
left join contract_types ct on ct.contract_type_id = c.contract_type_id
left join payment_methods pm on pm.payment_method_id = c.payment_method_id
left join extra_phone ep on ep.customer_id = c.customer_id
left join extra_internet ei on ei.customer_id = c.customer_id
where c.senior_citizen = true;
 
select customer_id, gender, tenure, internet_type, multiple_lines, online_security,
       contract_type, payment_method, monthly_charges, churn
from vit_senior_full
order by customer_id
limit 5;
 
copy (
SELECT
	customer_id,
	gender,
	partner,
	dependents,
	tenure,
	internet_type,
	phone_service,
	multiple_lines,
	online_security,
	online_backup,
	device_protection,
	tech_support,
	streaming_tv,
	streaming_movies,
	contract_type,
	paperless_billing,
	payment_method,
	monthly_charges,
	total_charges,
	churn
FROM
	vit_senior_full
ORDER BY
	customer_id)
TO STDOUT
WITH (format csv,
header TRUE,
encoding 'UTF8');


-- результат вывода запроса (а не записи .csv)
--customer_id|gender|tenure|internet_type|multiple_lines|online_security|contract_type |payment_method           |monthly_charges|churn|
-------------+------+------+-------------+--------------+---------------+--------------+-------------------------+---------------+-----+
--0011-IGKFF |Male  |    13|Fiber optic  |false         |false          |Month-to-month|Electronic check         |          98.00|true |
--0013-EXCHZ |Female|     3|Fiber optic  |false         |false          |Month-to-month|Mailed check             |          83.90|true |
--0013-SMEOE |Female|    71|Fiber optic  |false         |true           |Two year      |Bank transfer (automatic)|         109.70|false|
--0015-UOCOJ |Female|     7|DSL          |false         |true           |Month-to-month|Electronic check         |          48.20|false|
--0021-IKXGC |Female|     1|Fiber optic  |true          |false          |Month-to-month|Electronic check         |          72.10|false|

--  интерпретация: запрос собирает в таблицу vit_senior_full полные данные о пожилых клиентах.
-- к customers через left join подключены четыре справочника и таблицы допуслуг extra_phone и extra_internet,
-- поэтому вместо кодов стоят названия, а услуги показаны как true/false. Left join сохраняет клиентов,
-- у которых нет строки в допуслугах - для них такие столбцы остаются пустыми (null).
-- готовая таблица выгружается в CSV командой copy.
