-- ============================================================
-- LibraryDB: Community Library Management System
-- File: 02_seed_data.sql
-- Description: Realistic sample data for testing and demo
-- ============================================================

USE library_db;

-- -------------------------------------------------------
-- CATEGORIES
-- -------------------------------------------------------
INSERT INTO categories (name, description) VALUES
('Fiction',           'Novels, short stories, and other narrative works'),
('Science & Tech',    'Computing, engineering, natural sciences'),
('History',           'World history, biographies, historical accounts'),
('Health & Medicine', 'Medical references, public health, wellbeing'),
('Business',          'Economics, entrepreneurship, management'),
('Children',          'Picture books, early readers, middle grade'),
('Reference',         'Dictionaries, atlases, encyclopaedias'),
('African Literature','Works by African authors across all genres');

-- -------------------------------------------------------
-- AUTHORS
-- -------------------------------------------------------
INSERT INTO authors (first_name, last_name, birth_year, nationality) VALUES
('Chinua',    'Achebe',    1930, 'Nigerian'),
('Chimamanda','Ngozi Adichie', 1977, 'Nigerian'),
('Wole',      'Soyinka',   1934, 'Nigerian'),
('Teju',      'Cole',      1975, 'Nigerian-American'),
('Nnedi',     'Okofor',    1974, 'Nigerian-American'),
('George',    'Orwell',    1903, 'British'),
('Harper',    'Lee',       1926, 'American'),
('Toni',      'Morrison',  1931, 'American'),
('Yuval',     'Harari',    1976, 'Israeli'),
('Richard',   'Feynman',   1918, 'American'),
('Walter',    'Isaacson',  1952, 'American'),
('Ngozi',     'Okonjo-Iweala', 1954, 'Nigerian');

-- -------------------------------------------------------
-- BOOKS
-- -------------------------------------------------------
INSERT INTO books (isbn, title, category_id, publisher, publish_year, total_copies, description) VALUES
('978-0-435-90553-6', 'Things Fall Apart',          8, 'Heinemann',            1958, 4, 'The story of Okonkwo, a proud Igbo warrior whose world is upended by colonial forces.'),
('978-0-00-720028-3', 'Half of a Yellow Sun',       8, 'Fourth Estate',        2006, 3, 'A sweeping novel set during the Nigerian-Biafran War.'),
('978-0-374-10385-7', 'Open City',                  8, 'Farrar Straus Giroux', 2011, 2, 'A young Nigerian doctor walks the streets of New York, tracing memory and identity.'),
('978-1-101-97039-6', 'Americanah',                 8, 'Anchor Books',         2013, 3, 'An unflinching look at race, identity, and belonging through a Nigerian woman\'s eyes.'),
('978-0-06-093546-9', 'To Kill a Mockingbird',      1, 'Harper Perennial',     1960, 2, 'A young girl\'s account of a racially charged trial in the American South.'),
('978-0-451-52493-5', '1984',                        1, 'Signet Classic',       1949, 3, 'Orwell\'s vision of a totalitarian future where the state controls thought itself.'),
('978-0-06-112008-4', 'Beloved',                     1, 'Vintage',              1987, 2, 'A haunting story of a former enslaved woman confronting her past.'),
('978-0-06-231609-7', 'Sapiens',                     3, 'Harper',               2011, 4, 'A bold history of humankind from the Stone Age to the twenty-first century.'),
('978-0-465-02395-0', 'Six Easy Pieces',             2, 'Basic Books',          1994, 2, 'Feynman explains the essential concepts of physics to a general audience.'),
('978-1-45-161420-4', 'Steve Jobs',                  5, 'Simon & Schuster',     2011, 3, 'The authorised biography of Apple\'s co-founder.'),
('978-1-59-184755-6', 'Reforming the Unreformable', 5, 'MIT Press',            2012, 2, 'Nigeria\'s former finance minister on economic transformation.'),
('978-0-19-953683-7', 'Oxford English Dictionary',   7, 'Oxford Univ. Press',  2010, 1, 'Comprehensive reference volume.');

-- -------------------------------------------------------
-- BOOK_AUTHORS
-- -------------------------------------------------------
INSERT INTO book_authors (book_id, author_id, role) VALUES
(1,  1,  'primary'),   -- Things Fall Apart → Achebe
(2,  2,  'primary'),   -- Half of a Yellow Sun → Adichie
(3,  4,  'primary'),   -- Open City → Teju Cole
(4,  2,  'primary'),   -- Americanah → Adichie
(5,  7,  'primary'),   -- TKAM → Harper Lee
(6,  6,  'primary'),   -- 1984 → Orwell
(7,  8,  'primary'),   -- Beloved → Morrison
(8,  9,  'primary'),   -- Sapiens → Harari
(9,  10, 'primary'),   -- Six Easy Pieces → Feynman
(10, 11, 'primary'),   -- Steve Jobs → Isaacson
(11, 12, 'primary'),   -- Reforming the Unreformable → Okonjo-Iweala
(12, 11, 'editor');    -- OED → Isaacson credited as editor (placeholder)

-- -------------------------------------------------------
-- BOOK_COPIES
-- (barcode prefix LIB- + zero-padded number)
-- -------------------------------------------------------
INSERT INTO book_copies (book_id, barcode, condition_, status, acquired_date) VALUES
-- Things Fall Apart (4 copies)
(1, 'LIB-00001', 'good',  'available',  '2019-03-10'),
(1, 'LIB-00002', 'fair',  'on_loan',    '2019-03-10'),
(1, 'LIB-00003', 'good',  'available',  '2021-08-15'),
(1, 'LIB-00004', 'poor',  'available',  '2017-01-20'),
-- Half of a Yellow Sun (3 copies)
(2, 'LIB-00005', 'new',   'available',  '2023-01-05'),
(2, 'LIB-00006', 'good',  'on_loan',    '2022-06-11'),
(2, 'LIB-00007', 'fair',  'available',  '2020-09-30'),
-- Open City (2 copies)
(3, 'LIB-00008', 'good',  'available',  '2021-02-14'),
(3, 'LIB-00009', 'good',  'reserved',   '2021-02-14'),
-- Americanah (3 copies)
(4, 'LIB-00010', 'new',   'available',  '2023-05-20'),
(4, 'LIB-00011', 'good',  'on_loan',    '2022-11-01'),
(4, 'LIB-00012', 'fair',  'on_loan',    '2020-03-18'),
-- TKAM (2 copies)
(5, 'LIB-00013', 'fair',  'available',  '2018-07-04'),
(5, 'LIB-00014', 'poor',  'available',  '2016-12-01'),
-- 1984 (3 copies)
(6, 'LIB-00015', 'good',  'available',  '2020-04-23'),
(6, 'LIB-00016', 'good',  'on_loan',    '2022-01-10'),
(6, 'LIB-00017', 'new',   'available',  '2023-09-01'),
-- Beloved (2 copies)
(7, 'LIB-00018', 'fair',  'available',  '2019-11-20'),
(7, 'LIB-00019', 'good',  'available',  '2021-06-15'),
-- Sapiens (4 copies)
(8, 'LIB-00020', 'new',   'available',  '2023-03-01'),
(8, 'LIB-00021', 'good',  'on_loan',    '2022-08-08'),
(8, 'LIB-00022', 'good',  'available',  '2021-05-20'),
(8, 'LIB-00023', 'fair',  'available',  '2020-02-14'),
-- Six Easy Pieces (2 copies)
(9, 'LIB-00024', 'good',  'available',  '2020-10-10'),
(9, 'LIB-00025', 'fair',  'available',  '2019-07-07'),
-- Steve Jobs (3 copies)
(10,'LIB-00026', 'good',  'on_loan',    '2022-04-05'),
(10,'LIB-00027', 'good',  'available',  '2022-04-05'),
(10,'LIB-00028', 'fair',  'available',  '2021-12-12'),
-- Reforming the Unreformable (2 copies)
(11,'LIB-00029', 'good',  'available',  '2022-07-01'),
(11,'LIB-00030', 'new',   'available',  '2023-01-15'),
-- OED (1 copy, reference — not loanable but listed)
(12,'LIB-00031', 'good',  'available',  '2018-09-01');

-- -------------------------------------------------------
-- STAFF
-- -------------------------------------------------------
INSERT INTO staff (first_name, last_name, email, phone, role, hired_on) VALUES
('Fatima',   'Abubakar', 'f.abubakar@librarydb.ng',  '08031234567', 'admin',            '2016-04-01'),
('Emeka',    'Osei',     'e.osei@librarydb.ng',       '08029876543', 'senior_librarian', '2018-09-12'),
('Blessing', 'Nwosu',    'b.nwosu@librarydb.ng',      '07045678901', 'librarian',        '2021-01-15'),
('Yusuf',    'Garba',    'y.garba@librarydb.ng',      '09067890123', 'librarian',        '2022-06-01');

-- -------------------------------------------------------
-- MEMBERS
-- -------------------------------------------------------
INSERT INTO members (first_name, last_name, email, phone, date_of_birth, address, membership_number, membership_status, registered_on) VALUES
('Amina',     'Ibrahim',   'amina.ibrahim@email.com',   '08012345678', '1995-04-10', '12 Gwarzo Road, Kano',        'MEM-2019-001', 'active',    '2019-06-15'),
('Chukwudi',  'Okafor',    'c.okafor@email.com',        '08098765432', '1988-11-22', '3 Market St, Onitsha',        'MEM-2019-002', 'active',    '2019-08-20'),
('Ngozi',     'Eze',       'ngozi.eze@email.com',       '07060001111', '2001-03-05', '7 University Ave, Ibadan',    'MEM-2020-001', 'active',    '2020-01-10'),
('Sule',      'Musa',      'sule.musa@email.com',       '08033334444', '1979-07-18', '45 Ahmadu Bello Way, Kaduna', 'MEM-2020-002', 'suspended', '2020-03-25'),
('Adaeze',    'Nwosu',     'adaeze.n@email.com',        '09011112222', '2000-09-14', '9 Bourdillon Rd, Lagos',      'MEM-2021-001', 'active',    '2021-05-02'),
('Tunde',     'Bakare',    'tunde.bakare@email.com',    '08055556666', '1993-12-01', '22 Allen Avenue, Lagos',      'MEM-2021-002', 'active',    '2021-07-19'),
('Halima',    'Yusuf',     'halima.y@email.com',        '07077778888', '1997-06-28', '4 Murtala Muhammed Way, Kano','MEM-2022-001', 'active',    '2022-02-11'),
('Obinna',    'Okeke',     'o.okeke@email.com',         '08099990000', '1985-01-30', '18 Enugu Rd, Enugu',          'MEM-2022-002', 'expired',   '2022-04-05'),
('Zainab',    'Abdullahi', 'z.abdullahi@email.com',     '08011223344', '2003-08-17', '6 Ibrahim Taiwo Rd, Ilorin',  'MEM-2023-001', 'active',    '2023-01-23'),
('Kemi',      'Adeyemi',   'kemi.adeyemi@email.com',    '07066554433', '1991-05-05', '31 Agodi Rd, Ibadan',         'MEM-2023-002', 'active',    '2023-03-30');

-- -------------------------------------------------------
-- LOANS
-- Mix of active loans and completed ones (some overdue)
-- -------------------------------------------------------
INSERT INTO loans (member_id, copy_id, issued_by, loan_date, due_date, returned_date, returned_to) VALUES
-- Active loans (returned_date NULL)
(1,  2,  3, CURDATE() - INTERVAL 10 DAY, CURDATE() + INTERVAL 4 DAY,  NULL, NULL),  -- Amina, TFA copy 2, due soon
(2,  6,  2, CURDATE() - INTERVAL 20 DAY, CURDATE() - INTERVAL 6 DAY,  NULL, NULL),  -- Chukwudi OVERDUE (Half of Yellow Sun)
(3,  11, 3, CURDATE() - INTERVAL 5 DAY,  CURDATE() + INTERVAL 9 DAY,  NULL, NULL),  -- Ngozi, Americanah
(5,  12, 2, CURDATE() - INTERVAL 18 DAY, CURDATE() - INTERVAL 4 DAY,  NULL, NULL),  -- Adaeze OVERDUE (Americanah copy 2)
(6,  16, 3, CURDATE() - INTERVAL 3 DAY,  CURDATE() + INTERVAL 11 DAY, NULL, NULL),  -- Tunde, 1984
(7,  21, 4, CURDATE() - INTERVAL 7 DAY,  CURDATE() + INTERVAL 7 DAY,  NULL, NULL),  -- Halima, Sapiens
(9,  26, 3, CURDATE() - INTERVAL 12 DAY, CURDATE() + INTERVAL 2 DAY,  NULL, NULL),  -- Zainab, Steve Jobs
-- Completed loans (historical)
(1,  1,  2, '2023-01-10', '2023-01-24', '2023-01-22', 2),
(2,  15, 3, '2023-02-05', '2023-02-19', '2023-02-20', 3),   -- returned 1 day late
(4,  18, 2, '2023-03-01', '2023-03-15', '2023-03-14', 2),
(6,  8,  4, '2023-04-10', '2023-04-24', '2023-04-24', 4),
(10, 5,  3, '2023-06-01', '2023-06-15', '2023-07-02', 2);   -- Kemi returned very late

-- -------------------------------------------------------
-- RESERVATIONS
-- -------------------------------------------------------
INSERT INTO reservations (member_id, book_id, reserved_on, expires_on, status) VALUES
(3, 3, NOW() - INTERVAL 1 DAY, CURDATE() + INTERVAL 2 DAY, 'pending'),   -- Ngozi waiting for Open City copy 3
(1, 2, NOW() - INTERVAL 5 DAY, CURDATE() - INTERVAL 2 DAY, 'expired'),   -- Amina's reservation lapsed
(10,4, NOW(),                   CURDATE() + INTERVAL 3 DAY, 'pending');   -- Kemi wants Americanah

-- -------------------------------------------------------
-- FINES
-- -------------------------------------------------------
INSERT INTO fines (loan_id, member_id, reason, amount, issued_on, paid_on, paid_to) VALUES
-- Paid fine (Chidi returned 1 day late)
(9,  2,  'overdue', 50.00,  '2023-02-20', '2023-02-21', 2),
-- Paid fine (Kemi's very late return: 17 days * 50)
(12, 10, 'overdue', 850.00, '2023-07-02', '2023-07-02', 3),
-- Active unpaid fines (overdue loans)
(2,  2,  'overdue', 300.00, CURDATE() - INTERVAL 3 DAY, NULL, NULL),   -- Chukwudi 6 days * 50
(4,  5,  'overdue', 200.00, CURDATE() - INTERVAL 2 DAY, NULL, NULL);   -- Adaeze 4 days * 50
