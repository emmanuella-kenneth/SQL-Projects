-- ============================================================
-- LibraryDB: Community Library Management System
-- File: 01_create_tables.sql
-- Description: Full schema — tables, constraints, indexes
-- Run this first before any other script
-- ============================================================

CREATE DATABASE IF NOT EXISTS library_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE library_db;

-- -------------------------------------------------------
-- CATEGORIES
-- Simple lookup table for book genres/subjects
-- -------------------------------------------------------
CREATE TABLE categories (
    category_id   INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    name          VARCHAR(80)     NOT NULL,
    description   TEXT,
    PRIMARY KEY (category_id),
    UNIQUE KEY uq_category_name (name)
);

-- -------------------------------------------------------
-- AUTHORS
-- -------------------------------------------------------
CREATE TABLE authors (
    author_id     INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    first_name    VARCHAR(80)     NOT NULL,
    last_name     VARCHAR(80)     NOT NULL,
    birth_year    YEAR,
    nationality   VARCHAR(60),
    PRIMARY KEY (author_id),
    KEY idx_author_name (last_name, first_name)
);

-- -------------------------------------------------------
-- BOOKS
-- One record per title. Physical copies live in book_copies.
-- -------------------------------------------------------
CREATE TABLE books (
    book_id       INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    isbn          VARCHAR(20)     NOT NULL,
    title         VARCHAR(255)    NOT NULL,
    category_id   INT UNSIGNED,
    publisher     VARCHAR(120),
    publish_year  YEAR,
    total_copies  TINYINT UNSIGNED NOT NULL DEFAULT 1,
    description   TEXT,
    PRIMARY KEY (book_id),
    UNIQUE KEY uq_isbn (isbn),
    KEY idx_title (title),
    CONSTRAINT fk_book_category
        FOREIGN KEY (category_id) REFERENCES categories(category_id)
        ON DELETE SET NULL
);

-- -------------------------------------------------------
-- BOOK_AUTHORS
-- Many-to-many: a book can have multiple authors
-- and an author can have written multiple books
-- -------------------------------------------------------
CREATE TABLE book_authors (
    book_id       INT UNSIGNED    NOT NULL,
    author_id     INT UNSIGNED    NOT NULL,
    role          ENUM('primary','co-author','editor','translator')
                  NOT NULL DEFAULT 'primary',
    PRIMARY KEY (book_id, author_id),
    CONSTRAINT fk_ba_book
        FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_ba_author
        FOREIGN KEY (author_id) REFERENCES authors(author_id)
        ON DELETE CASCADE
);

-- -------------------------------------------------------
-- BOOK_COPIES
-- Each row is a physical copy on the shelf.
-- condition tracks wear; status tracks availability.
-- -------------------------------------------------------
CREATE TABLE book_copies (
    copy_id       INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    book_id       INT UNSIGNED    NOT NULL,
    barcode       VARCHAR(30)     NOT NULL,
    condition_    ENUM('new','good','fair','poor','withdrawn')
                  NOT NULL DEFAULT 'good',
    status        ENUM('available','on_loan','reserved','lost','withdrawn')
                  NOT NULL DEFAULT 'available',
    acquired_date DATE,
    PRIMARY KEY (copy_id),
    UNIQUE KEY uq_barcode (barcode),
    KEY idx_book_copies_status (book_id, status),
    CONSTRAINT fk_copy_book
        FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON DELETE RESTRICT
);

-- -------------------------------------------------------
-- MEMBERS
-- Library cardholders. membership_status lets us suspend
-- accounts without deleting the loan history.
-- -------------------------------------------------------
CREATE TABLE members (
    member_id         INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    first_name        VARCHAR(80)     NOT NULL,
    last_name         VARCHAR(80)     NOT NULL,
    email             VARCHAR(150)    NOT NULL,
    phone             VARCHAR(20),
    date_of_birth     DATE,
    address           TEXT,
    membership_number VARCHAR(20)     NOT NULL,
    membership_status ENUM('active','suspended','expired','cancelled')
                      NOT NULL DEFAULT 'active',
    registered_on     DATE            NOT NULL DEFAULT (CURRENT_DATE),
    PRIMARY KEY (member_id),
    UNIQUE KEY uq_email (email),
    UNIQUE KEY uq_membership_number (membership_number),
    KEY idx_member_name (last_name, first_name)
);

-- -------------------------------------------------------
-- STAFF
-- Librarians and admins who operate the system.
-- role determines what they can do (enforced in app layer).
-- -------------------------------------------------------
CREATE TABLE staff (
    staff_id      INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    first_name    VARCHAR(80)     NOT NULL,
    last_name     VARCHAR(80)     NOT NULL,
    email         VARCHAR(150)    NOT NULL,
    phone         VARCHAR(20),
    role          ENUM('librarian','senior_librarian','admin')
                  NOT NULL DEFAULT 'librarian',
    hired_on      DATE            NOT NULL DEFAULT (CURRENT_DATE),
    is_active     TINYINT(1)      NOT NULL DEFAULT 1,
    PRIMARY KEY (staff_id),
    UNIQUE KEY uq_staff_email (email)
);

-- -------------------------------------------------------
-- LOANS
-- Every checkout and return goes here.
-- returned_date NULL = currently on loan.
-- -------------------------------------------------------
CREATE TABLE loans (
    loan_id         INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    member_id       INT UNSIGNED    NOT NULL,
    copy_id         INT UNSIGNED    NOT NULL,
    issued_by       INT UNSIGNED    NOT NULL,      -- staff_id
    loan_date       DATE            NOT NULL DEFAULT (CURRENT_DATE),
    due_date        DATE            NOT NULL,
    returned_date   DATE,
    returned_to     INT UNSIGNED,                  -- staff_id
    notes           TEXT,
    PRIMARY KEY (loan_id),
    KEY idx_loan_member (member_id),
    KEY idx_loan_copy (copy_id),
    KEY idx_loan_dates (loan_date, due_date),
    CONSTRAINT fk_loan_member
        FOREIGN KEY (member_id) REFERENCES members(member_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_loan_copy
        FOREIGN KEY (copy_id) REFERENCES book_copies(copy_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_loan_issued_by
        FOREIGN KEY (issued_by) REFERENCES staff(staff_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_loan_returned_to
        FOREIGN KEY (returned_to) REFERENCES staff(staff_id)
        ON DELETE SET NULL,
    CONSTRAINT chk_dates CHECK (due_date >= loan_date),
    CONSTRAINT chk_returned CHECK (returned_date IS NULL OR returned_date >= loan_date)
);

-- -------------------------------------------------------
-- RESERVATIONS
-- Members can reserve a book that's currently on loan.
-- Expires after 3 days if the member doesn't collect.
-- -------------------------------------------------------
CREATE TABLE reservations (
    reservation_id  INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    member_id       INT UNSIGNED    NOT NULL,
    book_id         INT UNSIGNED    NOT NULL,
    reserved_on     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_on      DATE            NOT NULL,
    status          ENUM('pending','fulfilled','expired','cancelled')
                    NOT NULL DEFAULT 'pending',
    PRIMARY KEY (reservation_id),
    KEY idx_reservation_member (member_id),
    KEY idx_reservation_book (book_id),
    KEY idx_reservation_status (status, expires_on),
    CONSTRAINT fk_res_member
        FOREIGN KEY (member_id) REFERENCES members(member_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_res_book
        FOREIGN KEY (book_id) REFERENCES books(book_id)
        ON DELETE CASCADE
);

-- -------------------------------------------------------
-- FINES
-- One row per fine. A loan can generate multiple fines
-- (e.g., one for late return, one for damage).
-- -------------------------------------------------------
CREATE TABLE fines (
    fine_id       INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    loan_id       INT UNSIGNED    NOT NULL,
    member_id     INT UNSIGNED    NOT NULL,
    reason        ENUM('overdue','lost_book','damage')
                  NOT NULL DEFAULT 'overdue',
    amount        DECIMAL(8,2)    NOT NULL,
    issued_on     DATE            NOT NULL DEFAULT (CURRENT_DATE),
    paid_on       DATE,
    paid_to       INT UNSIGNED,                   -- staff_id
    PRIMARY KEY (fine_id),
    KEY idx_fine_member (member_id),
    KEY idx_fine_paid (paid_on),
    CONSTRAINT fk_fine_loan
        FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_fine_member
        FOREIGN KEY (member_id) REFERENCES members(member_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_fine_paid_to
        FOREIGN KEY (paid_to) REFERENCES staff(staff_id)
        ON DELETE SET NULL,
    CONSTRAINT chk_fine_amount CHECK (amount > 0)
);

-- -------------------------------------------------------
-- AUDIT_LOG
-- Immutable record of key staff actions.
-- -------------------------------------------------------
CREATE TABLE audit_log (
    log_id        INT UNSIGNED    NOT NULL AUTO_INCREMENT,
    staff_id      INT UNSIGNED,
    action        VARCHAR(80)     NOT NULL,
    target_table  VARCHAR(60)     NOT NULL,
    target_id     INT UNSIGNED    NOT NULL,
    detail        TEXT,
    logged_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (log_id),
    KEY idx_log_staff (staff_id),
    KEY idx_log_time (logged_at),
    CONSTRAINT fk_log_staff
        FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
        ON DELETE SET NULL
);
