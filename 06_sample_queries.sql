-- ============================================================
-- LibraryDB: Community Library Management System
-- File: 06_sample_queries.sql
-- Description: Useful queries grouped by use case
-- ============================================================

USE library_db;

-- ============================================================
-- SECTION 1: DAILY OPERATIONS
-- ============================================================

-- 1a. All currently overdue loans (use the view)
SELECT *
FROM v_overdue_loans;

-- 1b. Books due back in the next 3 days (proactive reminders)
SELECT
    member_name,
    member_email,
    book_title,
    due_date,
    DATEDIFF(due_date, CURDATE()) AS days_remaining
FROM v_active_loans
WHERE loan_status = 'DUE SOON'
ORDER BY due_date;

-- 1c. All unpaid fines above ₦200
SELECT *
FROM v_unpaid_fines
WHERE amount > 200;

-- 1d. Books with no available copies right now
SELECT book_id, title, isbn, copies_on_loan, copies_reserved
FROM v_book_availability
WHERE copies_available = 0
ORDER BY copies_on_loan DESC;

-- ============================================================
-- SECTION 2: MEMBER QUERIES
-- ============================================================

-- 2a. Full borrowing history for a specific member (member_id = 1)
SELECT
    b.title,
    l.loan_date,
    l.due_date,
    l.returned_date,
    CASE
        WHEN l.returned_date IS NULL AND CURDATE() > l.due_date THEN 'OVERDUE'
        WHEN l.returned_date IS NOT NULL
             AND l.returned_date > l.due_date                   THEN 'RETURNED LATE'
        WHEN l.returned_date IS NOT NULL                        THEN 'RETURNED ON TIME'
        ELSE 'ACTIVE'
    END AS outcome
FROM loans l
JOIN book_copies bc ON l.copy_id = bc.copy_id
JOIN books       b  ON bc.book_id = b.book_id
WHERE l.member_id = 1
ORDER BY l.loan_date DESC;

-- 2b. Members with 3 or more active loans (heavy users)
SELECT
    m.member_id,
    CONCAT(m.first_name, ' ', m.last_name) AS member_name,
    m.membership_number,
    COUNT(l.loan_id) AS active_loans
FROM members m
JOIN loans l ON m.member_id = l.member_id
WHERE l.returned_date IS NULL
GROUP BY m.member_id, m.first_name, m.last_name, m.membership_number
HAVING active_loans >= 3
ORDER BY active_loans DESC;

-- 2c. Members with any unpaid fine (for suspension consideration)
SELECT
    m.member_id,
    CONCAT(m.first_name, ' ', m.last_name) AS member_name,
    m.email,
    SUM(f.amount)                           AS total_unpaid
FROM members m
JOIN fines f ON m.member_id = f.member_id
WHERE f.paid_on IS NULL
GROUP BY m.member_id, m.first_name, m.last_name, m.email
ORDER BY total_unpaid DESC;

-- ============================================================
-- SECTION 3: CATALOGUE & STOCK
-- ============================================================

-- 3a. All books by a specific author (last_name = 'Adichie')
SELECT
    b.title,
    b.isbn,
    b.publish_year,
    ba.role,
    v.copies_available
FROM books b
JOIN book_authors ba ON b.book_id   = ba.book_id
JOIN authors      a  ON ba.author_id = a.author_id
JOIN v_book_availability v ON b.book_id = v.book_id
WHERE a.last_name = 'Adichie'
ORDER BY b.publish_year;

-- 3b. Top 5 most borrowed books of all time
SELECT
    title,
    category,
    times_borrowed,
    last_borrowed
FROM v_popular_books
LIMIT 5;

-- 3c. Books never borrowed (potential de-acquisition candidates)
SELECT b.book_id, b.title, b.isbn, b.publish_year
FROM books b
LEFT JOIN book_copies bc ON b.book_id   = bc.book_id
LEFT JOIN loans       l  ON bc.copy_id  = l.copy_id
WHERE l.loan_id IS NULL;

-- 3d. Category breakdown — how many titles and copies per genre
SELECT
    c.name AS category,
    COUNT(DISTINCT b.book_id)   AS total_titles,
    COUNT(bc.copy_id)           AS total_copies,
    SUM(bc.status = 'available') AS available_now
FROM categories c
LEFT JOIN books       b  ON c.category_id = b.category_id
LEFT JOIN book_copies bc ON b.book_id     = bc.book_id
GROUP BY c.category_id, c.name
ORDER BY total_titles DESC;

-- ============================================================
-- SECTION 4: ANALYTICS & REPORTING
-- ============================================================

-- 4a. Monthly loan volume for the past 12 months
SELECT
    DATE_FORMAT(loan_date, '%Y-%m') AS month,
    COUNT(*)                         AS loans_issued
FROM loans
WHERE loan_date >= DATE_SUB(CURDATE(), INTERVAL 12 MONTH)
GROUP BY month
ORDER BY month;

-- 4b. Fine collection summary by month (paid fines only)
SELECT
    DATE_FORMAT(paid_on, '%Y-%m') AS month,
    COUNT(*)                       AS fines_paid,
    SUM(amount)                    AS total_collected
FROM fines
WHERE paid_on IS NOT NULL
GROUP BY month
ORDER BY month;

-- 4c. Average loan duration by category
SELECT
    c.name AS category,
    ROUND(AVG(DATEDIFF(l.returned_date, l.loan_date)), 1) AS avg_days_kept
FROM loans l
JOIN book_copies bc ON l.copy_id    = bc.copy_id
JOIN books       b  ON bc.book_id   = b.book_id
JOIN categories  c  ON b.category_id = c.category_id
WHERE l.returned_date IS NOT NULL
GROUP BY c.category_id, c.name
ORDER BY avg_days_kept DESC;

-- 4d. Staff productivity — loans issued per staff member this year
SELECT
    CONCAT(s.first_name, ' ', s.last_name) AS staff_name,
    s.role,
    COUNT(l.loan_id)                        AS loans_issued
FROM staff s
LEFT JOIN loans l ON s.staff_id = l.issued_by
            AND YEAR(l.loan_date) = YEAR(CURDATE())
GROUP BY s.staff_id, s.first_name, s.last_name, s.role
ORDER BY loans_issued DESC;

-- ============================================================
-- SECTION 5: USING THE STORED PROCEDURES
-- ============================================================

-- Issue a book (member 3 borrows copy 5, staff 3 processes it, 14-day loan)
CALL sp_issue_book(3, 5, 3, 14, @loan_id, @msg);
SELECT @loan_id AS new_loan_id, @msg AS result_message;

-- Return a book (loan #1, staff #2 receives it, copy condition unchanged)
CALL sp_return_book(1, 2, NULL, @fine, @msg);
SELECT @fine AS fine_raised, @msg AS result_message;

-- Pay a fine (fine #3, received by staff #1)
CALL sp_pay_fine(3, 1, @msg);
SELECT @msg AS result_message;

-- Place a reservation (member 10 wants book 1)
CALL sp_place_reservation(10, 1, @res_id, @msg);
SELECT @res_id AS reservation_id, @msg AS result_message;
