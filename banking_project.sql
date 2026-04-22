-- ============================================================
--   ADVANCED BANKING & FINANCE SYSTEM — MySQL Project
--   Author  : Jigyasa Yadav
--   Topics  : Schema Design, Complex Queries, Stored Procedures,
--             Triggers, Indexes, Views, Analytics
-- ============================================================

-- ─────────────────────────────────────────────
--  0. SETUP
-- ─────────────────────────────────────────────
CREATE DATABASE IF NOT EXISTS banking_system;
USE banking_system;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS audit_log, loan_payments, loans, transactions,
                     accounts, customers, branches, account_types;
SET FOREIGN_KEY_CHECKS = 1;


-- ─────────────────────────────────────────────
--  1. SCHEMA DESIGN
-- ─────────────────────────────────────────────

CREATE TABLE branches (
    branch_id     INT AUTO_INCREMENT PRIMARY KEY,
    branch_name   VARCHAR(100) NOT NULL,
    city          VARCHAR(50)  NOT NULL,
    state         VARCHAR(50)  NOT NULL,
    ifsc_code     VARCHAR(20)  UNIQUE NOT NULL
);

CREATE TABLE account_types (
    type_id       INT AUTO_INCREMENT PRIMARY KEY,
    type_name     VARCHAR(50)  NOT NULL,   -- Savings, Current, FD, RD
    interest_rate DECIMAL(5,2) NOT NULL,   -- annual %
    min_balance   DECIMAL(12,2) DEFAULT 0
);

CREATE TABLE customers (
    customer_id   INT AUTO_INCREMENT PRIMARY KEY,
    full_name     VARCHAR(100) NOT NULL,
    email         VARCHAR(100) UNIQUE NOT NULL,
    phone         VARCHAR(15)  NOT NULL,
    dob           DATE         NOT NULL,
    kyc_verified  BOOLEAN      DEFAULT FALSE,
    created_at    TIMESTAMP    DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE accounts (
    account_id    INT AUTO_INCREMENT PRIMARY KEY,
    customer_id   INT          NOT NULL,
    branch_id     INT          NOT NULL,
    type_id       INT          NOT NULL,
    account_no    VARCHAR(20)  UNIQUE NOT NULL,
    balance       DECIMAL(12,2) DEFAULT 0,
    status        ENUM('Active','Frozen','Closed') DEFAULT 'Active',
    opened_at     TIMESTAMP    DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (branch_id)   REFERENCES branches(branch_id),
    FOREIGN KEY (type_id)     REFERENCES account_types(type_id)
);

CREATE TABLE transactions (
    txn_id        INT AUTO_INCREMENT PRIMARY KEY,
    account_id    INT          NOT NULL,
    txn_type      ENUM('Credit','Debit','Transfer') NOT NULL,
    amount        DECIMAL(12,2) NOT NULL,
    ref_account   INT          DEFAULT NULL,   -- target account for Transfer
    description   VARCHAR(255),
    txn_date      TIMESTAMP    DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (account_id)  REFERENCES accounts(account_id)
);

CREATE TABLE loans (
    loan_id       INT AUTO_INCREMENT PRIMARY KEY,
    customer_id   INT          NOT NULL,
    branch_id     INT          NOT NULL,
    loan_type     ENUM('Home','Car','Personal','Education') NOT NULL,
    principal     DECIMAL(12,2) NOT NULL,
    interest_rate DECIMAL(5,2) NOT NULL,
    tenure_months INT          NOT NULL,
    emi           DECIMAL(12,2) NOT NULL,
    disbursed_on  DATE         NOT NULL,
    status        ENUM('Active','Closed','Defaulted') DEFAULT 'Active',
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (branch_id)   REFERENCES branches(branch_id)
);

CREATE TABLE loan_payments (
    payment_id    INT AUTO_INCREMENT PRIMARY KEY,
    loan_id       INT          NOT NULL,
    amount_paid   DECIMAL(12,2) NOT NULL,
    paid_on       DATE         NOT NULL,
    FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
);

CREATE TABLE audit_log (
    log_id        INT AUTO_INCREMENT PRIMARY KEY,
    table_name    VARCHAR(50)  NOT NULL,
    action        ENUM('INSERT','UPDATE','DELETE') NOT NULL,
    description   TEXT,
    logged_at     TIMESTAMP    DEFAULT CURRENT_TIMESTAMP
);


-- ─────────────────────────────────────────────
--  2. INDEXING  (performance tuning)
-- ─────────────────────────────────────────────

-- Speed up transaction lookups by account + date
CREATE INDEX idx_txn_account_date  ON transactions(account_id, txn_date);
-- Speed up loan lookups by customer
CREATE INDEX idx_loan_customer     ON loans(customer_id);
-- Speed up balance queries
CREATE INDEX idx_account_balance   ON accounts(balance);
-- Speed up customer search by name
CREATE INDEX idx_customer_name     ON customers(full_name);


-- ─────────────────────────────────────────────
--  3. SAMPLE DATA
-- ─────────────────────────────────────────────

INSERT INTO branches (branch_name, city, state, ifsc_code) VALUES
('MG Road Branch',      'Bangalore',  'Karnataka',   'BANK0001001'),
('Connaught Place',     'New Delhi',  'Delhi',        'BANK0001002'),
('Marine Lines Branch', 'Mumbai',     'Maharashtra',  'BANK0001003'),
('Salt Lake Branch',    'Kolkata',    'West Bengal',  'BANK0001004'),
('Dehradun Main',       'Dehradun',   'Uttarakhand',  'BANK0001005');

INSERT INTO account_types (type_name, interest_rate, min_balance) VALUES
('Savings',  3.50,  1000.00),
('Current',  0.00,  5000.00),
('FD',       6.75, 10000.00),
('RD',       5.50,   500.00);

INSERT INTO customers (full_name, email, phone, dob, kyc_verified) VALUES
('Aarav Sharma',   'aarav@email.com',   '9876543210', '1990-04-15', TRUE),
('Priya Mehta',    'priya@email.com',   '9123456780', '1985-08-22', TRUE),
('Rohit Verma',    'rohit@email.com',   '9988776655', '1992-12-01', FALSE),
('Sneha Rao',      'sneha@email.com',   '9871234560', '1998-03-18', TRUE),
('Karan Singh',    'karan@email.com',   '9001234567', '1988-07-09', TRUE),
('Meera Joshi',    'meera@email.com',   '9812345670', '1995-11-25', TRUE),
('Amit Patel',     'amit@email.com',    '9723456781', '1983-06-30', FALSE),
('Divya Nair',     'divya@email.com',   '9634567892', '2000-01-14', TRUE);

INSERT INTO accounts (customer_id, branch_id, type_id, account_no, balance, status) VALUES
(1, 1, 1, 'ACC1000001', 125000.00, 'Active'),
(1, 1, 3, 'ACC1000002', 500000.00, 'Active'),
(2, 2, 1, 'ACC1000003',  45000.00, 'Active'),
(3, 3, 2, 'ACC1000004',  12000.00, 'Frozen'),
(4, 5, 1, 'ACC1000005',  78000.00, 'Active'),
(5, 1, 1, 'ACC1000006', 230000.00, 'Active'),
(6, 4, 4, 'ACC1000007',  15000.00, 'Active'),
(7, 2, 1, 'ACC1000008',   3000.00, 'Active'),
(8, 3, 1, 'ACC1000009',  99000.00, 'Active');

INSERT INTO transactions (account_id, txn_type, amount, ref_account, description, txn_date) VALUES
(1, 'Credit',   50000.00, NULL, 'Salary Credit',          '2025-01-01 09:00:00'),
(1, 'Debit',    10000.00, NULL, 'Utility Bill',           '2025-01-05 11:30:00'),
(1, 'Transfer', 20000.00, 3,   'Rent Transfer',           '2025-01-10 14:00:00'),
(3, 'Credit',   20000.00, NULL, 'Transfer Received',      '2025-01-10 14:01:00'),
(5, 'Credit',   78000.00, NULL, 'Initial Deposit',        '2025-01-12 10:00:00'),
(5, 'Debit',    15000.00, NULL, 'Shopping',               '2025-02-01 16:00:00'),
(6, 'Credit',  100000.00, NULL, 'Business Income',        '2025-02-05 09:30:00'),
(6, 'Debit',    30000.00, NULL, 'Equipment Purchase',     '2025-02-10 12:00:00'),
(8, 'Credit',    5000.00, NULL, 'Cash Deposit',           '2025-02-15 08:00:00'),
(9, 'Credit',   99000.00, NULL, 'FD Maturity Credit',     '2025-03-01 10:00:00'),
(1, 'Debit',     5000.00, NULL, 'ATM Withdrawal',         '2025-03-05 18:00:00'),
(3, 'Debit',    10000.00, NULL, 'Online Purchase',        '2025-03-08 20:00:00'),
(6, 'Transfer', 50000.00, 9,   'Investment Transfer',     '2025-03-10 11:00:00'),
(9, 'Credit',   50000.00, NULL, 'Transfer Received',      '2025-03-10 11:01:00');

INSERT INTO loans (customer_id, branch_id, loan_type, principal, interest_rate, tenure_months, emi, disbursed_on, status) VALUES
(1, 1, 'Home',      5000000.00, 8.5,  240, 43391.00, '2022-06-01', 'Active'),
(2, 2, 'Car',        800000.00, 9.0,   60, 16607.00, '2023-01-15', 'Active'),
(4, 5, 'Personal',   200000.00, 12.0,  24,  9415.00, '2024-03-01', 'Active'),
(5, 1, 'Education', 1500000.00, 7.5,  120, 17862.00, '2021-08-01', 'Active'),
(7, 2, 'Personal',   100000.00, 13.0,  12,  8932.00, '2023-05-01', 'Closed');

INSERT INTO loan_payments (loan_id, amount_paid, paid_on) VALUES
(1, 43391.00, '2025-01-01'), (1, 43391.00, '2025-02-01'), (1, 43391.00, '2025-03-01'),
(2, 16607.00, '2025-01-15'), (2, 16607.00, '2025-02-15'),
(3,  9415.00, '2025-01-01'), (3,  9415.00, '2025-02-01'),
(4, 17862.00, '2025-01-01'),
(5,  8932.00, '2023-06-01'), (5,  8932.00, '2023-07-01');


-- ─────────────────────────────────────────────
--  4. VIEWS  (reusable analytics)
-- ─────────────────────────────────────────────

-- View 1: Customer portfolio summary
CREATE OR REPLACE VIEW vw_customer_portfolio AS
SELECT
    c.customer_id,
    c.full_name,
    COUNT(DISTINCT a.account_id)          AS total_accounts,
    SUM(a.balance)                        AS total_balance,
    COUNT(DISTINCT l.loan_id)             AS active_loans,
    COALESCE(SUM(l.principal), 0)         AS total_loan_principal,
    c.kyc_verified
FROM customers c
LEFT JOIN accounts a ON c.customer_id = a.customer_id AND a.status = 'Active'
LEFT JOIN loans   l ON c.customer_id = l.customer_id  AND l.status = 'Active'
GROUP BY c.customer_id, c.full_name, c.kyc_verified;

-- View 2: Monthly transaction summary per account
CREATE OR REPLACE VIEW vw_monthly_txn_summary AS
SELECT
    a.account_no,
    c.full_name,
    DATE_FORMAT(t.txn_date, '%Y-%m')      AS month,
    SUM(CASE WHEN t.txn_type = 'Credit'   THEN t.amount ELSE 0 END) AS total_credit,
    SUM(CASE WHEN t.txn_type = 'Debit'    THEN t.amount ELSE 0 END) AS total_debit,
    SUM(CASE WHEN t.txn_type = 'Transfer' THEN t.amount ELSE 0 END) AS total_transfer,
    COUNT(*)                               AS txn_count
FROM transactions t
JOIN accounts  a ON t.account_id  = a.account_id
JOIN customers c ON a.customer_id = c.customer_id
GROUP BY a.account_no, c.full_name, month;

-- View 3: Loan repayment tracker
CREATE OR REPLACE VIEW vw_loan_tracker AS
SELECT
    l.loan_id,
    c.full_name,
    l.loan_type,
    l.principal,
    l.emi,
    l.tenure_months,
    COALESCE(SUM(lp.amount_paid), 0)                          AS total_paid,
    l.principal - COALESCE(SUM(lp.amount_paid), 0)           AS outstanding,
    ROUND(COALESCE(SUM(lp.amount_paid),0) / l.principal*100, 2) AS pct_repaid,
    l.status
FROM loans l
JOIN customers    c  ON l.customer_id = c.customer_id
LEFT JOIN loan_payments lp ON l.loan_id = lp.loan_id
GROUP BY l.loan_id, c.full_name, l.loan_type,
         l.principal, l.emi, l.tenure_months, l.status;


-- ─────────────────────────────────────────────
--  5. STORED PROCEDURES
-- ─────────────────────────────────────────────

DELIMITER $$

-- Procedure 1: Transfer funds between accounts
CREATE PROCEDURE sp_transfer_funds(
    IN  p_from_account INT,
    IN  p_to_account   INT,
    IN  p_amount       DECIMAL(12,2),
    OUT p_status       VARCHAR(100)
)
BEGIN
    DECLARE v_balance   DECIMAL(12,2);
    DECLARE v_from_status VARCHAR(10);
    DECLARE v_to_status   VARCHAR(10);

    -- Validate source account
    SELECT balance, status INTO v_balance, v_from_status
    FROM accounts WHERE account_id = p_from_account;

    SELECT status INTO v_to_status
    FROM accounts WHERE account_id = p_to_account;

    IF v_from_status != 'Active' THEN
        SET p_status = 'ERROR: Source account is not active.';
    ELSEIF v_to_status != 'Active' THEN
        SET p_status = 'ERROR: Destination account is not active.';
    ELSEIF v_balance < p_amount THEN
        SET p_status = 'ERROR: Insufficient balance.';
    ELSEIF p_amount <= 0 THEN
        SET p_status = 'ERROR: Invalid transfer amount.';
    ELSE
        START TRANSACTION;
            UPDATE accounts SET balance = balance - p_amount WHERE account_id = p_from_account;
            UPDATE accounts SET balance = balance + p_amount WHERE account_id = p_to_account;
            INSERT INTO transactions (account_id, txn_type, amount, ref_account, description)
                VALUES (p_from_account, 'Transfer', p_amount, p_to_account, 'Fund Transfer');
            INSERT INTO transactions (account_id, txn_type, amount, ref_account, description)
                VALUES (p_to_account, 'Credit', p_amount, p_from_account, 'Transfer Received');
        COMMIT;
        SET p_status = CONCAT('SUCCESS: Transferred ₹', p_amount, ' from Account ', p_from_account, ' to ', p_to_account);
    END IF;
END$$

-- Procedure 2: Calculate EMI for a new loan
CREATE PROCEDURE sp_calculate_emi(
    IN  p_principal     DECIMAL(12,2),
    IN  p_annual_rate   DECIMAL(5,2),
    IN  p_tenure_months INT,
    OUT p_emi           DECIMAL(12,2),
    OUT p_total_payable DECIMAL(12,2),
    OUT p_total_interest DECIMAL(12,2)
)
BEGIN
    DECLARE v_monthly_rate DECIMAL(10,6);
    SET v_monthly_rate = p_annual_rate / (12 * 100);

    IF v_monthly_rate = 0 THEN
        SET p_emi = p_principal / p_tenure_months;
    ELSE
        SET p_emi = p_principal *
                    (v_monthly_rate * POW(1 + v_monthly_rate, p_tenure_months)) /
                    (POW(1 + v_monthly_rate, p_tenure_months) - 1);
    END IF;

    SET p_total_payable  = ROUND(p_emi * p_tenure_months, 2);
    SET p_total_interest = ROUND(p_total_payable - p_principal, 2);
    SET p_emi            = ROUND(p_emi, 2);
END$$

-- Procedure 3: Generate account statement for a date range
CREATE PROCEDURE sp_account_statement(
    IN p_account_id INT,
    IN p_from_date  DATE,
    IN p_to_date    DATE
)
BEGIN
    SELECT
        t.txn_id,
        t.txn_type,
        t.amount,
        t.description,
        t.txn_date,
        SUM(CASE WHEN t.txn_type = 'Credit'
                 THEN  t.amount ELSE -t.amount END)
            OVER (PARTITION BY t.account_id ORDER BY t.txn_date) AS running_balance
    FROM transactions t
    WHERE t.account_id = p_account_id
      AND DATE(t.txn_date) BETWEEN p_from_date AND p_to_date
    ORDER BY t.txn_date;
END$$

-- Procedure 4: Flag defaulted loans (unpaid EMI for 90+ days)
CREATE PROCEDURE sp_flag_defaulted_loans()
BEGIN
    UPDATE loans l
    SET    l.status = 'Defaulted'
    WHERE  l.status = 'Active'
      AND  l.loan_id NOT IN (
               SELECT DISTINCT loan_id
               FROM   loan_payments
               WHERE  paid_on >= DATE_SUB(CURDATE(), INTERVAL 90 DAY)
           );
    SELECT ROW_COUNT() AS loans_flagged_as_defaulted;
END$$

DELIMITER ;


-- ─────────────────────────────────────────────
--  6. TRIGGERS
-- ─────────────────────────────────────────────

DELIMITER $$

-- Trigger 1: Prevent debit on frozen/closed account
CREATE TRIGGER trg_block_debit_inactive
BEFORE INSERT ON transactions
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(10);
    SELECT status INTO v_status FROM accounts WHERE account_id = NEW.account_id;
    IF v_status != 'Active' AND NEW.txn_type IN ('Debit','Transfer') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transaction blocked: Account is not Active.';
    END IF;
END$$

-- Trigger 2: Prevent balance going below minimum
CREATE TRIGGER trg_min_balance_check
BEFORE UPDATE ON accounts
FOR EACH ROW
BEGIN
    DECLARE v_min_balance DECIMAL(12,2);
    SELECT min_balance INTO v_min_balance
    FROM account_types WHERE type_id = NEW.type_id;
    IF NEW.balance < v_min_balance THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transaction blocked: Balance would fall below minimum required.';
    END IF;
END$$

-- Trigger 3: Auto-log every account status change
CREATE TRIGGER trg_audit_account_status
AFTER UPDATE ON accounts
FOR EACH ROW
BEGIN
    IF OLD.status != NEW.status THEN
        INSERT INTO audit_log (table_name, action, description)
        VALUES ('accounts', 'UPDATE',
                CONCAT('Account ', NEW.account_no, ' status changed from ',
                       OLD.status, ' to ', NEW.status));
    END IF;
END$$

-- Trigger 4: Auto-log new customer registration
CREATE TRIGGER trg_audit_new_customer
AFTER INSERT ON customers
FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, action, description)
    VALUES ('customers', 'INSERT',
            CONCAT('New customer registered: ', NEW.full_name, ' (ID: ', NEW.customer_id, ')'));
END$$

-- Trigger 5: Auto-close loan when fully repaid
CREATE TRIGGER trg_auto_close_loan
AFTER INSERT ON loan_payments
FOR EACH ROW
BEGIN
    DECLARE v_total_paid  DECIMAL(12,2);
    DECLARE v_principal   DECIMAL(12,2);
    SELECT COALESCE(SUM(amount_paid),0) INTO v_total_paid
    FROM loan_payments WHERE loan_id = NEW.loan_id;
    SELECT principal INTO v_principal FROM loans WHERE loan_id = NEW.loan_id;
    IF v_total_paid >= v_principal THEN
        UPDATE loans SET status = 'Closed' WHERE loan_id = NEW.loan_id;
        INSERT INTO audit_log (table_name, action, description)
        VALUES ('loans', 'UPDATE',
                CONCAT('Loan ID ', NEW.loan_id, ' auto-closed after full repayment.'));
    END IF;
END$$

DELIMITER ;


-- ─────────────────────────────────────────────
--  7. ADVANCED ANALYTICAL QUERIES
-- ─────────────────────────────────────────────

-- Q1: Top 3 customers by total balance (with rank)
SELECT
    full_name,
    total_balance,
    total_accounts,
    RANK() OVER (ORDER BY total_balance DESC) AS wealth_rank
FROM vw_customer_portfolio
LIMIT 3;

-- Q2: Branch-wise total deposits and number of active accounts
SELECT
    b.branch_name,
    b.city,
    COUNT(a.account_id)  AS active_accounts,
    SUM(a.balance)       AS total_deposits
FROM branches b
JOIN accounts a ON b.branch_id = a.branch_id AND a.status = 'Active'
GROUP BY b.branch_id, b.branch_name, b.city
ORDER BY total_deposits DESC;

-- Q3: Customers with savings account balance BELOW minimum (risk alert)
SELECT
    c.full_name,
    a.account_no,
    a.balance,
    at.min_balance,
    (at.min_balance - a.balance) AS deficit
FROM accounts a
JOIN customers    c  ON a.customer_id = c.customer_id
JOIN account_types at ON a.type_id    = at.type_id
WHERE a.balance < at.min_balance AND a.status = 'Active';

-- Q4: Running balance for account ACC1000001 (window function)
SELECT
    txn_id,
    txn_type,
    amount,
    txn_date,
    SUM(CASE WHEN txn_type = 'Credit' THEN amount ELSE -amount END)
        OVER (ORDER BY txn_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
        AS running_balance
FROM transactions
WHERE account_id = 1
ORDER BY txn_date;

-- Q5: Month-over-month transaction volume trend
SELECT
    DATE_FORMAT(txn_date, '%Y-%m')  AS month,
    COUNT(*)                         AS total_txns,
    SUM(amount)                      AS total_volume,
    SUM(amount) - LAG(SUM(amount))
        OVER (ORDER BY DATE_FORMAT(txn_date, '%Y-%m')) AS mom_change
FROM transactions
GROUP BY month
ORDER BY month;

-- Q6: Customers with loans but NO active savings account (cross-sell opportunity)
SELECT
    c.full_name,
    c.email,
    l.loan_type,
    l.principal
FROM customers c
JOIN loans l ON c.customer_id = l.customer_id AND l.status = 'Active'
WHERE c.customer_id NOT IN (
    SELECT customer_id FROM accounts
    WHERE type_id = 1 AND status = 'Active'
);

-- Q7: Loan repayment health — % repaid and outstanding (uses view)
SELECT
    full_name,
    loan_type,
    principal,
    total_paid,
    outstanding,
    pct_repaid,
    CASE
        WHEN pct_repaid >= 75 THEN 'Excellent'
        WHEN pct_repaid >= 50 THEN 'Good'
        WHEN pct_repaid >= 25 THEN 'Fair'
        ELSE                       'Poor'
    END AS repayment_health
FROM vw_loan_tracker
ORDER BY pct_repaid DESC;

-- Q8: Detect potentially fraudulent activity (3+ debits > ₹10k in a single day)
SELECT
    a.account_no,
    c.full_name,
    DATE(t.txn_date)  AS txn_day,
    COUNT(*)          AS large_debits,
    SUM(t.amount)     AS total_debited
FROM transactions t
JOIN accounts  a ON t.account_id  = a.account_id
JOIN customers c ON a.customer_id = c.customer_id
WHERE t.txn_type = 'Debit' AND t.amount > 10000
GROUP BY a.account_no, c.full_name, txn_day
HAVING large_debits >= 3;

-- Q9: Interest earned per account type (annual projection)
SELECT
    at.type_name,
    COUNT(a.account_id)   AS num_accounts,
    SUM(a.balance)        AS total_deposits,
    at.interest_rate,
    ROUND(SUM(a.balance) * at.interest_rate / 100, 2) AS projected_annual_interest
FROM accounts a
JOIN account_types at ON a.type_id = at.type_id
WHERE a.status = 'Active'
GROUP BY at.type_id, at.type_name, at.interest_rate;

-- Q10: KYC-unverified customers with high balance (compliance risk)
SELECT
    c.full_name,
    c.email,
    SUM(a.balance) AS total_balance
FROM customers c
JOIN accounts a ON c.customer_id = a.customer_id
WHERE c.kyc_verified = FALSE AND a.status = 'Active'
GROUP BY c.customer_id, c.full_name, c.email
HAVING total_balance > 5000
ORDER BY total_balance DESC;


-- ─────────────────────────────────────────────
--  8. TEST STORED PROCEDURES
-- ─────────────────────────────────────────────

-- Test EMI Calculator
CALL sp_calculate_emi(1000000, 8.5, 120, @emi, @total, @interest);
SELECT @emi AS monthly_emi, @total AS total_payable, @interest AS total_interest;

-- Test Fund Transfer (Account 1 → Account 3, ₹5000)
CALL sp_transfer_funds(1, 3, 5000, @result);
SELECT @result AS transfer_status;

-- Test Account Statement
CALL sp_account_statement(1, '2025-01-01', '2025-03-31');

-- Check audit log
SELECT * FROM audit_log ORDER BY logged_at DESC;

-- Check loan tracker view
SELECT * FROM vw_loan_tracker;

-- Check customer portfolio view
SELECT * FROM vw_customer_portfolio;
