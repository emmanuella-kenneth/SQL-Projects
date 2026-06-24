# 📚 LibraryDB — Community Library Management System

A complete MySQL database project for managing a public library system. Covers book inventory, member accounts, borrowing records, fines, reservations, and staff activity — with stored procedures, triggers, views, and sample queries built for real use.

---

## Project Structure

```
library_db/
├── sql/
│   ├── schema/
│   │   └── 01_create_tables.sql       # All tables + constraints
│   ├── data/
│   │   └── 02_seed_data.sql           # Realistic sample data
│   ├── views/
│   │   └── 03_views.sql               # Reporting views
│   ├── procedures/
│   │   └── 04_stored_procedures.sql   # Business logic
│   ├── triggers/
│   │   └── 05_triggers.sql            # Automation triggers
│   └── queries/
│       └── 06_sample_queries.sql      # Common use-case queries
├── docs/
│   ├── erd_description.md             # Entity relationship notes
│   └── business_rules.md             # Rules the DB enforces
└── README.md
```

---

## Features

- **Full schema** with 10 related tables and proper foreign key constraints
- **Stored procedures** for borrowing, returning books, and paying fines
- **Triggers** that auto-update availability, log staff actions, and calculate fines
- **Views** for overdue tracking, popular books, member history
- **Realistic seed data** — not just `'Test User 1'`
- **No ORM fluff** — pure SQL from schema to query

---

## How to Run

**Requirements:** MySQL 8.0+

```bash
# Clone the repo
git clone https://github.com/yourusername/library_db.git
cd library_db

# Run scripts in order
mysql -u root -p < sql/schema/01_create_tables.sql
mysql -u root -p library_db < sql/data/02_seed_data.sql
mysql -u root -p library_db < sql/views/03_views.sql
mysql -u root -p library_db < sql/procedures/04_stored_procedures.sql
mysql -u root -p library_db < sql/triggers/05_triggers.sql

# Optional: explore with sample queries
mysql -u root -p library_db < sql/queries/06_sample_queries.sql
```

---

## Database Overview

| Table | Purpose |
|---|---|
| `members` | Library cardholders |
| `staff` | Librarians and admins |
| `books` | Book catalogue |
| `book_copies` | Physical copies (a book can have many) |
| `authors` | Author records |
| `book_authors` | Many-to-many: books ↔ authors |
| `categories` | Genre/subject classification |
| `loans` | Active and historical borrowing records |
| `reservations` | Books on hold for members |
| `fines` | Outstanding and paid fines |
| `audit_log` | Staff action history |

---

## Key Business Rules

- A member can borrow a maximum of 5 books at once
- Loan period is 14 days; overdue fines are ₦50/day (adjustable)
- A book copy cannot be loaned to two people at the same time
- Reservations expire after 3 days if uncollected
- Staff cannot delete loan records — they can only mark returns

See `docs/business_rules.md` for the full list.

---

## Example Queries Included

- All overdue loans with member contact info
- Top 10 most borrowed books this year
- Members with outstanding fines over ₦500
- Books with zero copies currently available
- Monthly borrowing trends (aggregated by category)

---

## Author

Built as a portfolio project demonstrating relational database design, constraint enforcement, and MySQL-specific features (procedures, triggers, events).
