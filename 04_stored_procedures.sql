-- ============================================================
-- LibraryDB: Community Library Management System
-- File: 04_stored_procedures.sql
-- Description: Core business logic as stored procedures
-- ============================================================

USE library_db;

DELIMITER $$

-- -------------------------------------------------------
-- sp_issue_book
-- Issues a book copy to a member.
-- Checks: member active, not over limit, copy available,
--         no outstanding suspension.
-- -------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_issue_book$$

CREATE PROCEDURE sp_issue_book(
    IN  p_member_id   INT UNSIGNED,
    IN  p_copy_id     INT UNSIGNED,
    IN  p_staff_id    INT UNSIGNED,
    IN  p_loan_days   TINYINT UNSIGNED,   -- typically 14
    OUT p_loan_id     INT UNSIGNED,
    OUT p_message     VARCHAR(255)
)
BEGIN
    DECLARE v_member_status  VARCHAR(20);
    DECLARE v_copy_status    VARCHAR(20);
    DECLARE v_active_loans   TINYINT;
    DECLARE v_max_loans      TINYINT DEFAULT 5;
    DECLARE v_unpaid_fines   DECIMAL(8,2);
    DECLARE v_due_date       DATE;

    -- Default outputs
    SET p_loan_id = NULL;
    SET p_message = '';

    -- 1. Check member exists and is active
    SELECT membership_status INTO v_member_status
    FROM members
    WHERE member_id = p_member_id;

    IF v_member_status IS NULL THEN
        SET p_message = 'ERROR: Member not found.';
        LEAVE sp_issue_book;
    END IF;

    IF v_member_status != 'active' THEN
        SET p_message = CONCAT('ERROR: Member account is ', v_member_status, '. Cannot issue books.');
        LEAVE sp_issue_book;
    END IF;

    -- 2. Check for unpaid fines (optional policy: block if > 0)
    SELECT COALESCE(SUM(amount), 0) INTO v_unpaid_fines
    FROM fines
    WHERE member_id = p_member_id AND paid_on IS NULL;

    IF v_unpaid_fines > 0 THEN
        SET p_message = CONCAT('ERROR: Member has ₦', v_unpaid_fines, ' in unpaid fines. Please settle before borrowing.');
        LEAVE sp_issue_book;
    END IF;

    -- 3. Check borrow limit
    SELECT COUNT(*) INTO v_active_loans
    FROM loans
    WHERE member_id = p_member_id AND returned_date IS NULL;

    IF v_active_loans >= v_max_loans THEN
        SET p_message = CONCAT('ERROR: Member already has ', v_active_loans, ' books on loan (limit: ', v_max_loans, ').');
        LEAVE sp_issue_book;
    END IF;

    -- 4. Check copy is available
    SELECT status INTO v_copy_status
    FROM book_copies
    WHERE copy_id = p_copy_id;

    IF v_copy_status IS NULL THEN
        SET p_message = 'ERROR: Copy not found.';
        LEAVE sp_issue_book;
    END IF;

    IF v_copy_status != 'available' THEN
        SET p_message = CONCAT('ERROR: Copy is currently ', v_copy_status, '.');
        LEAVE sp_issue_book;
    END IF;

    -- 5. All checks passed — create the loan
    SET v_due_date = DATE_ADD(CURDATE(), INTERVAL p_loan_days DAY);

    INSERT INTO loans (member_id, copy_id, issued_by, loan_date, due_date)
    VALUES (p_member_id, p_copy_id, p_staff_id, CURDATE(), v_due_date);

    SET p_loan_id = LAST_INSERT_ID();

    -- Mark copy as on loan (trigger also does this, but explicit is clearer)
    UPDATE book_copies
    SET status = 'on_loan'
    WHERE copy_id = p_copy_id;

    SET p_message = CONCAT('SUCCESS: Loan #', p_loan_id, ' created. Due date: ', v_due_date);

    -- Audit
    INSERT INTO audit_log (staff_id, action, target_table, target_id, detail)
    VALUES (p_staff_id, 'ISSUE_BOOK', 'loans', p_loan_id,
            CONCAT('Member #', p_member_id, ' issued copy #', p_copy_id, ', due ', v_due_date));
END$$

-- -------------------------------------------------------
-- sp_return_book
-- Processes a book return. Calculates and creates a fine
-- if the book is overdue.
-- -------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_return_book$$

CREATE PROCEDURE sp_return_book(
    IN  p_loan_id     INT UNSIGNED,
    IN  p_staff_id    INT UNSIGNED,
    IN  p_condition   VARCHAR(20),        -- new condition of the copy
    OUT p_fine_amount DECIMAL(8,2),
    OUT p_message     VARCHAR(255)
)
BEGIN
    DECLARE v_copy_id       INT UNSIGNED;
    DECLARE v_member_id     INT UNSIGNED;
    DECLARE v_due_date      DATE;
    DECLARE v_returned      DATE;
    DECLARE v_days_overdue  INT;
    DECLARE v_fine_per_day  DECIMAL(5,2) DEFAULT 50.00;
    DECLARE v_fine_id       INT UNSIGNED;

    SET p_fine_amount = 0;
    SET p_message = '';

    -- 1. Fetch loan details
    SELECT copy_id, member_id, due_date, returned_date
    INTO v_copy_id, v_member_id, v_due_date, v_returned
    FROM loans
    WHERE loan_id = p_loan_id;

    IF v_copy_id IS NULL THEN
        SET p_message = 'ERROR: Loan not found.';
        LEAVE sp_return_book;
    END IF;

    IF v_returned IS NOT NULL THEN
        SET p_message = 'ERROR: This loan was already returned.';
        LEAVE sp_return_book;
    END IF;

    -- 2. Calculate overdue fine
    SET v_days_overdue = GREATEST(0, DATEDIFF(CURDATE(), v_due_date));

    IF v_days_overdue > 0 THEN
        SET p_fine_amount = v_days_overdue * v_fine_per_day;

        INSERT INTO fines (loan_id, member_id, reason, amount, issued_on)
        VALUES (p_loan_id, v_member_id, 'overdue', p_fine_amount, CURDATE());

        SET v_fine_id = LAST_INSERT_ID();
    END IF;

    -- 3. Mark loan as returned
    UPDATE loans
    SET returned_date = CURDATE(),
        returned_to   = p_staff_id
    WHERE loan_id = p_loan_id;

    -- 4. Update copy status and condition
    UPDATE book_copies
    SET status     = 'available',
        condition_ = IFNULL(p_condition, condition_)
    WHERE copy_id = v_copy_id;

    -- 5. Build response message
    IF p_fine_amount > 0 THEN
        SET p_message = CONCAT('SUCCESS: Book returned. Overdue by ', v_days_overdue,
                               ' day(s). Fine raised: ₦', p_fine_amount,
                               ' (Fine #', v_fine_id, ').');
    ELSE
        SET p_message = 'SUCCESS: Book returned on time. No fine.';
    END IF;

    -- Audit
    INSERT INTO audit_log (staff_id, action, target_table, target_id, detail)
    VALUES (p_staff_id, 'RETURN_BOOK', 'loans', p_loan_id,
            CONCAT('Copy #', v_copy_id, ' returned. Fine: ₦', p_fine_amount));
END$$

-- -------------------------------------------------------
-- sp_pay_fine
-- Records payment of a fine.
-- -------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_pay_fine$$

CREATE PROCEDURE sp_pay_fine(
    IN  p_fine_id   INT UNSIGNED,
    IN  p_staff_id  INT UNSIGNED,
    OUT p_message   VARCHAR(255)
)
BEGIN
    DECLARE v_paid_on   DATE;
    DECLARE v_amount    DECIMAL(8,2);
    DECLARE v_member_id INT UNSIGNED;

    SET p_message = '';

    SELECT paid_on, amount, member_id
    INTO v_paid_on, v_amount, v_member_id
    FROM fines
    WHERE fine_id = p_fine_id;

    IF v_amount IS NULL THEN
        SET p_message = 'ERROR: Fine not found.';
        LEAVE sp_pay_fine;
    END IF;

    IF v_paid_on IS NOT NULL THEN
        SET p_message = CONCAT('ERROR: Fine #', p_fine_id, ' was already paid on ', v_paid_on, '.');
        LEAVE sp_pay_fine;
    END IF;

    UPDATE fines
    SET paid_on  = CURDATE(),
        paid_to  = p_staff_id
    WHERE fine_id = p_fine_id;

    SET p_message = CONCAT('SUCCESS: Fine #', p_fine_id, ' of ₦', v_amount,
                           ' marked as paid for member #', v_member_id, '.');

    INSERT INTO audit_log (staff_id, action, target_table, target_id, detail)
    VALUES (p_staff_id, 'PAY_FINE', 'fines', p_fine_id,
            CONCAT('₦', v_amount, ' received from member #', v_member_id));
END$$

-- -------------------------------------------------------
-- sp_place_reservation
-- Lets a member reserve a book. Prevents duplicates.
-- -------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_place_reservation$$

CREATE PROCEDURE sp_place_reservation(
    IN  p_member_id  INT UNSIGNED,
    IN  p_book_id    INT UNSIGNED,
    OUT p_res_id     INT UNSIGNED,
    OUT p_message    VARCHAR(255)
)
BEGIN
    DECLARE v_existing  INT;
    DECLARE v_available INT;

    SET p_res_id  = NULL;
    SET p_message = '';

    -- Can't reserve something that's on the shelf right now
    SELECT SUM(status = 'available') INTO v_available
    FROM book_copies
    WHERE book_id = p_book_id;

    IF v_available > 0 THEN
        SET p_message = 'INFO: Copies are available right now — just borrow directly!';
        LEAVE sp_place_reservation;
    END IF;

    -- No duplicate pending reservation
    SELECT COUNT(*) INTO v_existing
    FROM reservations
    WHERE member_id = p_member_id
      AND book_id   = p_book_id
      AND status    = 'pending';

    IF v_existing > 0 THEN
        SET p_message = 'ERROR: You already have a pending reservation for this book.';
        LEAVE sp_place_reservation;
    END IF;

    INSERT INTO reservations (member_id, book_id, reserved_on, expires_on, status)
    VALUES (p_member_id, p_book_id, NOW(), DATE_ADD(CURDATE(), INTERVAL 3 DAY), 'pending');

    SET p_res_id  = LAST_INSERT_ID();
    SET p_message = CONCAT('SUCCESS: Reservation #', p_res_id, ' placed. Expires in 3 days.');
END$$

DELIMITER ;
