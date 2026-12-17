-- =====================================================================
-- UDAAN - A Child Welfare NGO Engagement and Impact Platform
-- Complete SQL code (MySQL 8) - Phase 3 and Phase 4
-- Muskan Singla | Roll No. 2510992655 | Section G-11
--
-- Phases 1 and 2 are design phases (case study, E-R model and relational
-- mapping) and contain no SQL; their schema is implemented in Part A.
--
-- Run the parts in order. Statements marked "EXPECTED ERROR" are
-- deliberate constraint tests: run them one at a time (Cmd + Return).
-- =====================================================================


-- =====================================================================
-- PART A - PHASE 3: DATABASE AND TABLES (15 tables, all in BCNF)
-- =====================================================================

CREATE DATABASE IF NOT EXISTS udaan_db;
USE udaan_db;

-- ---------- Batch 1: User, Program, Campaign, SDGGoal ----------

-- 1. USER
CREATE TABLE User (
  user_id         INT AUTO_INCREMENT PRIMARY KEY,
  first_name      VARCHAR(50)  NOT NULL,
  last_name       VARCHAR(50)  NOT NULL,
  email           VARCHAR(100) NOT NULL UNIQUE,
  password_hash   VARCHAR(255) NOT NULL,
  join_date       DATE         NOT NULL,
  role            VARCHAR(10)  NOT NULL DEFAULT 'Donor',
  account_status  VARCHAR(10)  NOT NULL DEFAULT 'Active',
  CONSTRAINT chk_user_role   CHECK (role IN ('Donor','Volunteer','Staff','Admin')),
  CONSTRAINT chk_user_status CHECK (account_status IN ('Active','Suspended')),
  CONSTRAINT chk_user_email  CHECK (email LIKE '%_@_%._%')
);

-- 2. PROGRAM
CREATE TABLE Program (
  program_id               INT AUTO_INCREMENT PRIMARY KEY,
  program_name             VARCHAR(100) NOT NULL UNIQUE,
  category                 VARCHAR(50)  NOT NULL,
  methodology_description  TEXT,
  program_start_date       DATE         NOT NULL,
  program_status           VARCHAR(10)  NOT NULL DEFAULT 'Active',
  manager_user_id          INT          NOT NULL,
  CONSTRAINT chk_program_status CHECK (program_status IN ('Active','Completed','Paused')),
  CONSTRAINT fk_program_manager FOREIGN KEY (manager_user_id)
    REFERENCES User(user_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- 3. CAMPAIGN
CREATE TABLE Campaign (
  campaign_id          INT AUTO_INCREMENT PRIMARY KEY,
  program_id           INT           NOT NULL,
  campaign_title       VARCHAR(150)  NOT NULL UNIQUE,
  target_amount        DECIMAL(12,2) NOT NULL,
  campaign_start_date  DATE          NOT NULL,
  campaign_end_date    DATE          NOT NULL,
  campaign_status      VARCHAR(10)   NOT NULL DEFAULT 'Draft',
  CONSTRAINT chk_campaign_target CHECK (target_amount > 0),
  CONSTRAINT chk_campaign_dates  CHECK (campaign_end_date >= campaign_start_date),
  CONSTRAINT chk_campaign_status CHECK (campaign_status IN
    ('Draft','Active','Completed','Cancelled')),
  CONSTRAINT fk_campaign_program FOREIGN KEY (program_id)
    REFERENCES Program(program_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- 4. SDGGOAL
CREATE TABLE SDGGoal (
  sdg_id      INT AUTO_INCREMENT PRIMARY KEY,
  sdg_number  TINYINT      NOT NULL UNIQUE,
  sdg_title   VARCHAR(150) NOT NULL,
  CONSTRAINT chk_sdg_number CHECK (sdg_number BETWEEN 1 AND 17)
);

SHOW TABLES;

-- ---------- Batch 2: Beneficiary, SuccessStory, StoryMedia,
--            ImpactRecord, ProgramSDGAlignment, Donation ----------

-- 5. BENEFICIARY (weak entity, owner = Program)
CREATE TABLE Beneficiary (
  program_id         INT          NOT NULL,
  beneficiary_seq    INT          NOT NULL,
  beneficiary_alias  VARCHAR(100) NOT NULL,
  age                TINYINT,
  gender             VARCHAR(10),
  enrollment_date    DATE,
  current_status     VARCHAR(15)  NOT NULL DEFAULT 'Active',
  PRIMARY KEY (program_id, beneficiary_seq),
  CONSTRAINT chk_ben_seq    CHECK (beneficiary_seq >= 1),
  CONSTRAINT chk_ben_age    CHECK (age >= 0),
  CONSTRAINT chk_ben_gender CHECK (gender IN ('Male','Female','Other')),
  CONSTRAINT chk_ben_status CHECK (current_status IN ('Active','Graduated','Discontinued')),
  CONSTRAINT fk_ben_program FOREIGN KEY (program_id)
    REFERENCES Program(program_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 6. SUCCESSSTORY
CREATE TABLE SuccessStory (
  story_id                      INT AUTO_INCREMENT PRIMARY KEY,
  program_id                    INT          NOT NULL,
  story_beneficiary_program_id  INT          NULL,
  story_beneficiary_seq         INT          NULL,
  story_title                   VARCHAR(200) NOT NULL,
  narrative_text                TEXT,
  date_published                DATE,
  featured_flag                 VARCHAR(3)   NOT NULL DEFAULT 'No',
  CONSTRAINT chk_story_featured CHECK (featured_flag IN ('Yes','No')),
  CONSTRAINT chk_story_ben CHECK (
    (story_beneficiary_program_id IS NULL     AND story_beneficiary_seq IS NULL) OR
    (story_beneficiary_program_id IS NOT NULL AND story_beneficiary_seq IS NOT NULL)),
  CONSTRAINT fk_story_program FOREIGN KEY (program_id)
    REFERENCES Program(program_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_story_ben FOREIGN KEY (story_beneficiary_program_id, story_beneficiary_seq)
    REFERENCES Beneficiary(program_id, beneficiary_seq) ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- 7. STORYMEDIA (weak entity, owner = SuccessStory)
CREATE TABLE StoryMedia (
  story_id       INT          NOT NULL,
  media_seq      INT          NOT NULL,
  media_type     VARCHAR(10)  NOT NULL,
  media_url      VARCHAR(255) NOT NULL,
  uploaded_date  DATE,
  PRIMARY KEY (story_id, media_seq),
  CONSTRAINT chk_media_seq  CHECK (media_seq >= 1),
  CONSTRAINT chk_media_type CHECK (media_type IN ('Photo','Video')),
  CONSTRAINT fk_media_story FOREIGN KEY (story_id)
    REFERENCES SuccessStory(story_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 8. IMPACTRECORD (weak entity, owner = Program)
CREATE TABLE ImpactRecord (
  program_id             INT           NOT NULL,
  record_seq             INT           NOT NULL,
  report_year            SMALLINT      NOT NULL,
  beneficiaries_reached  INT           NOT NULL,
  funds_utilized         DECIMAL(14,2) NOT NULL,
  PRIMARY KEY (program_id, record_seq),
  CONSTRAINT uq_impact_year      UNIQUE (program_id, report_year),
  CONSTRAINT chk_impact_seq      CHECK (record_seq >= 1),
  CONSTRAINT chk_impact_year     CHECK (report_year BETWEEN 2000 AND 2100),
  CONSTRAINT chk_impact_reached  CHECK (beneficiaries_reached >= 0),
  CONSTRAINT chk_impact_funds    CHECK (funds_utilized >= 0),
  CONSTRAINT fk_impact_program FOREIGN KEY (program_id)
    REFERENCES Program(program_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 9. PROGRAM_SDG_ALIGNMENT (M:N associative table)
CREATE TABLE ProgramSDGAlignment (
  program_id                   INT          NOT NULL,
  sdg_id                       INT          NOT NULL,
  contribution_weight_percent  DECIMAL(5,2) NOT NULL,
  alignment_date               DATE         NOT NULL,
  PRIMARY KEY (program_id, sdg_id),
  CONSTRAINT chk_align_weight CHECK (contribution_weight_percent BETWEEN 0 AND 100),
  CONSTRAINT fk_align_program FOREIGN KEY (program_id)
    REFERENCES Program(program_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_align_sdg FOREIGN KEY (sdg_id)
    REFERENCES SDGGoal(sdg_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- 10. DONATION (3NF/BCNF version with direct_program_id)
CREATE TABLE Donation (
  donation_id        INT AUTO_INCREMENT PRIMARY KEY,
  receipt_number     VARCHAR(30)   NOT NULL UNIQUE,
  donor_user_id      INT           NULL,
  campaign_id        INT           NULL,
  direct_program_id  INT           NULL,
  amount             DECIMAL(12,2) NOT NULL,
  donation_date      DATE          NOT NULL,
  payment_mode       VARCHAR(15)   NOT NULL,
  is_anonymous       VARCHAR(3)    NOT NULL DEFAULT 'No',
  CONSTRAINT chk_donation_amount    CHECK (amount > 0),
  CONSTRAINT chk_donation_mode      CHECK (payment_mode IN ('Card','UPI','Net Banking')),
  CONSTRAINT chk_donation_anon_flag CHECK (is_anonymous IN ('Yes','No')),
  CONSTRAINT chk_donation_target CHECK (
    (campaign_id IS NOT NULL AND direct_program_id IS NULL) OR
    (campaign_id IS NULL     AND direct_program_id IS NOT NULL)),
  CONSTRAINT chk_donation_anon CHECK (
    (is_anonymous = 'Yes' AND donor_user_id IS NULL) OR
    (is_anonymous = 'No'  AND donor_user_id IS NOT NULL)),
  CONSTRAINT fk_donation_donor FOREIGN KEY (donor_user_id)
    REFERENCES User(user_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_donation_campaign FOREIGN KEY (campaign_id)
    REFERENCES Campaign(campaign_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_donation_program FOREIGN KEY (direct_program_id)
    REFERENCES Program(program_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);

SHOW TABLES;

-- ---------- Batch 3: VolunteerOpportunity, VolunteerApplication,
--            CareerOpening, JobApplication, Inquiry ----------

-- 11. VOLUNTEEROPPORTUNITY
CREATE TABLE VolunteerOpportunity (
  opportunity_id         INT AUTO_INCREMENT PRIMARY KEY,
  program_id             INT          NOT NULL,
  opp_posted_by_user_id  INT          NOT NULL,
  opp_title              VARCHAR(150) NOT NULL,
  opp_description        TEXT,
  opp_location           VARCHAR(150),
  slots_available        INT          NOT NULL,
  opportunity_status     VARCHAR(10)  NOT NULL DEFAULT 'Open',
  CONSTRAINT chk_opp_slots  CHECK (slots_available >= 0),
  CONSTRAINT chk_opp_status CHECK (opportunity_status IN ('Open','Closed')),
  CONSTRAINT fk_opp_program FOREIGN KEY (program_id)
    REFERENCES Program(program_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_opp_poster FOREIGN KEY (opp_posted_by_user_id)
    REFERENCES User(user_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- 12. VOLUNTEERAPPLICATION (M:N associative table)
CREATE TABLE VolunteerApplication (
  user_id           INT         NOT NULL,
  opportunity_id    INT         NOT NULL,
  vol_app_status    VARCHAR(15) NOT NULL DEFAULT 'Applied',
  vol_applied_date  DATE        NOT NULL,
  cover_note        TEXT,
  PRIMARY KEY (user_id, opportunity_id),
  CONSTRAINT chk_volapp_status CHECK (vol_app_status IN
    ('Applied','Shortlisted','Confirmed','Rejected')),
  CONSTRAINT fk_volapp_user FOREIGN KEY (user_id)
    REFERENCES User(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_volapp_opp FOREIGN KEY (opportunity_id)
    REFERENCES VolunteerOpportunity(opportunity_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 13. CAREEROPENING
CREATE TABLE CareerOpening (
  opening_id             INT AUTO_INCREMENT PRIMARY KEY,
  job_posted_by_user_id  INT          NOT NULL,
  job_title              VARCHAR(100) NOT NULL,
  department             VARCHAR(100),
  job_location           VARCHAR(150),
  posted_date            DATE         NOT NULL,
  opening_status         VARCHAR(10)  NOT NULL DEFAULT 'Open',
  CONSTRAINT chk_opening_status CHECK (opening_status IN ('Open','Closed')),
  CONSTRAINT fk_opening_poster FOREIGN KEY (job_posted_by_user_id)
    REFERENCES User(user_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

-- 14. JOBAPPLICATION
CREATE TABLE JobApplication (
  job_application_id    INT AUTO_INCREMENT PRIMARY KEY,
  opening_id            INT          NOT NULL,
  applicant_first_name  VARCHAR(50)  NOT NULL,
  applicant_last_name   VARCHAR(50)  NOT NULL,
  applicant_email       VARCHAR(100) NOT NULL,
  resume_url            VARCHAR(255),
  job_applied_date      DATE         NOT NULL,
  application_status    VARCHAR(15)  NOT NULL DEFAULT 'Submitted',
  CONSTRAINT chk_jobapp_status CHECK (application_status IN
    ('Submitted','Shortlisted','Rejected','Hired')),
  CONSTRAINT chk_jobapp_email CHECK (applicant_email LIKE '%_@_%._%'),
  CONSTRAINT fk_jobapp_opening FOREIGN KEY (opening_id)
    REFERENCES CareerOpening(opening_id) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 15. INQUIRY
CREATE TABLE Inquiry (
  inquiry_id              INT AUTO_INCREMENT PRIMARY KEY,
  assigned_staff_user_id  INT          NULL,
  sender_name             VARCHAR(100) NOT NULL,
  sender_email            VARCHAR(100) NOT NULL,
  subject                 VARCHAR(150),
  message_body            TEXT         NOT NULL,
  inquiry_category        VARCHAR(15)  NOT NULL,
  submission_date         DATE         NOT NULL,
  resolution_status       VARCHAR(15)  NOT NULL DEFAULT 'Open',
  CONSTRAINT chk_inq_category CHECK (inquiry_category IN
    ('General','Donation','Volunteering','Careers')),
  CONSTRAINT chk_inq_status CHECK (resolution_status IN
    ('Open','InProgress','Resolved','Closed')),
  CONSTRAINT chk_inq_email CHECK (sender_email LIKE '%_@_%._%'),
  CONSTRAINT fk_inq_staff FOREIGN KEY (assigned_staff_user_id)
    REFERENCES User(user_id) ON DELETE SET NULL ON UPDATE CASCADE
);

-- Verification: all 15 tables present
SHOW TABLES;
SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'udaan_db';


-- =====================================================================
-- PART B - PHASE 3: SAMPLE DATA (75 rows)
-- =====================================================================

-- ---------- Batch A ----------
USE udaan_db;

-- USER (6 rows): covers all 4 roles
INSERT INTO User (user_id, first_name, last_name, email, password_hash, join_date, role,
    account_status) VALUES
(1, 'Aarav',  'Sharma',    'aarav.sharma@udaanngo.org', 'hash_aarav_01',  '2023-01-15', 'Staff',
    'Active'),
(2, 'Priya',  'Patel',     'priya.patel@udaanngo.org',  'hash_priya_02',  '2022-11-10', 'Admin',
    'Active'),
(3, 'Rohan',  'Verma',     'rohan.verma@example.com',   'hash_rohan_03',  '2023-03-20', 'Donor',
    'Active'),
(4, 'Ananya', 'Iyer',      'ananya.iyer@example.com',   'hash_ananya_04', '2023-05-12', 'Donor',
    'Active'),
(5, 'Vikram', 'Malhotra',  'vikram.m@example.com',      'hash_vikram_05', '2023-06-01', 'Volunteer',
    'Active'),
(6, 'Sneha',  'Deshmukh',  'sneha.d@example.com',       'hash_sneha_06',  '2023-07-15', 'Volunteer',
    'Suspended');

-- PROGRAM (4 rows)
INSERT INTO Program (program_id, program_name, category, methodology_description, program_start_date,
    program_status, manager_user_id) VALUES
(101, 'Project Nanhi Jaan', 'Health',
    'Health check-ups, nutritious meals and paediatric care in urban slums.', '2023-02-01', 'Active', 1),
(102, 'Shiksha Setu',       'Education', 'Bridge schools, remedial coaching and digital literacy.',
    '2023-01-20', 'Active', 2),
(103, 'Aashray',            'Shelter',
    'Emergency shelter, counselling and rehabilitation for children at risk.', '2023-04-10', 'Active', 1),
(104, 'Swasthya Bachpan',   'Health',    'Door-to-door immunisation tracking and hygiene workshops.',
    '2023-08-01', 'Paused', 2);

-- CAMPAIGN (4 rows)
INSERT INTO Campaign (campaign_id, program_id, campaign_title, target_amount, campaign_start_date,
    campaign_end_date, campaign_status) VALUES
(201, 102, 'Back to School Drive 2024',      500000.00, '2024-03-01', '2024-06-30', 'Active'),
(202, 101, 'Malnutrition Free Slums 2024',   350000.00, '2024-02-15', '2024-08-31', 'Active'),
(203, 103, 'Winter Warmth Shelter Kit 2023', 250000.00, '2023-10-01', '2023-12-31', 'Completed'),
(204, 102, 'Digital Labs for Girls 2024',    400000.00, '2024-05-01', '2024-11-30', 'Draft');

-- SDGGOAL (5 rows)
INSERT INTO SDGGoal (sdg_id, sdg_number, sdg_title) VALUES
(1, 1, 'No Poverty'),
(2, 2, 'Zero Hunger'),
(3, 3, 'Good Health and Well-being'),
(4, 4, 'Quality Education'),
(5, 5, 'Gender Equality');

-- BENEFICIARY (6 rows): weak entity, key = (program_id, beneficiary_seq)
INSERT INTO Beneficiary (program_id, beneficiary_seq, beneficiary_alias, age, gender, enrollment_date,
    current_status) VALUES
(101, 1, 'Child-NH-01',  6, 'Female', '2023-03-01', 'Active'),
(101, 2, 'Child-NH-02',  8, 'Male',   '2023-04-15', 'Active'),
(102, 1, 'Child-SS-01', 10, 'Female', '2023-02-15', 'Active'),
(102, 2, 'Child-SS-02', 12, 'Male',   '2023-03-10', 'Graduated'),
(103, 1, 'Child-AS-01',  9, 'Male',   '2023-05-20', 'Active'),
(103, 2, 'Child-AS-02',  7, 'Female', '2023-06-12', 'Discontinued');

-- SUCCESSSTORY (4 rows): story 303 has no beneficiary (both columns NULL)
INSERT INTO SuccessStory (story_id, program_id, story_beneficiary_program_id, story_beneficiary_seq,
    story_title, narrative_text, date_published, featured_flag) VALUES
(301, 102, 102,  1,    'From Bridge School to Science Olympiad',
    'Child-SS-01 joined Shiksha Setu unable to read and won a district science prize within 14 months.',
    '2024-04-10', 'Yes'),
(302, 101, 101,  1,    'Beating Malnutrition in Sangam Vihar',
    'Child-NH-01 recovered a healthy weight through the Nanhi Jaan nutrition plan.', '2024-05-02', 'Yes'),
(303, 103, NULL, NULL, 'A Safe Haven for 120 Children',
    'Aashray gave 120 children safe interim homes and counselling in 2023.', '2024-01-18', 'No'),
(304, 102, 102,  2,    'Graduating to High School',
    'Child-SS-02 graduated from the bridge centre and joined a technical high school.', '2024-02-28', 'No');

-- STORYMEDIA (6 rows): weak entity, key = (story_id, media_seq)
INSERT INTO StoryMedia (story_id, media_seq, media_type, media_url, uploaded_date) VALUES
(301, 1, 'Photo', 'https://cdn.udaanngo.org/stories/301_award.jpg',     '2024-04-10'),
(301, 2, 'Video', 'https://cdn.udaanngo.org/stories/301_interview.mp4', '2024-04-11'),
(302, 1, 'Photo', 'https://cdn.udaanngo.org/stories/302_recovery.jpg',  '2024-05-02'),
(302, 2, 'Photo', 'https://cdn.udaanngo.org/stories/302_chart.jpg',     '2024-05-03'),
(303, 1, 'Photo', 'https://cdn.udaanngo.org/stories/303_shelter.jpg',   '2024-01-18'),
(304, 1, 'Photo', 'https://cdn.udaanngo.org/stories/304_kit.jpg',       '2024-02-28');

-- IMPACTRECORD (7 rows): every program has at least one record
INSERT INTO ImpactRecord (program_id, record_seq, report_year, beneficiaries_reached, funds_utilized) VALUES
(101, 1, 2023, 1420, 1250000.00),
(101, 2, 2024, 1850, 1680000.00),
(102, 1, 2023, 2100, 1800000.00),
(102, 2, 2024, 2750, 2350000.00),
(103, 1, 2023,  380,  890000.00),
(103, 2, 2024,  450, 1050000.00),
(104, 1, 2024,  600,  300000.00);

-- ---------- Batch B ----------
USE udaan_db;

-- PROGRAM_SDG_ALIGNMENT (6 rows): M:N with relationship attributes
INSERT INTO ProgramSDGAlignment (program_id, sdg_id, contribution_weight_percent, alignment_date) VALUES
(101, 2, 40.00, '2023-02-05'),
(101, 3, 60.00, '2023-02-05'),
(102, 4, 80.00, '2023-01-25'),
(102, 5, 20.00, '2023-01-25'),
(103, 1, 30.00, '2023-04-15'),
(103, 3, 70.00, '2023-04-15');

-- DONATION (6 rows): either campaign_id OR direct_program_id is filled, never both
INSERT INTO Donation (donation_id, receipt_number, donor_user_id, campaign_id, direct_program_id, amount,
    donation_date, payment_mode, is_anonymous) VALUES
(401, 'REC-2024-0091', 3,    201,  NULL, 25000.00, '2024-03-15', 'UPI',         'No'),
(402, 'REC-2024-0104', 4,    202,  NULL, 15000.00, '2024-03-22', 'Card',        'No'),
(403, 'REC-2024-0118', NULL, NULL, 101,  50000.00, '2024-04-05', 'Net Banking', 'Yes'),
(404, 'REC-2023-0852', 3,    203,  NULL, 10000.00, '2023-11-12', 'UPI',         'No'),
(405, 'REC-2024-0145', NULL, 201,  NULL,  5000.00, '2024-04-18', 'Card',        'Yes'),
(406, 'REC-2024-0160', 4,    NULL, 103,  12000.00, '2024-05-01', 'UPI',         'No');

-- VOLUNTEEROPPORTUNITY (4 rows)
INSERT INTO VolunteerOpportunity (opportunity_id, program_id, opp_posted_by_user_id, opp_title,
    opp_description, opp_location, slots_available, opportunity_status) VALUES
(501, 102, 2, 'Weekend Maths and English Tutor', 'Teach basic arithmetic and spoken English.',
    'Shiksha Setu Centre, Anand Vihar, Delhi', 12, 'Open'),
(502, 101, 1, 'Health Camp Assistant',           'Help doctors record height and weight.',
    'Community Hall, Okhla Phase II, Delhi',    6, 'Open'),
(503, 103, 1, 'Art and Play Facilitator',        'Run weekend art sessions at the shelter.',
    'Aashray Home, Rohini Sector 8, Delhi',     4, 'Closed'),
(504, 102, 2, 'Digital Literacy Volunteer',      'Teach basic computer skills to adolescents.',
    'Shiksha Setu Centre, Anand Vihar, Delhi',  8, 'Open');

-- VOLUNTEERAPPLICATION (6 rows): key = (user_id, opportunity_id)
INSERT INTO VolunteerApplication (user_id, opportunity_id, vol_app_status, vol_applied_date,
    cover_note) VALUES
(5, 501, 'Confirmed',   '2024-03-05', 'Three years of tutoring experience.'),
(6, 501, 'Shortlisted', '2024-03-08', 'Literature student keen to help.'),
(5, 502, 'Applied',     '2024-03-20', 'Available on alternate Sundays.'),
(6, 503, 'Rejected',    '2024-01-15', 'Clashes with semester exams.'),
(5, 504, 'Confirmed',   '2024-05-02', 'Comfortable with Python and office software.'),
(6, 504, 'Applied',     '2024-05-05', 'Would love to mentor young girls.');

-- CAREEROPENING (3 rows)
INSERT INTO CareerOpening (opening_id, job_posted_by_user_id, job_title, department, job_location,
    posted_date, opening_status) VALUES
(601, 2, 'Project Coordinator',       'Programs',      'Head Office, Connaught Place, Delhi', '2024-01-10',
    'Open'),
(602, 2, 'Impact Evaluation Officer', 'Strategy',      'Head Office, Connaught Place, Delhi', '2024-02-01',
    'Open'),
(603, 1, 'Fundraising Officer',       'Resource Mob.', 'Field Office, Okhla, Delhi',          '2023-12-05',
    'Closed');

-- JOBAPPLICATION (4 rows): same email on two openings with a different surname,
-- which shows why applicant_email does NOT determine the applicant's name
INSERT INTO JobApplication (job_application_id, opening_id, applicant_first_name, applicant_last_name,
    applicant_email, resume_url, job_applied_date, application_status) VALUES
(701, 601, 'Rajesh', 'Kumar',       'rajesh.k@example.com',   'https://cdn.udaanngo.org/cv/701.pdf',
    '2024-01-25', 'Shortlisted'),
(702, 601, 'Divya',  'Suri',        'divya.suri@example.com', 'https://cdn.udaanngo.org/cv/702.pdf',
    '2024-01-28', 'Submitted'),
(703, 602, 'Tanya',  'Sen',         'tanya.sen@example.com',  'https://cdn.udaanngo.org/cv/703.pdf',
    '2024-02-14', 'Hired'),
(704, 603, 'Rajesh', 'Kumar Singh', 'rajesh.k@example.com',   'https://cdn.udaanngo.org/cv/704.pdf',
    '2023-12-20', 'Rejected');

-- INQUIRY (4 rows): inquiry 803 is unassigned (NULL staff)
INSERT INTO Inquiry (inquiry_id, assigned_staff_user_id, sender_name, sender_email, subject, message_body,
    inquiry_category, submission_date, resolution_status) VALUES
(801, 1,    'Sunil Mehra',  'sunil.mehra@example.com', 'CSR partnership 2024-25',
    'We want to fund child nutrition drives under CSR.',     'Donation',     '2024-03-02', 'InProgress'),
(802, 2,    'Kavita Joshi', 'kavita.j@example.com',    'Corporate volunteering',
    'Can our team run a one-day science workshop?',          'Volunteering', '2024-03-10', 'Resolved'),
(803, NULL, 'Mohan Lal',    'mohan.lal@example.com',   '80G receipt not received',
    'I donated last week but did not get my receipt.',       'General',      '2024-04-12', 'Open'),
(804, 1,    'Deepak Gupta', 'deepak.g@example.com',    'Application follow-up',
    'Awaiting feedback on my March job application.',        'Careers',      '2024-04-20', 'Closed');

-- VERIFY: row count of every table (total 75)
SELECT 'User' AS table_name, COUNT(*) AS row_count FROM User
UNION ALL SELECT 'Program',              COUNT(*) FROM Program
UNION ALL SELECT 'Campaign',             COUNT(*) FROM Campaign
UNION ALL SELECT 'SDGGoal',              COUNT(*) FROM SDGGoal
UNION ALL SELECT 'Beneficiary',          COUNT(*) FROM Beneficiary
UNION ALL SELECT 'SuccessStory',         COUNT(*) FROM SuccessStory
UNION ALL SELECT 'StoryMedia',           COUNT(*) FROM StoryMedia
UNION ALL SELECT 'ImpactRecord',         COUNT(*) FROM ImpactRecord
UNION ALL SELECT 'ProgramSDGAlignment',  COUNT(*) FROM ProgramSDGAlignment
UNION ALL SELECT 'Donation',             COUNT(*) FROM Donation
UNION ALL SELECT 'VolunteerOpportunity', COUNT(*) FROM VolunteerOpportunity
UNION ALL SELECT 'VolunteerApplication', COUNT(*) FROM VolunteerApplication
UNION ALL SELECT 'CareerOpening',        COUNT(*) FROM CareerOpening
UNION ALL SELECT 'JobApplication',       COUNT(*) FROM JobApplication
UNION ALL SELECT 'Inquiry',              COUNT(*) FROM Inquiry;


-- =====================================================================
-- PART C - PHASE 3: CONSTRAINT TESTS (EXPECTED ERROR - run one at a time)
-- =====================================================================
USE udaan_db;

-- T1 PRIMARY KEY: duplicate user_id                          -> Error 1062
INSERT INTO User VALUES (1, 'Test', 'User', 'test.user@example.com', 'hash_x', '2024-01-01', 'Donor',
    'Active');

-- T2 UNIQUE: duplicate email                                 -> Error 1062
INSERT INTO User VALUES (7, 'Copy', 'Aarav', 'aarav.sharma@udaanngo.org', 'hash_x', '2024-01-01', 'Donor',
    'Active');

-- T3 NOT NULL: password_hash missing                         -> Error 1048
INSERT INTO User (user_id, first_name, last_name, email, password_hash, join_date)
VALUES (8, 'No', 'Pass', 'nopass@example.com', NULL, '2024-01-01');

-- T4 CHECK: invalid role                                     -> Error 3819
INSERT INTO User VALUES (9, 'Bad', 'Role', 'badrole@example.com', 'hash_x', '2024-01-01', 'SuperUser',
    'Active');

-- T5 FOREIGN KEY: campaign for a program that does not exist -> Error 1452
INSERT INTO Campaign VALUES (205, 999, 'Ghost Campaign', 1000.00, '2024-01-01', '2024-02-01', 'Draft');

-- T6 CHECK: negative target amount                           -> Error 3819
INSERT INTO Campaign VALUES (206, 101, 'Negative Target Test', -5000.00, '2024-01-01', '2024-02-01',
    'Draft');

-- T7 COMPOSITE PK (weak entity): beneficiary (101, 1) exists -> Error 1062
INSERT INTO Beneficiary VALUES (101, 1, 'Child-NH-99', 5, 'Male', '2024-01-01', 'Active');

-- T8 COMPOSITE UNIQUE: second record for program 101 in 2024 -> Error 1062
INSERT INTO ImpactRecord VALUES (101, 3, 2024, 100, 1000.00);

-- T9 CHECK (3NF rule): BOTH campaign_id and direct_program_id -> Error 3819
INSERT INTO Donation VALUES (407, 'REC-TEST-01', 3, 201, 101, 1000.00, '2024-06-01', 'UPI', 'No');

-- T10 CHECK: anonymous donation that still names a donor     -> Error 3819
INSERT INTO Donation VALUES (408, 'REC-TEST-02', 3, 201, NULL, 1000.00, '2024-06-01', 'UPI', 'Yes');

-- T11 M:N COMPOSITE PK: volunteer 5 applies to 501 twice     -> Error 1062
INSERT INTO VolunteerApplication VALUES (5, 501, 'Applied', '2024-06-01', 'Second try');

-- T12 FK ON DELETE RESTRICT: program that still has campaigns -> Error 1451
DELETE FROM Program WHERE program_id = 102;

-- ON DELETE CASCADE demo inside a transaction (undone by ROLLBACK)
START TRANSACTION;
SELECT COUNT(*) AS media_before_delete FROM StoryMedia WHERE story_id = 301;
DELETE FROM SuccessStory WHERE story_id = 301;
SELECT COUNT(*) AS media_after_delete FROM StoryMedia WHERE story_id = 301;
ROLLBACK;
SELECT COUNT(*) AS media_after_rollback FROM StoryMedia WHERE story_id = 301;


-- =====================================================================
-- PART D - PHASE 3: JOIN QUERIES
-- =====================================================================

-- J1: Each program, its manager, and total donations received
-- (a donation's program comes from its campaign OR from direct_program_id)
SELECT p.program_id, p.program_name,
       CONCAT(u.first_name, ' ', u.last_name) AS manager,
       COUNT(d.donation_id) AS donations,
       COALESCE(SUM(d.amount), 0) AS total_received
FROM Program p
JOIN User u ON u.user_id = p.manager_user_id
LEFT JOIN (SELECT dn.donation_id, dn.amount,
                  COALESCE(dn.direct_program_id, c.program_id) AS program_id
           FROM Donation dn
           LEFT JOIN Campaign c ON c.campaign_id = dn.campaign_id) d
       ON d.program_id = p.program_id
GROUP BY p.program_id, p.program_name, u.first_name, u.last_name
ORDER BY p.program_id;

-- J2: Campaign progress (derived attributes raised_amount and percent_achieved)
SELECT c.campaign_id, c.campaign_title, p.program_name, c.target_amount,
       COALESCE(SUM(d.amount), 0) AS raised_amount,
       ROUND(COALESCE(SUM(d.amount), 0) * 100 / c.target_amount, 2) AS percent_achieved,
       c.campaign_status
FROM Campaign c
JOIN Program p ON p.program_id = c.program_id
LEFT JOIN Donation d ON d.campaign_id = c.campaign_id
GROUP BY c.campaign_id, c.campaign_title, p.program_name, c.target_amount, c.campaign_status
ORDER BY c.campaign_id;

-- J3: Volunteer applications (4-table join across the M:N relationship)
SELECT CONCAT(u.first_name, ' ', u.last_name) AS volunteer,
       o.opp_title, p.program_name, va.vol_app_status, va.vol_applied_date
FROM VolunteerApplication va
JOIN User u                 ON u.user_id = va.user_id
JOIN VolunteerOpportunity o ON o.opportunity_id = va.opportunity_id
JOIN Program p              ON p.program_id = o.program_id
ORDER BY va.vol_applied_date;

-- J4: Success stories with their child (optional) and media count
SELECT s.story_id, s.story_title, p.program_name,
       COALESCE(b.beneficiary_alias, '(no specific child)') AS beneficiary,
       COUNT(m.media_seq) AS media_items
FROM SuccessStory s
JOIN Program p ON p.program_id = s.program_id
LEFT JOIN Beneficiary b ON b.program_id = s.story_beneficiary_program_id
                       AND b.beneficiary_seq = s.story_beneficiary_seq
LEFT JOIN StoryMedia m  ON m.story_id = s.story_id
GROUP BY s.story_id, s.story_title, p.program_name, b.beneficiary_alias
ORDER BY s.story_id;

-- J5: Program alignment with UN SDGs (M:N through ProgramSDGAlignment)
SELECT p.program_name,
       CONCAT('SDG ', g.sdg_number, ': ', g.sdg_title) AS sdg_goal,
       a.contribution_weight_percent
FROM ProgramSDGAlignment a
JOIN Program p ON p.program_id = a.program_id
JOIN SDGGoal g ON g.sdg_id = a.sdg_id
ORDER BY p.program_id, a.contribution_weight_percent DESC;

-- J6: Job applications with their opening
-- (same email, two different surnames: applicant_email does NOT determine the name)
SELECT o.job_title,
       CONCAT(j.applicant_first_name, ' ', j.applicant_last_name) AS applicant,
       j.applicant_email, j.application_status
FROM JobApplication j
JOIN CareerOpening o ON o.opening_id = j.opening_id
ORDER BY j.applicant_email, j.job_applied_date;


-- =====================================================================
-- PART E - PHASE 3: LOSSLESS-JOIN AND DEPENDENCY-PRESERVATION CHECKS
-- =====================================================================

-- 1. Rebuild the 2NF relation (before the 3NF split) as a test table
CREATE TABLE lj_original AS
SELECT j.job_application_id, j.applicant_first_name, j.applicant_last_name,
       j.applicant_email, j.resume_url, j.job_applied_date, j.application_status,
       o.opening_id, o.job_posted_by_user_id, o.job_title, o.department,
       o.job_location, o.posted_date, o.opening_status
FROM JobApplication j
JOIN CareerOpening o ON o.opening_id = j.opening_id;

-- 2. CORRECT decomposition: common attribute = opening_id (primary key of R1)
CREATE TABLE lj_r1 AS
SELECT DISTINCT opening_id, job_posted_by_user_id, job_title, department,
       job_location, posted_date, opening_status
FROM lj_original;

CREATE TABLE lj_r2 AS
SELECT DISTINCT job_application_id, opening_id, applicant_first_name, applicant_last_name,
       applicant_email, resume_url, job_applied_date, application_status
FROM lj_original;

-- RESULT 1: lossless check (all three numbers must be equal)
SELECT (SELECT COUNT(*) FROM lj_original) AS original_rows,
       (SELECT COUNT(*) FROM lj_r1 NATURAL JOIN lj_r2) AS rejoined_rows,
       (SELECT COUNT(*) FROM lj_original
          NATURAL JOIN (SELECT * FROM lj_r1 NATURAL JOIN lj_r2) x) AS identical_rows;

-- 3. WRONG decomposition: common attribute = applicant_email (NOT a key of either part)
CREATE TABLE lj_bad1 AS
SELECT DISTINCT job_application_id, applicant_email FROM lj_original;

CREATE TABLE lj_bad2 AS
SELECT DISTINCT applicant_email, opening_id, job_title FROM lj_original;

-- RESULT 2: lossy check (rejoined count is larger than original)
SELECT (SELECT COUNT(*) FROM lj_original) AS original_rows,
       (SELECT COUNT(*) FROM lj_bad1 NATURAL JOIN lj_bad2) AS rejoined_rows;

-- RESULT 3: the spurious (fake) rows created by the wrong decomposition
SELECT b1.job_application_id, b2.opening_id, b2.job_title
FROM lj_bad1 b1
JOIN lj_bad2 b2 ON b2.applicant_email = b1.applicant_email
WHERE NOT EXISTS (SELECT 1 FROM JobApplication j
                  WHERE j.job_application_id = b1.job_application_id
                    AND j.opening_id = b2.opening_id);

-- 4. Clean up the test tables (the real 15 tables are untouched)
DROP TABLE lj_original, lj_r1, lj_r2, lj_bad1, lj_bad2;

-- Dependency preservation: every PK / UNIQUE constraint (each enforces one FD)
SELECT tc.TABLE_NAME      AS table_name,
       tc.CONSTRAINT_TYPE AS key_type,
       tc.CONSTRAINT_NAME AS constraint_name,
       GROUP_CONCAT(k.COLUMN_NAME ORDER BY k.ORDINAL_POSITION SEPARATOR ', ') AS key_columns
FROM information_schema.TABLE_CONSTRAINTS tc
JOIN information_schema.KEY_COLUMN_USAGE k
  ON  k.CONSTRAINT_SCHEMA = tc.CONSTRAINT_SCHEMA
  AND k.TABLE_NAME        = tc.TABLE_NAME
  AND k.CONSTRAINT_NAME   = tc.CONSTRAINT_NAME
WHERE tc.TABLE_SCHEMA = 'udaan_db'
  AND tc.CONSTRAINT_TYPE IN ('PRIMARY KEY', 'UNIQUE')
GROUP BY tc.TABLE_NAME, tc.CONSTRAINT_TYPE, tc.CONSTRAINT_NAME
ORDER BY tc.TABLE_NAME, tc.CONSTRAINT_TYPE;


-- =====================================================================
-- PART F - PHASE 4: STORED PROGRAMS
-- Implementation order: Functions -> Triggers -> Procedures -> Cursors
-- (the cursors call the functions; the procedures insert through the
-- triggers). Run each CREATE block with Cmd + Shift + Return.
-- =====================================================================


-- ---------------------------------------------------------------------
-- F1. fn_campaign_progress - percentage of a campaign's target raised
-- ---------------------------------------------------------------------
USE udaan_db;
DROP FUNCTION IF EXISTS fn_campaign_progress;
DELIMITER $$
CREATE FUNCTION fn_campaign_progress(p_campaign_id INT)
RETURNS DECIMAL(7,2)
READS SQL DATA
BEGIN
  DECLARE v_target DECIMAL(12,2);
  DECLARE v_raised DECIMAL(14,2);
  DECLARE v_count  INT;
  DECLARE v_msg    VARCHAR(120);

  -- Exception 1: no campaign ID given
  IF p_campaign_id IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'fn_campaign_progress: campaign ID cannot be NULL';
  END IF;

  -- Exception 2: campaign does not exist
  SELECT COUNT(*) INTO v_count FROM Campaign WHERE campaign_id = p_campaign_id;
  IF v_count = 0 THEN
    SET v_msg = CONCAT('fn_campaign_progress: campaign ', p_campaign_id, ' does not exist');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
  END IF;

  SELECT target_amount INTO v_target
  FROM Campaign WHERE campaign_id = p_campaign_id;

  SELECT COALESCE(SUM(amount), 0) INTO v_raised
  FROM Donation WHERE campaign_id = p_campaign_id;

  -- Exception 3: defensive check against division by zero
  IF v_target IS NULL OR v_target <= 0 THEN
    RETURN 0.00;
  END IF;

  RETURN ROUND(v_raised * 100 / v_target, 2);
END $$
DELIMITER ;

-- F1 demonstration: progress of every campaign
SELECT campaign_id, campaign_title, target_amount,
       fn_campaign_progress(campaign_id) AS percent_achieved
FROM Campaign
ORDER BY campaign_id;

-- F1 exception test (EXPECTED ERROR 1644: campaign 999 does not exist)
SELECT fn_campaign_progress(999) AS percent_achieved;


-- ---------------------------------------------------------------------
-- F2. fn_impact_growth - year-on-year % change in beneficiaries reached
-- ---------------------------------------------------------------------
USE udaan_db;
DROP FUNCTION IF EXISTS fn_impact_growth;
DELIMITER $$
CREATE FUNCTION fn_impact_growth(p_program_id INT, p_year INT)
RETURNS DECIMAL(7,2)
READS SQL DATA
BEGIN
  DECLARE v_count INT;
  DECLARE v_curr  INT;
  DECLARE v_prev  INT;
  DECLARE v_msg   VARCHAR(150);

  -- Exception 1: missing input
  IF p_program_id IS NULL OR p_year IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'fn_impact_growth: program ID and year are both required';
  END IF;

  -- Exception 2: program does not exist
  SELECT COUNT(*) INTO v_count FROM Program WHERE program_id = p_program_id;
  IF v_count = 0 THEN
    SET v_msg = CONCAT('fn_impact_growth: program ', p_program_id, ' does not exist');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
  END IF;

  -- Exception 3: no impact record for the requested year
  SELECT COUNT(*) INTO v_count
  FROM ImpactRecord WHERE program_id = p_program_id AND report_year = p_year;
  IF v_count = 0 THEN
    SET v_msg = CONCAT('fn_impact_growth: no impact record for program ',
                       p_program_id, ' in ', p_year);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
  END IF;

  SELECT beneficiaries_reached INTO v_curr
  FROM ImpactRecord WHERE program_id = p_program_id AND report_year = p_year;

  -- Normal case with no comparison possible: no previous-year record
  SELECT COUNT(*) INTO v_count
  FROM ImpactRecord WHERE program_id = p_program_id AND report_year = p_year - 1;
  IF v_count = 0 THEN
    RETURN NULL;
  END IF;

  SELECT beneficiaries_reached INTO v_prev
  FROM ImpactRecord WHERE program_id = p_program_id AND report_year = p_year - 1;

  -- Division-by-zero protection
  IF v_prev = 0 THEN
    RETURN NULL;
  END IF;

  RETURN ROUND((v_curr - v_prev) * 100 / v_prev, 2);
END $$
DELIMITER ;

-- F2 demonstration: growth for every impact record
SELECT program_id, report_year, beneficiaries_reached,
       fn_impact_growth(program_id, report_year) AS growth_percentage
FROM ImpactRecord
ORDER BY program_id, report_year;

-- F2 exception test (EXPECTED ERROR 1644: no impact record for program 101 in 2030)
SELECT fn_impact_growth(101, 2030) AS growth_percentage;


-- ---------------------------------------------------------------------
-- T1. trg_donation_before_insert - validate donations before insert
-- ---------------------------------------------------------------------
USE udaan_db;
DROP TRIGGER IF EXISTS trg_donation_before_insert;
DELIMITER $$
CREATE TRIGGER trg_donation_before_insert
BEFORE INSERT ON Donation
FOR EACH ROW
BEGIN
  DECLARE v_status VARCHAR(10);
  DECLARE v_start  DATE;
  DECLARE v_end    DATE;
  DECLARE v_role   VARCHAR(10);
  DECLARE v_acct   VARCHAR(10);
  DECLARE v_msg    VARCHAR(200);

  -- Automatic clean-up of NEW values
  SET NEW.receipt_number = UPPER(TRIM(NEW.receipt_number));

  -- Rule 1: no future-dated donations
  IF NEW.donation_date > CURDATE() THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Donation rejected: donation date cannot be in the future';
  END IF;

  -- Rules 2 and 3: campaign must be Active, and the date must be inside the campaign period
  IF NEW.campaign_id IS NOT NULL THEN
    SET v_status = (SELECT campaign_status     FROM Campaign WHERE campaign_id = NEW.campaign_id);
    SET v_start  = (SELECT campaign_start_date FROM Campaign WHERE campaign_id = NEW.campaign_id);
    SET v_end    = (SELECT campaign_end_date   FROM Campaign WHERE campaign_id = NEW.campaign_id);

    IF v_status IS NULL THEN
      SET v_msg = CONCAT('Donation rejected: campaign ', NEW.campaign_id, ' does not exist');
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    ELSEIF v_status <> 'Active' THEN
      SET v_msg = CONCAT('Donation rejected: campaign ', NEW.campaign_id, ' is ', v_status,
                         '; only Active campaigns accept donations');
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    ELSEIF NEW.donation_date < v_start OR NEW.donation_date > v_end THEN
      SET v_msg = CONCAT('Donation rejected: date ', NEW.donation_date,
                         ' is outside campaign period ', v_start, ' to ', v_end);
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;
  END IF;

  -- Rule 4: a linked donor must be an Active user with the Donor role
  IF NEW.donor_user_id IS NOT NULL THEN
    SET v_role = (SELECT role           FROM User WHERE user_id = NEW.donor_user_id);
    SET v_acct = (SELECT account_status FROM User WHERE user_id = NEW.donor_user_id);

    IF v_role IS NULL THEN
      SET v_msg = CONCAT('Donation rejected: user ', NEW.donor_user_id, ' does not exist');
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    ELSEIF v_role <> 'Donor' THEN
      SET v_msg = CONCAT('Donation rejected: user ', NEW.donor_user_id, ' has role ', v_role,
                         '; only Donor accounts can donate');
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    ELSEIF v_acct <> 'Active' THEN
      SET v_msg = CONCAT('Donation rejected: donor account ', NEW.donor_user_id, ' is ', v_acct);
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;
  END IF;
END $$
DELIMITER ;

SHOW TRIGGERS LIKE 'Donation';

-- T1 test 1: VALID donation - trigger lets it through and cleans the receipt number
INSERT INTO Donation (donation_id, receipt_number, donor_user_id, campaign_id, direct_program_id, amount,
    donation_date, payment_mode, is_anonymous)
VALUES (407, ' rec-2024-0200 ', 3, 201, NULL, 2000.00, '2024-05-20', 'UPI', 'No');
SELECT donation_id, receipt_number, donor_user_id, campaign_id, amount, donation_date
FROM Donation WHERE donation_id = 407;

-- T1 test 2 (EXPECTED ERROR 1644): campaign 203 is Completed
INSERT INTO Donation (donation_id, receipt_number, donor_user_id, campaign_id, direct_program_id, amount,
    donation_date, payment_mode, is_anonymous)
VALUES (408, 'REC-TEST-03', 3, 203, NULL, 1000.00, '2023-11-20', 'UPI', 'No');

-- T1 test 3 (EXPECTED ERROR 1644): date outside campaign 201's period (2024-03-01 to 2024-06-30)
INSERT INTO Donation (donation_id, receipt_number, donor_user_id, campaign_id, direct_program_id, amount,
    donation_date, payment_mode, is_anonymous)
VALUES (409, 'REC-TEST-04', 3, 201, NULL, 1000.00, '2024-09-01', 'UPI', 'No');

-- T1 test 4 (EXPECTED ERROR 1644): user 5 is a Volunteer, not a Donor
INSERT INTO Donation (donation_id, receipt_number, donor_user_id, campaign_id, direct_program_id, amount,
    donation_date, payment_mode, is_anonymous)
VALUES (410, 'REC-TEST-05', 5, NULL, 101, 1000.00, '2024-05-01', 'UPI', 'No');


-- ---------------------------------------------------------------------
-- T2. trg_volapp_after_update - manage volunteer slots after update
-- ---------------------------------------------------------------------
USE udaan_db;
DROP TRIGGER IF EXISTS trg_volapp_after_update;
DELIMITER $$
CREATE TRIGGER trg_volapp_after_update
AFTER UPDATE ON VolunteerApplication
FOR EACH ROW
BEGIN
  DECLARE v_slots  INT;
  DECLARE v_status VARCHAR(10);
  DECLARE v_msg    VARCHAR(200);

  -- Rule 1: a Rejected application cannot be reopened
  IF OLD.vol_app_status = 'Rejected' AND NEW.vol_app_status <> 'Rejected' THEN
    SET v_msg = CONCAT('Update rejected: application of user ', NEW.user_id,
                       ' for opportunity ', NEW.opportunity_id,
                       ' was Rejected and cannot be reopened');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
  END IF;

  -- Rule 2: confirming a volunteer uses up one slot
  IF OLD.vol_app_status <> 'Confirmed' AND NEW.vol_app_status = 'Confirmed' THEN
    SET v_slots  = (SELECT slots_available FROM VolunteerOpportunity
                   WHERE opportunity_id = NEW.opportunity_id);
    SET v_status = (SELECT opportunity_status FROM VolunteerOpportunity
                   WHERE opportunity_id = NEW.opportunity_id);

    IF v_status = 'Closed' THEN
      SET v_msg = CONCAT('Update rejected: opportunity ', NEW.opportunity_id,
                         ' is Closed; no more volunteers can be confirmed');
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    ELSEIF v_slots <= 0 THEN
      SET v_msg = CONCAT('Update rejected: opportunity ', NEW.opportunity_id, ' has no slots left');
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
    END IF;

    UPDATE VolunteerOpportunity
    SET slots_available = slots_available - 1
    WHERE opportunity_id = NEW.opportunity_id;

    UPDATE VolunteerOpportunity
    SET opportunity_status = 'Closed'
    WHERE opportunity_id = NEW.opportunity_id AND slots_available = 0;
  END IF;

  -- Rule 3: un-confirming a volunteer gives the slot back
  IF OLD.vol_app_status = 'Confirmed' AND NEW.vol_app_status <> 'Confirmed' THEN
    UPDATE VolunteerOpportunity
    SET slots_available = slots_available + 1
    WHERE opportunity_id = NEW.opportunity_id;
  END IF;
END $$
DELIMITER ;

SHOW TRIGGERS LIKE 'VolunteerApplication';

-- T2 step 0: slots BEFORE
SELECT opportunity_id, opp_title, slots_available, opportunity_status
FROM VolunteerOpportunity WHERE opportunity_id IN (501, 503, 504);

-- T2 step 1: confirm user 6 for opportunity 501 (slot -1)
UPDATE VolunteerApplication SET vol_app_status = 'Confirmed'
WHERE user_id = 6 AND opportunity_id = 501;

-- T2 step 2: move user 5 from Confirmed to Shortlisted on 504 (slot +1)
UPDATE VolunteerApplication SET vol_app_status = 'Shortlisted'
WHERE user_id = 5 AND opportunity_id = 504;

-- T2 step 3: slots AFTER
SELECT opportunity_id, opp_title, slots_available, opportunity_status
FROM VolunteerOpportunity WHERE opportunity_id IN (501, 503, 504);

-- T2 step 4 (EXPECTED ERROR 1644): reopening a Rejected application
UPDATE VolunteerApplication SET vol_app_status = 'Applied'
WHERE user_id = 6 AND opportunity_id = 503;

-- T2 step 5: new application on a Closed opportunity (1 row inserted)
INSERT INTO VolunteerApplication (user_id, opportunity_id, vol_app_status, vol_applied_date, cover_note)
VALUES (5, 503, 'Applied', '2024-01-20', 'Happy to help at the shelter');

-- T2 step 6 (EXPECTED ERROR 1644): confirming on a Closed opportunity
UPDATE VolunteerApplication SET vol_app_status = 'Confirmed'
WHERE user_id = 5 AND opportunity_id = 503;


-- ---------------------------------------------------------------------
-- P1. sp_record_donation - record a donation with an automatic receipt
-- ---------------------------------------------------------------------
USE udaan_db;
DROP PROCEDURE IF EXISTS sp_record_donation;
DELIMITER $$
CREATE PROCEDURE sp_record_donation(
  IN  p_donor_user_id INT,
  IN  p_campaign_id   INT,
  IN  p_program_id    INT,
  IN  p_amount        DECIMAL(12,2),
  IN  p_date          DATE,
  IN  p_mode          VARCHAR(15),
  OUT p_receipt       VARCHAR(30),
  OUT p_message       VARCHAR(255)
)
BEGIN
  DECLARE v_seq   INT;
  DECLARE v_anon  VARCHAR(3);
  DECLARE v_errno INT;
  DECLARE v_text  VARCHAR(200);

  -- Exception handler: catches ANY SQL error (including trigger SIGNALs)
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1
      v_errno = MYSQL_ERRNO, v_text = MESSAGE_TEXT;
    ROLLBACK;
    SET p_receipt = NULL;
    SET p_message = CONCAT('FAILED (', v_errno, '): ', v_text);
  END;

  -- Input validation
  IF p_amount IS NULL OR p_amount <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Amount must be greater than zero';
  END IF;

  IF (p_campaign_id IS NULL AND p_program_id IS NULL)
     OR (p_campaign_id IS NOT NULL AND p_program_id IS NOT NULL) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Give either a campaign or a program (general fund), not both or neither';
  END IF;

  SET v_anon = IF(p_donor_user_id IS NULL, 'Yes', 'No');

  START TRANSACTION;

  -- Automatic receipt number: REC-<year>-<4-digit sequence>
  SELECT COALESCE(MAX(CAST(SUBSTRING(receipt_number, 10) AS UNSIGNED)), 0) + 1
  INTO v_seq
  FROM Donation
  WHERE receipt_number LIKE CONCAT('REC-', YEAR(p_date), '-%');

  SET p_receipt = CONCAT('REC-', YEAR(p_date), '-', LPAD(v_seq, 4, '0'));

  INSERT INTO Donation (receipt_number, donor_user_id, campaign_id, direct_program_id,
                        amount, donation_date, payment_mode, is_anonymous)
  VALUES (p_receipt, p_donor_user_id, p_campaign_id, p_program_id,
          p_amount, p_date, p_mode, v_anon);

  COMMIT;

  SET p_message = CONCAT('SUCCESS: donation ', LAST_INSERT_ID(),
                         ' recorded with receipt ', p_receipt);
END $$
DELIMITER ;

SHOW PROCEDURE STATUS WHERE Db = 'udaan_db';

-- P1 test 1: valid donation to a campaign
CALL sp_record_donation(4, 202, NULL, 7500.00, '2024-06-10', 'Card', @receipt, @msg);
SELECT @receipt AS receipt_number, @msg AS message;

-- P1 test 2: anonymous donation to the general fund of program 104
CALL sp_record_donation(NULL, NULL, 104, 3000.00, '2024-07-01', 'UPI', @receipt, @msg);
SELECT @receipt AS receipt_number, @msg AS message;

SELECT donation_id, receipt_number, donor_user_id, campaign_id, direct_program_id,
       amount, donation_date, is_anonymous
FROM Donation WHERE donation_id IN (408, 409);

-- P1 test 3: error caught from the trigger (campaign 203 is Completed)
CALL sp_record_donation(3, 203, NULL, 1000.00, '2023-11-20', 'UPI', @receipt, @msg);
SELECT @receipt AS receipt_number, @msg AS message;

-- P1 test 4: error caught from validation (negative amount)
CALL sp_record_donation(3, 201, NULL, -500.00, '2024-05-25', 'UPI', @receipt, @msg);
SELECT @receipt AS receipt_number, @msg AS message;


-- ---------------------------------------------------------------------
-- P2. sp_apply_volunteer - apply for a volunteer opportunity
-- ---------------------------------------------------------------------
USE udaan_db;
DROP PROCEDURE IF EXISTS sp_apply_volunteer;
DELIMITER $$
CREATE PROCEDURE sp_apply_volunteer(
  IN    p_user_id        INT,
  IN    p_opportunity_id INT,
  INOUT p_note           TEXT,
  OUT   p_message        VARCHAR(255)
)
BEGIN
  DECLARE v_role   VARCHAR(10);
  DECLARE v_acct   VARCHAR(10);
  DECLARE v_status VARCHAR(10);
  DECLARE v_slots  INT;
  DECLARE v_text   VARCHAR(200);

  -- Specific handler: duplicate primary key (already applied)
  DECLARE EXIT HANDLER FOR 1062
  BEGIN
    SET p_message = CONCAT('FAILED: user ', p_user_id,
                           ' has already applied for opportunity ', p_opportunity_id);
  END;

  -- General handler: any other SQL error or SIGNAL
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_text = MESSAGE_TEXT;
    SET p_message = CONCAT('FAILED: ', v_text);
  END;

  -- User checks
  SET v_role = (SELECT role           FROM User WHERE user_id = p_user_id);
  SET v_acct = (SELECT account_status FROM User WHERE user_id = p_user_id);

  IF v_role IS NULL THEN
    SET v_text = CONCAT('user ', p_user_id, ' does not exist');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
  ELSEIF v_role <> 'Volunteer' THEN
    SET v_text = CONCAT('user ', p_user_id, ' is a ', v_role, ', not a Volunteer');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
  ELSEIF v_acct <> 'Active' THEN
    SET v_text = CONCAT('user ', p_user_id, ' account is ', v_acct);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
  END IF;

  -- Opportunity checks
  SET v_status = (SELECT opportunity_status FROM VolunteerOpportunity WHERE opportunity_id = p_opportunity_id);
  SET v_slots  = (SELECT slots_available    FROM VolunteerOpportunity WHERE opportunity_id = p_opportunity_id);

  IF v_status IS NULL THEN
    SET v_text = CONCAT('opportunity ', p_opportunity_id, ' does not exist');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
  ELSEIF v_status <> 'Open' THEN
    SET v_text = CONCAT('opportunity ', p_opportunity_id, ' is ', v_status);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
  ELSEIF v_slots <= 0 THEN
    SET v_text = CONCAT('opportunity ', p_opportunity_id, ' has no slots left');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
  END IF;

  -- INOUT: fill in a default cover note when none is given
  IF p_note IS NULL OR TRIM(p_note) = '' THEN
    SET p_note = 'No cover note provided';
  END IF;

  INSERT INTO VolunteerApplication (user_id, opportunity_id, vol_app_status, vol_applied_date, cover_note)
  VALUES (p_user_id, p_opportunity_id, 'Applied', CURDATE(), p_note);

  SET p_message = CONCAT('SUCCESS: user ', p_user_id, ' applied for opportunity ',
                         p_opportunity_id, ' (', v_slots, ' slots open)');
END $$
DELIMITER ;

SHOW PROCEDURE STATUS WHERE Db = 'udaan_db';

-- P2 setup: a new Active volunteer for the demo
INSERT INTO User (user_id, first_name, last_name, email, password_hash, join_date, role, account_status)
VALUES (7, 'Karan', 'Mehta', 'karan.m@example.com', 'hash_karan_07', '2024-06-01', 'Volunteer', 'Active');

-- P2 test 1: valid application with no note (INOUT fills in a default)
SET @note = NULL;
CALL sp_apply_volunteer(7, 502, @note, @msg);
SELECT @note AS cover_note_returned, @msg AS message;

-- P2 test 2: duplicate application (1062 handler)
SET @note = 'Applying again';
CALL sp_apply_volunteer(7, 502, @note, @msg);
SELECT @msg AS message;

-- P2 test 3: user 6 is Suspended
SET @note = 'Keen to help';
CALL sp_apply_volunteer(6, 502, @note, @msg);
SELECT @msg AS message;

-- P2 test 4: opportunity 503 is Closed
SET @note = 'Keen to help';
CALL sp_apply_volunteer(7, 503, @note, @msg);
SELECT @msg AS message;

-- P2 test 5: user 3 is a Donor
SET @note = 'Keen to help';
CALL sp_apply_volunteer(3, 502, @note, @msg);
SELECT @msg AS message;

-- Saved row
SELECT * FROM VolunteerApplication WHERE user_id = 7;


-- ---------------------------------------------------------------------
-- C1. sp_campaign_report - cursor: campaign performance report
-- ---------------------------------------------------------------------
USE udaan_db;
DROP PROCEDURE IF EXISTS sp_campaign_report;
DELIMITER $$
CREATE PROCEDURE sp_campaign_report(
  IN  p_status    VARCHAR(10),
  OUT p_processed INT
)
BEGIN
  -- 1. Variables
  DECLARE v_done   INT DEFAULT 0;
  DECLARE v_id     INT;
  DECLARE v_title  VARCHAR(150);
  DECLARE v_status VARCHAR(10);
  DECLARE v_target DECIMAL(12,2);
  DECLARE v_end    DATE;
  DECLARE v_raised DECIMAL(14,2);
  DECLARE v_pct    DECIMAL(7,2);
  DECLARE v_band   VARCHAR(20);
  DECLARE v_action VARCHAR(30);
  DECLARE v_text   VARCHAR(200);

  -- 2. Cursor
  DECLARE cur_campaigns CURSOR FOR
    SELECT campaign_id, campaign_title, campaign_status, target_amount, campaign_end_date
    FROM Campaign
    WHERE p_status IS NULL OR campaign_status = p_status
    ORDER BY campaign_id;

  -- 3. Handlers
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_text = MESSAGE_TEXT;
    SET p_processed = -1;
    SELECT CONCAT('Report aborted: ', v_text) AS error_message;
  END;

  -- 4. Validate input
  IF p_status IS NOT NULL
     AND p_status NOT IN ('Draft','Active','Completed','Cancelled') THEN
    SET v_text = CONCAT('invalid campaign status "', p_status,
                        '" (use Draft, Active, Completed, Cancelled or NULL)');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
  END IF;

  SET p_processed = 0;

  DROP TEMPORARY TABLE IF EXISTS tmp_campaign_report;
  CREATE TEMPORARY TABLE tmp_campaign_report (
    campaign_id      INT,
    campaign_title   VARCHAR(150),
    campaign_status  VARCHAR(10),
    target_amount    DECIMAL(12,2),
    raised_amount    DECIMAL(14,2),
    percent_achieved DECIMAL(7,2),
    funding_band     VARCHAR(20),
    action_status    VARCHAR(30)
  );

  -- 5. OPEN, FETCH in a loop, CLOSE
  OPEN cur_campaigns;
  read_loop: LOOP
    FETCH cur_campaigns INTO v_id, v_title, v_status, v_target, v_end;
    IF v_done = 1 THEN
      LEAVE read_loop;
    END IF;

    SET v_raised = (SELECT COALESCE(SUM(amount), 0) FROM Donation WHERE campaign_id = v_id);
    SET v_pct    = fn_campaign_progress(v_id);

    SET v_band = CASE
      WHEN v_pct >= 100 THEN 'Target met'
      WHEN v_pct >= 50  THEN 'Over half'
      WHEN v_pct > 0    THEN 'Below half'
      ELSE 'No donations'
    END;

    SET v_action = CASE
      WHEN v_status = 'Draft' THEN 'Not launched'
      WHEN v_status IN ('Completed','Cancelled') THEN 'Closed'
      WHEN v_end < CURDATE() THEN 'Ended - needs closing'
      WHEN v_pct >= 100 THEN 'Target reached'
      ELSE 'Running'
    END;

    INSERT INTO tmp_campaign_report
    VALUES (v_id, v_title, v_status, v_target, v_raised, v_pct, v_band, v_action);

    SET p_processed = p_processed + 1;
  END LOOP;
  CLOSE cur_campaigns;

  SELECT * FROM tmp_campaign_report ORDER BY campaign_id;
END $$
DELIMITER ;

SHOW PROCEDURE STATUS WHERE Db = 'udaan_db';

-- C1 tests
CALL sp_campaign_report(NULL, @processed);
SELECT @processed AS campaigns_processed;

CALL sp_campaign_report('Active', @processed);
SELECT @processed AS campaigns_processed;

CALL sp_campaign_report('Cancelled', @processed);
SELECT @processed AS campaigns_processed;

-- C1 exception test (handled: returns error_message, processed = -1)
CALL sp_campaign_report('Paused', @processed);
SELECT @processed AS campaigns_processed;


-- ---------------------------------------------------------------------
-- C2. sp_impact_compliance - cursor: annual impact compliance check
-- ---------------------------------------------------------------------
USE udaan_db;
DROP PROCEDURE IF EXISTS sp_impact_compliance;
DELIMITER $$
CREATE PROCEDURE sp_impact_compliance(
  IN  p_year    INT,
  OUT p_missing INT
)
BEGIN
  -- 1. Variables
  DECLARE v_done    INT DEFAULT 0;
  DECLARE v_id      INT;
  DECLARE v_name    VARCHAR(100);
  DECLARE v_pstatus VARCHAR(10);
  DECLARE v_start   DATE;
  DECLARE v_count   INT;
  DECLARE v_reached INT;
  DECLARE v_growth  DECIMAL(7,2);
  DECLARE v_text    VARCHAR(200);

  -- 2. Cursor
  DECLARE cur_programs CURSOR FOR
    SELECT program_id, program_name, program_status, program_start_date
    FROM Program
    ORDER BY program_id;

  -- 3. Handlers
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_text = MESSAGE_TEXT;
    SET p_missing = -1;
    SELECT CONCAT('Compliance check aborted: ', v_text) AS error_message;
  END;

  -- 4. Validate input
  IF p_year IS NULL OR p_year < 2000 OR p_year > YEAR(CURDATE()) THEN
    SET v_text = CONCAT('invalid year ', IFNULL(p_year, 'NULL'),
                        ' (must be between 2000 and ', YEAR(CURDATE()), ')');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
  END IF;

  SET p_missing = 0;

  DROP TEMPORARY TABLE IF EXISTS tmp_impact_compliance;
  CREATE TEMPORARY TABLE tmp_impact_compliance (
    program_id            INT,
    program_name          VARCHAR(100),
    program_status        VARCHAR(10),
    report_year           INT,
    compliance            VARCHAR(20),
    beneficiaries_reached INT,
    growth_percentage     DECIMAL(7,2),
    remark                VARCHAR(60)
  );

  -- 5. OPEN, FETCH in a loop, CLOSE
  OPEN cur_programs;
  read_loop: LOOP
    FETCH cur_programs INTO v_id, v_name, v_pstatus, v_start;
    IF v_done = 1 THEN
      LEAVE read_loop;
    END IF;

    IF YEAR(v_start) > p_year THEN
      INSERT INTO tmp_impact_compliance
      VALUES (v_id, v_name, v_pstatus, p_year, 'Not applicable', NULL, NULL,
              CONCAT('Program started in ', YEAR(v_start)));
    ELSE
      -- COUNT(*) instead of SELECT ... INTO, so NOT FOUND is not fired early
      SELECT COUNT(*) INTO v_count
      FROM ImpactRecord WHERE program_id = v_id AND report_year = p_year;

      IF v_count = 0 THEN
        INSERT INTO tmp_impact_compliance
        VALUES (v_id, v_name, v_pstatus, p_year, 'MISSING', NULL, NULL,
                'Impact record must be submitted');
        SET p_missing = p_missing + 1;
      ELSE
        SET v_reached = (SELECT beneficiaries_reached FROM ImpactRecord
                         WHERE program_id = v_id AND report_year = p_year);
        SET v_growth  = fn_impact_growth(v_id, p_year);
        INSERT INTO tmp_impact_compliance
        VALUES (v_id, v_name, v_pstatus, p_year, 'Reported', v_reached, v_growth,
                IF(v_growth IS NULL, 'No previous year to compare', 'Growth calculated'));
      END IF;
    END IF;
  END LOOP;
  CLOSE cur_programs;

  SELECT * FROM tmp_impact_compliance ORDER BY program_id;
END $$
DELIMITER ;

SHOW PROCEDURE STATUS WHERE Db = 'udaan_db';

-- C2 tests
CALL sp_impact_compliance(2024, @missing);
SELECT @missing AS programs_missing;

CALL sp_impact_compliance(2023, @missing);
SELECT @missing AS programs_missing;

CALL sp_impact_compliance(2025, @missing);
SELECT @missing AS programs_missing;

-- C2 exception test (handled: returns error_message, programs_missing = -1)
CALL sp_impact_compliance(2035, @missing);
SELECT @missing AS programs_missing;

-- ======================= END OF SCRIPT ===============================
