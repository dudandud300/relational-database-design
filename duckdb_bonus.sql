-- после созданного подключения загружаем .csv напрямую через .sql
-- в дальнейшем создадим аналог базы в 3НФ

drop table if exists telco;

create table telco as
select * from 'data/WA_Fn-UseC_-Telco-Customer-Churn.csv';

select count(*) from telco;

-- ожидается 7043

-- в duckdb drop удаляет по одной таблице, поэтому по порядку, сначала зависимые

drop table if exists extra_internet;
drop table if exists extra_phone;
drop table if exists customers;
drop table if exists payment_methods;
drop table if exists contract_types;
drop table if exists internet_types;
drop table if exists genders;

-- справочники

create table genders (
    gender_id smallint primary key,
    name varchar(10) not null unique
);

create table internet_types (
    internet_type_id smallint primary key,
    name varchar(30) not null unique
);

create table contract_types (
    contract_type_id smallint primary key,
    name varchar(20) not null unique
);

create table payment_methods (
    payment_method_id smallint primary key,
    name varchar(30) not null unique
);

-- вставляем данные в справочники

insert into genders (gender_id, name)
values
    (1, 'Female'),
    (2, 'Male');

insert into internet_types (internet_type_id, name)
values
    (1, 'No'),
    (2, 'DSL'),
    (3, 'Fiber optic');

insert into contract_types (contract_type_id, name)
values
    (1, 'Month-to-month'),
    (2, 'One year'),
    (3, 'Two year');

insert into payment_methods (payment_method_id, name)
values
    (1, 'Electronic check'),
    (2, 'Mailed check'),
    (3, 'Bank transfer (automatic)'),
    (4, 'Credit card (automatic)');

-- основная таблица customers
-- в duckdb внешние ключи пишутся сразу в create table, on delete и on update cascade не поддерживаются
-- по умолчанию запись справочника нельзя удалить, пока на нее ссылаются клиенты

create table customers (
    customer_id varchar(10) primary key,
    gender_id smallint not null references genders (gender_id),
    senior_citizen boolean not null,
    partner boolean not null,
    dependents boolean not null,
    tenure integer not null,
    internet_type_id smallint not null references internet_types (internet_type_id),
    phone_service boolean not null,
    paperless_billing boolean not null,
    monthly_charges numeric(10, 2) not null,
    contract_type_id smallint not null references contract_types (contract_type_id),
    payment_method_id smallint not null references payment_methods (payment_method_id),
    total_charges numeric(10, 2) not null,
    churn boolean not null,

    constraint cons_check_tenure check (tenure >= 0),
    constraint cons_check_mth_charges check (monthly_charges > 0),
    constraint cons_check_ttl_charges check (total_charges >= 0)
);

-- допуслуги

create table extra_phone (
    customer_id varchar(10) primary key references customers (customer_id),
    multiple_lines boolean not null
);

create table extra_internet (
    customer_id varchar(10) primary key references customers (customer_id),
    online_security boolean not null,
    online_backup boolean not null,
    device_protection boolean not null,
    tech_support boolean not null,
    streaming_tv boolean not null,
    streaming_movies boolean not null
);

-- переносим данные из telco в нормализованные таблицы

-- у клиентов с tenure = 0 в totalcharges стоит пробел, заменяем на 0

insert into customers
select t.customerID,
       g.gender_id,
       t.SeniorCitizen = 1,
       t.Partner = 'Yes',
       t.Dependents = 'Yes',
       t.tenure,
       i.internet_type_id,
       t.PhoneService = 'Yes',
       t.PaperlessBilling = 'Yes',
       t.MonthlyCharges,
       c.contract_type_id,
       p.payment_method_id,
       coalesce(try_cast(t.TotalCharges as numeric(10, 2)), 0),
       t.Churn = 'Yes'
from telco t
join genders g on g.name = t.gender
join internet_types i on i.name = t.InternetService
join contract_types c on c.name = t.Contract
join payment_methods p on p.name = t.PaymentMethod;

-- допуслуги только у клиентов с телефоном или интернетом

insert into extra_phone
select customerID, MultipleLines = 'Yes'
from telco
where PhoneService = 'Yes';

insert into extra_internet
select customerID, OnlineSecurity = 'Yes', OnlineBackup = 'Yes', DeviceProtection = 'Yes',
       TechSupport = 'Yes', StreamingTV = 'Yes', StreamingMovies = 'Yes'
from telco
where InternetService <> 'No';

-- проверка, ожидается 7043, 7043, 6361, 5517

select 'telco' as table_name, count(*) as row_count from telco
union all
select 'customers', count(*) from customers
union all
select 'extra_phone', count(*) from extra_phone
union all
select 'extra_internet', count(*) from extra_internet;


--