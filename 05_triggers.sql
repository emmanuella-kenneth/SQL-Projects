-- ============================================================
-- LibraryDB: Community Library Management System
-- File: 05_triggers.sql
-- Description: Automation triggers for data integrity
-- ============================================================

USE library_db;

DELIMITER $$

-- -------------------------------------------------------
-- trg_loan_after_insert
-- When a new loan is created, mark the copy as on_loan.
-- Acts as a safety net alongside the procedure.
-- -------------------------------------------------------
DROP TRIGGER IF EXISTS trg_loan_after_insert$$

CREATE TRIGGER trg_loan_after_insert
AFTER INSERT ON loans
FOR EACH ROW
BEGIN
    UPDATE book_copies
    SET status = 'on_loan'
    WHERE copy_id = NEW.copy_id
      AND status  = 'available';
END$$

-- -------------------------------------------------------
-- trg_loan_after_update
-- When a loan gets a returned_date, mark the copy available.
-- Also expires any reservations that were fulfilled.
-- -------------------------------------------------------
DROP TRIGGER IF EXISTS trg_loan_after_update$$

CREATE TRIGGER trg_loan_after_update
AFTER UPDATE ON loans
FOR EACH ROW
BEGIN
    DECLARE v_book_id INT UNSIGNED;

    -- Only act when returned_date is being set for the first time
    IF OLD.returned_date IS NULL AND NEW.returned_date IS NOT NULL THEN

        -- Free up the copy
        UPDATE book_copies
        SET status = 'available'
        WHERE copy_id = NEW.copy_id;

        -- Find which book this copy belongs to
        SELECT book_id INTO v_book_id
        FROM book_copies
        WHERE copy_id = NEW.copy_id;

        -- Expire stale reservations for this book (older than 3 days)
        UPDATE reservations
        SET status = 'expired'
        WHERE book_id   = v_book_id
          AND status    = 'pending'
          AND expires_on < CURDATE();

    END IF;
END$$

-- -------------------------------------------------------
-- trg_reservation_after_insert
-- Reserve a copy when a reservation is created,
-- so it isn't grabbed by someone else.
-- -------------------------------------------------------
DROP TRIGGER IF EXISTS trg_reservation_after_insert$$

CREATE TRIGGER trg_reservation_after_insert
AFTER INSERT ON reservations
FOR EACH ROW
BEGIN
    -- Reserve one available copy of the book (the first found)
    UPDATE book_copies
    SET status = 'reserved'
    WHERE book_id = NEW.book_id
      AND status  = 'available'
    ORDER BY copy_id
    LIMIT 1;
END$$

-- -------------------------------------------------------
-- trg_prevent_member_delete
-- Block deleting a member who still has active loans.
-- -------------------------------------------------------
DROP TRIGGER IF EXISTS trg_prevent_member_delete$$

CREATE TRIGGER trg_prevent_member_delete
BEFORE DELETE ON members
FOR EACH ROW
BEGIN
    DECLARE v_active_loans INT;

    SELECT COUNT(*) INTO v_active_loans
    FROM loans
    WHERE member_id   = OLD.member_id
      AND returned_date IS NULL;

    IF v_active_loans > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot delete member: they still have active loans.';
    END IF;
END$$

-- -------------------------------------------------------
-- trg_book_copies_total_sync
-- Keep books.total_copies in sync whenever a copy
-- is inserted, updated, or deleted.
-- -------------------------------------------------------
DROP TRIGGER IF EXISTS trg_copy_after_insert$$

CREATE TRIGGER trg_copy_after_insert
AFTER INSERT ON book_copies
FOR EACH ROW
BEGIN
    UPDATE books
    SET total_copies = (
        SELECT COUNT(*) FROM book_copies
        WHERE book_id = NEW.book_id
          AND status NOT IN ('lost', 'withdrawn')
    )
    WHERE book_id = NEW.book_id;
END$$

DROP TRIGGER IF EXISTS trg_copy_after_update$$

CREATE TRIGGER trg_copy_after_update
AFTER UPDATE ON book_copies
FOR EACH ROW
BEGIN
    IF OLD.status != NEW.status THEN
        UPDATE books
        SET total_copies = (
            SELECT COUNT(*) FROM book_copies
            WHERE book_id = NEW.book_id
              AND status NOT IN ('lost', 'withdrawn')
        )
        WHERE book_id = NEW.book_id;
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_copy_after_delete$$

CREATE TRIGGER trg_copy_after_delete
AFTER DELETE ON book_copies
FOR EACH ROW
BEGIN
    UPDATE books
    SET total_copies = (
        SELECT COUNT(*) FROM book_copies
        WHERE book_id = OLD.book_id
          AND status NOT IN ('lost', 'withdrawn')
    )
    WHERE book_id = OLD.book_id;
END$$

DELIMITER ;
