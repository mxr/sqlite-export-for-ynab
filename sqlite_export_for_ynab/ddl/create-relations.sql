CREATE TABLE IF NOT EXISTS plans (
    id TEXT PRIMARY KEY
    , name TEXT
    , currency_format_currency_symbol TEXT
    , currency_format_decimal_digits INT
    , currency_format_decimal_separator TEXT
    , currency_format_display_symbol BOOLEAN
    , currency_format_group_separator TEXT
    , currency_format_iso_code TEXT
    , currency_format_symbol_first BOOLEAN
    , last_knowledge_of_server INT
)
;

CREATE TABLE IF NOT EXISTS accounts (
    id TEXT PRIMARY KEY
    , plan_id TEXT
    , balance INT
    , balance_formatted TEXT
    , balance_currency REAL
    , cleared_balance INT
    , cleared_balance_formatted TEXT
    , cleared_balance_currency REAL
    , closed BOOLEAN
    , debt_original_balance INT
    , deleted BOOLEAN
    , direct_import_in_error BOOLEAN
    , direct_import_linked BOOLEAN
    , last_reconciled_at TEXT
    , name TEXT
    , note TEXT
    , on_budget BOOLEAN
    , transfer_payee_id TEXT
    , type TEXT
    , uncleared_balance INT
    , uncleared_balance_formatted TEXT
    , uncleared_balance_currency REAL
    , FOREIGN KEY (plan_id) REFERENCES plans (id)
)
;

CREATE TABLE IF NOT EXISTS account_periodic_values (
    "date" TEXT
    , name TEXT
    , plan_id TEXT
    , account_id TEXT
    , amount INT
    , PRIMARY KEY ("date", name, plan_id, account_id)
    , FOREIGN KEY (plan_id) REFERENCES plans (id)
    , FOREIGN KEY (account_id) REFERENCES accounts (id)
)
;

CREATE TABLE IF NOT EXISTS category_groups (
    id TEXT PRIMARY KEY
    , plan_id TEXT
    , name TEXT
    , hidden BOOLEAN
    , internal BOOLEAN
    , deleted BOOLEAN
    , FOREIGN KEY (plan_id) REFERENCES plans (id)
)
;

CREATE TABLE IF NOT EXISTS categories (
    id TEXT PRIMARY KEY
    , plan_id TEXT
    , category_group_id TEXT
    , category_group_name TEXT
    , name TEXT
    , hidden BOOLEAN
    , internal BOOLEAN
    , original_category_group_id TEXT
    , note TEXT
    , budgeted INT
    , budgeted_formatted TEXT
    , budgeted_currency REAL
    , activity INT
    , activity_formatted TEXT
    , activity_currency REAL
    , balance INT
    , balance_formatted TEXT
    , balance_currency REAL
    , goal_type TEXT
    , goal_needs_whole_amount BOOLEAN
    , goal_day INT
    , goal_cadence INT
    , goal_cadence_frequency INT
    , goal_creation_month TEXT
    , goal_snoozed_at TEXT
    , goal_target INT
    , goal_target_formatted TEXT
    , goal_target_currency REAL
    , goal_target_date TEXT
    , goal_target_month TEXT
    , goal_percentage_complete INT
    , goal_months_to_budget INT
    , goal_under_funded INT
    , goal_under_funded_formatted TEXT
    , goal_under_funded_currency REAL
    , goal_overall_funded INT
    , goal_overall_funded_formatted TEXT
    , goal_overall_funded_currency REAL
    , goal_overall_left INT
    , goal_overall_left_formatted TEXT
    , goal_overall_left_currency REAL
    , deleted BOOLEAN
    , FOREIGN KEY (plan_id) REFERENCES plans (id)
    , FOREIGN KEY (category_group_id) REFERENCES category_groups (id)
)
;

CREATE TABLE IF NOT EXISTS payees (
    id TEXT PRIMARY KEY
    , plan_id TEXT
    , name TEXT
    , transfer_account_id TEXT
    , deleted BOOLEAN
    , hidden BOOLEAN
    , categorization TEXT
    , default_category_id TEXT
    , FOREIGN KEY (plan_id) REFERENCES plans (id)
)
;

CREATE TABLE IF NOT EXISTS transactions (
    id TEXT PRIMARY KEY
    , plan_id TEXT
    , account_id TEXT
    , account_name TEXT
    , amount INT
    , amount_formatted TEXT
    , amount_currency REAL
    , approved BOOLEAN
    , category_id TEXT
    , category_name TEXT
    , cleared TEXT
    , "date" TEXT
    , debt_transaction_type TEXT
    , deleted BOOLEAN
    , flag_color TEXT
    , flag_name TEXT
    , import_id TEXT
    , import_payee_name TEXT
    , import_payee_name_original TEXT
    , matched_transaction_id TEXT
    , memo TEXT
    , payee_id TEXT
    , payee_name TEXT
    , transfer_account_id TEXT
    , transfer_transaction_id TEXT
    , FOREIGN KEY (plan_id) REFERENCES plans (id)
    , FOREIGN KEY (account_id) REFERENCES accounts (id)
    , FOREIGN KEY (category_id) REFERENCES categories (id)
    , FOREIGN KEY (payee_id) REFERENCES payees (id)
)
;

CREATE TABLE IF NOT EXISTS subtransactions (
    id TEXT PRIMARY KEY
    , plan_id TEXT
    , amount INT
    , amount_formatted TEXT
    , amount_currency REAL
    , category_id TEXT
    , category_name TEXT
    , deleted BOOLEAN
    , memo TEXT
    , payee_id TEXT
    , payee_name TEXT
    , transaction_id TEXT
    , transfer_account_id TEXT
    , transfer_transaction_id TEXT
    , FOREIGN KEY (plan_id) REFERENCES plans (id)
    , FOREIGN KEY (transfer_account_id) REFERENCES accounts (id)
    , FOREIGN KEY (category_id) REFERENCES categories (id)
    , FOREIGN KEY (payee_id) REFERENCES payees (id)
    , FOREIGN KEY (transaction_id) REFERENCES transactions (id)
)
;

CREATE VIEW IF NOT EXISTS flat_transactions AS
SELECT
    t.id AS transaction_id
    , st.id AS subtransaction_id
    , t.plan_id
    , t.account_id
    , t.account_name
    , t.cleared
    , t."date"
    , t.debt_transaction_type
    , t.flag_color
    , t.flag_name
    , t.import_id
    , t.import_payee_name
    , t.import_payee_name_original
    , t.matched_transaction_id
    , c.category_group_id
    , c.category_group_name
    , COALESCE(st.id, t.id) AS id
    , COALESCE(st.amount, t.amount) AS amount
    , COALESCE(st.amount_formatted, t.amount_formatted) AS amount_formatted
    , COALESCE(st.amount_currency, t.amount_currency) AS amount_currency
    , CASE
        WHEN st.id IS NULL THEN t.category_id ELSE st.category_id END
        AS category_id
    , CASE
        WHEN st.id IS NULL THEN t.category_name ELSE st.category_name END
        AS category_name
    , COALESCE(NULLIF(st.memo, ''), NULLIF(t.memo, '')) AS memo
    , COALESCE(st.payee_id, t.payee_id) AS payee_id
    , COALESCE(st.payee_name, t.payee_name) AS payee_name
    , COALESCE(st.transfer_account_id, t.transfer_account_id)
        AS transfer_account_id
    , COALESCE(st.transfer_transaction_id, t.transfer_transaction_id)
        AS transfer_transaction_id
FROM
    transactions AS t
LEFT JOIN subtransactions AS st
    ON (
        t.plan_id = st.plan_id
        AND t.id = st.transaction_id
    )
INNER JOIN categories AS c
    ON (
        t.plan_id = c.plan_id
        AND c.id
        = CASE
            WHEN st.id IS NULL THEN t.category_id ELSE st.category_id
        END
    )
WHERE
    TRUE
    AND t.approved
    AND NOT COALESCE(st.deleted, t.deleted)
;

CREATE TABLE IF NOT EXISTS scheduled_transactions (
    id TEXT PRIMARY KEY
    , plan_id TEXT
    , account_id TEXT
    , account_name TEXT
    , amount INT
    , amount_formatted TEXT
    , amount_currency REAL
    , category_id TEXT
    , category_name TEXT
    , date_first TEXT
    , date_next TEXT
    , deleted BOOLEAN
    , flag_color TEXT
    , flag_name TEXT
    , frequency TEXT
    , memo TEXT
    , payee_id TEXT
    , payee_name TEXT
    , transfer_account_id TEXT
    , FOREIGN KEY (plan_id) REFERENCES plans (id)
    , FOREIGN KEY (account_id) REFERENCES accounts (id)
    , FOREIGN KEY (category_id) REFERENCES categories (id)
    , FOREIGN KEY (payee_id) REFERENCES payees (id)
    , FOREIGN KEY (transfer_account_id) REFERENCES accounts (id)
)
;

CREATE TABLE IF NOT EXISTS scheduled_subtransactions (
    id TEXT PRIMARY KEY
    , plan_id TEXT
    , scheduled_transaction_id TEXT
    , amount INT
    , amount_formatted TEXT
    , amount_currency REAL
    , memo TEXT
    , payee_id TEXT
    , payee_name TEXT
    , category_id TEXT
    , category_name TEXT
    , transfer_account_id TEXT
    , deleted BOOLEAN
    , FOREIGN KEY (plan_id) REFERENCES plans (id)
    , FOREIGN KEY (transfer_account_id) REFERENCES accounts (id)
    , FOREIGN KEY (category_id) REFERENCES categories (id)
    , FOREIGN KEY (payee_id) REFERENCES payees (id)
    , FOREIGN KEY (
        scheduled_transaction_id
    ) REFERENCES scheduled_transactions (id)
)
;

CREATE VIEW IF NOT EXISTS scheduled_flat_transactions AS
SELECT
    t.id AS transaction_id
    , st.id AS subtransaction_id
    , t.plan_id
    , t.account_id
    , t.account_name
    , t.date_first
    , t.date_next
    , t.flag_color
    , t.flag_name
    , t.frequency
    , c.category_group_id
    , c.category_group_name
    , COALESCE(st.payee_name, t.payee_name) AS payee_name
    , COALESCE(st.id, t.id) AS id
    , COALESCE(st.amount, t.amount) AS amount
    , COALESCE(st.amount_formatted, t.amount_formatted) AS amount_formatted
    , COALESCE(st.amount_currency, t.amount_currency) AS amount_currency
    , CASE
        WHEN st.id IS NULL THEN t.category_id ELSE st.category_id END
        AS category_id
    , CASE
        WHEN st.id IS NULL THEN t.category_name ELSE st.category_name END
        AS category_name
    , COALESCE(NULLIF(st.memo, ''), NULLIF(t.memo, '')) AS memo
    , COALESCE(st.payee_id, t.payee_id) AS payee_id
    , COALESCE(st.transfer_account_id, t.transfer_account_id)
        AS transfer_account_id
FROM
    scheduled_transactions AS t
LEFT JOIN scheduled_subtransactions AS st
    ON (
        t.plan_id = st.plan_id
        AND t.id = st.scheduled_transaction_id
    )
INNER JOIN categories AS c
    ON (
        t.plan_id = c.plan_id
        AND c.id
        = CASE
            WHEN st.id IS NULL THEN t.category_id ELSE st.category_id
        END
    )
WHERE
    TRUE
    AND NOT COALESCE(st.deleted, t.deleted)
;
