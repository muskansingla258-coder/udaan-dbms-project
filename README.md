# Udaan – A Child Welfare NGO Engagement and Impact Platform

DBMS course project (MySQL 8) by **Muskan Singla** — Roll No. 2510992655, Section G-11.

## Abstract

Child-welfare NGOs often keep their programs, fundraising, volunteers and impact reporting in scattered spreadsheets. This leads to duplicated data, untracked donations and missed yearly reports. Udaan is a relational database platform that brings all of these activities into one MySQL database for a child-welfare NGO. Its 15 tables are normalized to BCNF and cover users, programs, time-bound campaigns, beneficiaries identified only by protected aliases, success stories with media, yearly impact records, UN SDG alignment, donations, volunteer applications, career openings and public inquiries. Primary key, foreign key, unique and check constraints protect data integrity. Stored programs automate the core work: functions calculate campaign progress and year-on-year impact growth; triggers validate donations and keep volunteer slots up to date; procedures record donations with automatic receipt numbers and process volunteer applications; and cursor programs produce campaign performance reports and annual impact compliance checks, all with exception handling.

## Files

| File | Contents |
|------|----------|
| `Udaan_Full_SQL_Code.sql` | The complete, runnable SQL script (Phase 3 and Phase 4) |
| `Udaan_Full_SQL_Code.pdf` | The same script, formatted for printing and submission |

## Project phases

1. **Phase 1 – Case study:** system overview, 14 entities, 16 relationships, business rules.
2. **Phase 2 – E-R modelling and relational mapping:** ER diagrams and the relational schema with keys and constraints.
3. **Phase 3 – Normalization and implementation:** functional dependencies, closures, candidate keys, 1NF → BCNF, 15 tables, 75 sample rows, constraint tests and JOIN queries.
4. **Phase 4 – Stored programs:** 2 cursor programs, 2 stored procedures, 2 functions and 2 triggers, all with exception handling.

## Database schema (15 tables, all in BCNF)

`User`, `Program`, `Campaign`, `SDGGoal`, `Beneficiary`, `SuccessStory`, `StoryMedia`, `ImpactRecord`, `ProgramSDGAlignment`, `Donation`, `VolunteerOpportunity`, `VolunteerApplication`, `CareerOpening`, `JobApplication`, `Inquiry`

## Stored programs (Phase 4)

| Type | Name | Purpose |
|------|------|---------|
| Function | `fn_campaign_progress` | Percentage of a campaign's target raised |
| Function | `fn_impact_growth` | Year-on-year growth in beneficiaries reached |
| Trigger | `trg_donation_before_insert` | Validates donations and cleans receipt numbers |
| Trigger | `trg_volapp_after_update` | Keeps volunteer slots in step with confirmations |
| Procedure | `sp_record_donation` | Records a donation with an automatic receipt number |
| Procedure | `sp_apply_volunteer` | Submits a volunteer application after eligibility checks |
| Cursor | `sp_campaign_report` | Campaign performance report |
| Cursor | `sp_impact_compliance` | Annual impact compliance check |

## How to run

1. Open MySQL Workbench and connect to a MySQL 8 server.
2. Turn on *continue on error* in the editor toolbar (some tests are meant to fail).
3. If `udaan_db` already exists, run `DROP DATABASE IF EXISTS udaan_db;` first.
4. Open `Udaan_Full_SQL_Code.sql` (**File → Open SQL Script…**) and run it all (**⌘ Cmd + Shift + Return**).

A correct run shows green ticks on almost every line and 19 red crosses, all on statements marked `EXPECTED ERROR` (the constraint and trigger tests).
