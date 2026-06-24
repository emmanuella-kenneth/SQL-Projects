-- ============================================================
-- LibraryDB: Community Library Management System
-- File: 03_views.sql
-- Description: Reporting views for common queries
-- ============================================================

USE library_db;

-- -------------------------------------------------------
-- v_active_loans
-- All currently unreturned loans with member and book info
-- -------------------------------------------------------
CREATE OR REPLACE VIEW v_active_loans AS
SELECT
    l.loan_id,
    CONCAT(m.first_name, ' ', m.last_name) AS member_name,
    m.email                                  AS member_email,
    m.phone                                  AS member_phone,
    m.membership_number,
    b.title                                  AS book_title,
    bc.barcode,
    l.loan_date,
    l.due_date,
    DATEDIFF(CURDATE(), l.due_date)          AS days_overdue,
    CASE
        WHEN CURDATE() > l.due_date THEN 'OVERDUE'
        WHEN DATEDIFF(l.due_date, CURDATE()) <= 2 THEN 'DUE SOON'
        ELSE 'ON TIME'
    END                                      AS loan_status
FROM loans l
JOIN members     m  ON l.member_id = m.member_id
JOIN book_copies bc ON l.copy_id   = bc.copy_id
JOIN books       b  ON bc.book_id  = b.book_id
WHERE l.returned_date IS NULL
ORDER BY days_overdue DESC, l.due_date;

-- -------------------------------------------------------
-- v_overdue_loans
-- Only the overdue rows — handy for daily follow-up
-- -------------------------------------------------------
CREATE OR REPLACE VIEW v_overdue_loans AS
SELECT *
FROM v_active_loans
WHERE days_overdue > 0;

-- -------------------------------------------------------
-- v_member_summary
-- One row per member with borrowing stats
-- -------------------------------------------------------
CREATE OR REPLACE VIEW v_member_summary AS
SELECT
    m.member_id,
    CONCAT(m.first_name, ' ', m.last_name)  AS full_name,
    m.membership_number,
    m.membership_status,
    m.registered_on,
    COUNT(l.loan_id)                         AS total_loans,
    SUM(CASE WHEN l.returned_date IS NULL
             THEN 1 ELSE 0 END)              AS books_currently_out,
    COALESCE(SUM(f.amount)
        FILTER (WHERE f.paid_on IS NULL), 0) AS outstanding_fines
FROM members m
LEFT JOIN loans l ON m.member_id = l.member_id
LEFT JOIN fines f ON m.member_id = f.member_id
GROUP BY m.member_id, m.first_name, m.last_name,
         m.membership_number, m.membership_status, m.registered_on;

-- -------------------------------------------------------
-- NOTE: FILTER clause requires MySQL 8.0.12+
-- Alternative for older versions:
-- COALESCE(SUM(CASE WHEN f.paid_on IS NULL THEN f.amount ELSE 0 END), 0)
-- -------------------------------------------------------

-- -------------------------------------------------------
-- v_book_availability
-- Current copy counts per title, broken down by status
-- -------------------------------------------------------
CREATE OR REPLACE VIEW v_book_availability AS
SELECT
    b.book_id,
    b.isbn,
    b.title,
    c.name                                   AS category,
    b.total_copies,
    SUM(bc.status = 'available')             AS copies_available,
    SUM(bc.status = 'on_loan')               AS copies_on_loan,
    SUM(bc.status = 'reserved')              AS copies_reserved,
    SUM(bc.status IN ('lost','withdrawn'))   AS copies_unavailable
FROM books b
JOIN categories  c  ON b.category_id = c.category_id
JOIN book_copies bc ON b.book_id     = bc.book_id
GROUP BY b.book_id, b.isbn, b.title, c.name, b.total_copies;

-- -------------------------------------------------------
-- v_popular_books
-- All-time borrow count ranked highest first
-- -------------------------------------------------------
CREATE OR REPLACE VIEW v_popular_books AS
SELECT
    b.book_id,
    b.title,
    c.name                   AS category,
    COUNT(l.loan_id)         AS times_borrowed,
    MAX(l.loan_date)         AS last_borrowed
FROM books b
JOIN categories  c  ON b.category_id = c.category_id
JOIN book_copies bc ON b.book_id     = bc.book_id
LEFT JOIN loans  l  ON bc.copy_id    = l.copy_id
GROUP BY b.book_id, b.title, c.name
ORDER BY times_borrowed DESC;

-- -------------------------------------------------------
-- v_unpaid_fines
-- All outstanding fines with contact details
-- -------------------------------------------------------
CREATE OR REPLACE VIEW v_unpaid_fines AS
SELECT
    f.fine_id,
    CONCAT(m.first_name, ' ', m.last_name) AS member_name,
    m.email,
    m.phone,
    b.title                                 AS book_title,
    f.reason,
    f.amount,
    f.issued_on,
    DATEDIFF(CURDATE(), f.issued_on)        AS days_outstanding
FROM fines f
JOIN members     m  ON f.member_id = m.member_id
JOIN loans       l  ON f.loan_id   = l.loan_id
JOIN book_copies bc ON l.copy_id   = bc.copy_id
JOIN books       b  ON bc.book_id  = b.book_id
WHERE f.paid_on IS NULL
ORDER BY f.amount DESC;
