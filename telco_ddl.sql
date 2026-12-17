drop table if exists extra_internet, extra_phone, customers,
                     payment_methods, contract_types, internet_types, genders cascade;

-- справочники

create table genders (
	gender_id smallint primary key,
	name VARCHAR(10) not null unique
);

create table internet_types (
    internet_type_id smallint primary key,
    name varchar(30) not null unique
);
 
CREATE TABLE contract_types (
    contract_type_id smallint primary key,
    name varchar(20) not null unique
);
 
CREATE TABLE payment_methods (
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

create table customers (
	customer_id VARCHAR(10) primary key,
    gender_id smallint not null,
    senior_citizen BOOLEAN not null,
    partner BOOLEAN not null,
    dependents BOOLEAN not null,
    tenure INTEGER not null,
    internet_type_id smallint not null,
    phone_service BOOLEAN not null,
    paperless_billing BOOLEAN not null,
    monthly_charges numeric(10, 2) not null,
    contract_type_id smallint not null,
    payment_method_id smallint not null,
    total_charges numeric(10, 2) not null, -- у клиентов с tenure_months = 0 в CSV стоит пробел, прии загрузке
    										-- он через R скрипт заменяется на 0
	churn BOOLEAN not null,
	
	-- ограничения из задания 
	constraint cons_check_tenure check (tenure >= 0),
	constraint cons_check_mth_charges check (monthly_charges > 0),
	constraint cons_check_ttl_charges check (total_charges  >= 0),
	
	-- необходимые ограничения
	-- ограничение по FK не позволит внести наблюдения с неверными кодами
	-- ограничение на удаление не позволит удалить значение справочника, пока его используют клиенты
	-- ограничение на обновление автоматически поменяет коды у всех пользователей при обновлении в справочнике
	
    constraint fk_customers_gender foreign key (gender_id) references genders (gender_id) 
    on update cascade 
    on delete restrict,
	
    constraint fk_customers_internet foreign key (internet_type_id) references internet_types (internet_type_id)
    on update cascade 
    on delete restrict,
    
	constraint fk_customers_contract foreign key (contract_type_id) references contract_types (contract_type_id)
	on update cascade 
	on delete restrict,
	
	constraint fk_customers_payment foreign key (payment_method_id) references payment_methods (payment_method_id)
	on update cascade 
	on delete restrict
);


CREATE TABLE extra_phone (
    customer_id    VARCHAR(10) PRIMARY KEY,
    multiple_lines BOOLEAN     NOT NULL
);
 

 
CREATE TABLE extra_internet (
    customer_id       VARCHAR(10) PRIMARY KEY,
    online_security   BOOLEAN     NOT NULL,
    online_backup     BOOLEAN     NOT NULL,
    device_protection BOOLEAN     NOT NULL,
    tech_support      BOOLEAN     NOT NULL,
    streaming_tv      BOOLEAN     NOT NULL,
    streaming_movies  BOOLEAN     NOT NULL
);
 
-- удаление клиента последовательно удаляет и его строки допуслуг через cascade

alter table extra_phone
    add constraint fk_extra_phone foreign key (customer_id)
    references customers (customer_id) 
    on update cascade
    on delete cascade;

alter table extra_internet
    add constraint fk_extra_internet foreign key (customer_id)
    references customers (customer_id)
    on update cascade 
    on delete cascade;

-- блок комментариев. комментируем и сущности, и атрибуты

comment on table genders is 'справочник полов клиентов';
comment on column genders.gender_id is 'код пола';
comment on column genders.name is 'название пола';
 
comment on table internet_types is 'справочник типов интернет-подключения';
comment on column internet_types.internet_type_id is 'код типа подключения';
comment on column internet_types.name is 'название типа подключения';
 
comment on table contract_types is 'справочник типов договора';
comment on column contract_types.contract_type_id is 'код типа договора';
comment on column contract_types.name is 'название типа договора';
 
comment on table payment_methods is 'справочник способов оплаты';
comment on column payment_methods.payment_method_id is 'код способа оплаты';
comment on column payment_methods.name is 'название способа оплаты';
 
comment on table customers is 'клиенты, одна строка на одного клиента';
comment on column customers.customer_id is 'id клиента';
comment on column customers.gender_id is 'пол клиента, ссылка на genders';
comment on column customers.senior_citizen is 'пенсионер или нет';
comment on column customers.partner is 'есть ли партнер';
comment on column customers.dependents is 'есть ли иждивенцы';
comment on column customers.tenure is 'сколько месяцев клиент с нами';
comment on column customers.internet_type_id is 'тип интернета, ссылка на internet_types';
comment on column customers.phone_service is 'подключена ли телефония';
comment on column customers.paperless_billing is 'электронные счета вместо бумажных';
comment on column customers.monthly_charges is 'ежемесячный платеж';
comment on column customers.contract_type_id is 'тип договора, ссылка на contract_types';
comment on column customers.payment_method_id is 'способ оплаты, ссылка на payment_methods';
comment on column customers.total_charges is 'сумма начислений за все время, у новых клиентов 0';
comment on column customers.churn is 'ушел клиент или нет';
 
comment on table extra_phone is 'допуслуги телефонии, строка есть только у клиентов с подключенным телефоном';
comment on column extra_phone.customer_id is 'id клиента, ссылка на customers';
comment on column extra_phone.multiple_lines is 'подключено ли несколько линий';
 
comment on table extra_internet is 'допуслуги интернета, строка есть только у клиентов с интернетом';
comment on column extra_internet.customer_id is 'id клиента, ссылка на customers';
comment on column extra_internet.online_security is 'онлайн-защита';
comment on column extra_internet.online_backup is 'резервное копирование';
comment on column extra_internet.device_protection is 'защита устройств';
comment on column extra_internet.tech_support is 'техподдержка';
comment on column extra_internet.streaming_tv is 'стриминг тв';
comment on column extra_internet.streaming_movies is 'стриминг фильмов';
