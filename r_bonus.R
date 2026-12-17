# Дополнительное задание B.3

library(DBI)
library(RPostgres)

con <- dbConnect(Postgres(), dbname = Sys.getenv("PGDATABASE"), host = "localhost",
                 port = 5432, user = Sys.getenv("PGUSER"), password = Sys.getenv("PGPASSWORD"))

# таблицы лежат в схеме task2
dbExecute(con, "set search_path to task2")

# читаем все как текст
telco <- read.csv("data/WA_Fn-UseC_-Telco-Customer-Churn.csv", colClasses = "character")

# у клиентов с tenure = 0 согласно тз в TotalCharges стоит пробел - заменяем на 0
telco$TotalCharges <- as.numeric(trimws(telco$TotalCharges))
telco$TotalCharges[is.na(telco$TotalCharges)] <- 0

# коды справочников берем прямо из базы
genders <- dbReadTable(con, "genders")
genders
internet_types <- dbReadTable(con, "internet_types")
internet_types
contract_types <- dbReadTable(con, "contract_types")
contract_types
payment_methods <- dbReadTable(con, "payment_methods")
payment_methods

# основная таблица customers
customers <- data.frame(
  customer_id       = telco$customerID,
  gender_id         = genders$gender_id[match(telco$gender, genders$name)],
  senior_citizen    = telco$SeniorCitizen == "1",
  partner           = telco$Partner == "Yes",
  dependents        = telco$Dependents == "Yes",
  tenure            = as.integer(telco$tenure),
  internet_type_id  = internet_types$internet_type_id[match(telco$InternetService, internet_types$name)],
  phone_service     = telco$PhoneService == "Yes",
  paperless_billing = telco$PaperlessBilling == "Yes",
  monthly_charges   = as.numeric(telco$MonthlyCharges),
  contract_type_id  = contract_types$contract_type_id[match(telco$Contract, contract_types$name)],
  payment_method_id = payment_methods$payment_method_id[match(telco$PaymentMethod, payment_methods$name)],
  total_charges     = telco$TotalCharges,
  churn             = telco$Churn == "Yes"
)

# только клиенты с телефоном
with_phone <- telco[telco$PhoneService == "Yes", ]
extra_phone <- data.frame(
  customer_id    = with_phone$customerID,
  multiple_lines = with_phone$MultipleLines == "Yes"
)

# только клиенты с интернетом
with_internet <- telco[telco$InternetService != "No", ]
extra_internet <- data.frame(
  customer_id       = with_internet$customerID,
  online_security   = with_internet$OnlineSecurity == "Yes",
  online_backup     = with_internet$OnlineBackup == "Yes",
  device_protection = with_internet$DeviceProtection == "Yes",
  tech_support      = with_internet$TechSupport == "Yes",
  streaming_tv      = with_internet$StreamingTV == "Yes",
  streaming_movies  = with_internet$StreamingMovies == "Yes"
)

# записываем данные. поскольку у нас стоят ограничения на "экстра" - сперва загружаем таблицу пользователей
dbWriteTable(con, "customers", customers, append = TRUE, row.names = FALSE)
dbWriteTable(con, "extra_phone", extra_phone, append = TRUE, row.names = FALSE)
dbWriteTable(con, "extra_internet", extra_internet, append = TRUE, row.names = FALSE)

# проверка
dbGetQuery(con, "select count(*) from customers")
dbGetQuery(con, "select count(*) from extra_phone")
dbGetQuery(con, "select count(*) from extra_internet")

dbDisconnect(con)
