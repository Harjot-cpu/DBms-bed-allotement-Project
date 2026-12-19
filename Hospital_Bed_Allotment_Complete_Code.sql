-- Hospital Bed Allotment System - complete SQL code (Phases 2, 3 and 4)
-- Harjot Singh | Roll No. 2510993113
-- Run top to bottom on MySQL 8.0.16+. Statements that are meant to FAIL (constraint demos)
-- and the Phase 4 test calls are commented out; remove the leading "-- " to try them.

-- ======================================================================
-- PHASE 2 - ER model implementation (database HospitalBedDB)
-- ======================================================================

-- --- Tables (1/2) ---
CREATE DATABASE HospitalBedDB;
USE HospitalBedDB;
CREATE TABLE Hospital (Hospital_ID INT AUTO_INCREMENT PRIMARY KEY, Hospital_Name VARCHAR(100) NOT NULL,
  Street VARCHAR(100), City VARCHAR(50), State VARCHAR(50), Pincode CHAR(6), Phone VARCHAR(15));
CREATE TABLE Department (Department_ID INT AUTO_INCREMENT PRIMARY KEY, Hospital_ID INT NOT NULL,
  Department_Name VARCHAR(80) NOT NULL, Floor_No TINYINT,
  CONSTRAINT uq_department_name UNIQUE (Hospital_ID, Department_Name),
  CONSTRAINT fk_department_hospital_id FOREIGN KEY (Hospital_ID) REFERENCES Hospital(Hospital_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT);
CREATE TABLE Ward (Ward_ID INT AUTO_INCREMENT PRIMARY KEY, Department_ID INT NOT NULL,
  Ward_Name VARCHAR(60) NOT NULL,
  Ward_Type ENUM('General','Semi-Private','Private','ICU','Emergency','Maternity') NOT NULL,
  Capacity INT NOT NULL,
  CONSTRAINT chk_ward_capacity CHECK (Capacity > 0),
  CONSTRAINT uq_ward_name UNIQUE (Department_ID, Ward_Name),
  CONSTRAINT fk_ward_department_id FOREIGN KEY (Department_ID) REFERENCES Department(Department_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT);
CREATE TABLE Bed (Bed_ID INT AUTO_INCREMENT PRIMARY KEY, Ward_ID INT NOT NULL, Bed_Number VARCHAR(10) NOT NULL,
  Bed_Type ENUM('Standard','ICU','Electric','Paediatric') NOT NULL,
  Bed_Status ENUM('Available','Occupied','Maintenance') NOT NULL DEFAULT 'Available',
  CONSTRAINT uq_bed_number UNIQUE (Ward_ID, Bed_Number),
  CONSTRAINT fk_bed_ward_id FOREIGN KEY (Ward_ID) REFERENCES Ward(Ward_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT);
CREATE TABLE Patient (Patient_ID INT AUTO_INCREMENT PRIMARY KEY, First_Name VARCHAR(50) NOT NULL,
  Last_Name VARCHAR(50), Date_of_Birth DATE NOT NULL, Gender ENUM('Male','Female','Other') NOT NULL,
  Street VARCHAR(100), City VARCHAR(50), State VARCHAR(50), Pincode CHAR(6));
CREATE TABLE Patient_Contact (Patient_ID INT NOT NULL, Contact_Number VARCHAR(15) NOT NULL,
  Contact_Type ENUM('Primary','Emergency','Other') NOT NULL DEFAULT 'Primary',
  PRIMARY KEY (Patient_ID, Contact_Number),
  CONSTRAINT fk_patient_contact_patient_id FOREIGN KEY (Patient_ID) REFERENCES Patient(Patient_ID)
    ON UPDATE CASCADE ON DELETE CASCADE);
CREATE TABLE Admission (Admission_ID INT AUTO_INCREMENT PRIMARY KEY, Patient_ID INT NOT NULL, Bed_ID INT NOT NULL,
  Admission_Date DATETIME NOT NULL, Discharge_Date DATETIME NULL, Admission_Reason VARCHAR(200),
  Admission_Status ENUM('Active','Discharged') NOT NULL DEFAULT 'Active',
  -- one Active admission per patient and per bed (generated columns + UNIQUE)
  Active_Patient_Key INT GENERATED ALWAYS AS (IF(Admission_Status='Active', Patient_ID, NULL)) STORED,
  Active_Bed_Key INT GENERATED ALWAYS AS (IF(Admission_Status='Active', Bed_ID, NULL)) STORED,
  CONSTRAINT uq_one_active_per_patient UNIQUE (Active_Patient_Key),
  CONSTRAINT uq_one_active_per_bed UNIQUE (Active_Bed_Key),
  CONSTRAINT chk_discharge_after_admission CHECK (Discharge_Date IS NULL OR Discharge_Date >= Admission_Date),
  CONSTRAINT chk_status_discharge CHECK ((Admission_Status='Active' AND Discharge_Date IS NULL)
    OR (Admission_Status='Discharged' AND Discharge_Date IS NOT NULL)),
  CONSTRAINT fk_admission_patient_id FOREIGN KEY (Patient_ID) REFERENCES Patient(Patient_ID)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_admission_bed_id FOREIGN KEY (Bed_ID) REFERENCES Bed(Bed_ID)
    ON UPDATE RESTRICT ON DELETE RESTRICT);

-- --- Tables (2/2) ---
CREATE TABLE Staff (Staff_ID INT AUTO_INCREMENT PRIMARY KEY, Department_ID INT NOT NULL,
  Staff_Name VARCHAR(100) NOT NULL,
  Staff_Role ENUM('Doctor','Nurse','Ward Boy','Technician','Admin') NOT NULL, Phone VARCHAR(15),
  CONSTRAINT fk_staff_department_id FOREIGN KEY (Department_ID) REFERENCES Department(Department_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT);
CREATE TABLE Staff_Patient (Staff_ID INT NOT NULL, Patient_ID INT NOT NULL, Assignment_Date DATE NOT NULL,
  Shift ENUM('Morning','Evening','Night') NOT NULL,
  Duty_Type ENUM('Primary Care','Consultation','Monitoring') NOT NULL,
  PRIMARY KEY (Staff_ID, Patient_ID, Assignment_Date),
  CONSTRAINT fk_staff_patient_staff_id FOREIGN KEY (Staff_ID) REFERENCES Staff(Staff_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_staff_patient_patient_id FOREIGN KEY (Patient_ID) REFERENCES Patient(Patient_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT);
CREATE TABLE Transfer (Transfer_ID INT AUTO_INCREMENT PRIMARY KEY, Admission_ID INT NOT NULL,
  From_Bed_ID INT NOT NULL, To_Bed_ID INT NOT NULL, Transfer_Date DATETIME NOT NULL, Transfer_Reason VARCHAR(200),
  CONSTRAINT chk_transfer_beds_differ CHECK (From_Bed_ID <> To_Bed_ID),
  CONSTRAINT fk_transfer_admission_id FOREIGN KEY (Admission_ID) REFERENCES Admission(Admission_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_transfer_from_bed_id FOREIGN KEY (From_Bed_ID) REFERENCES Bed(Bed_ID)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_transfer_to_bed_id FOREIGN KEY (To_Bed_ID) REFERENCES Bed(Bed_ID)
    ON UPDATE RESTRICT ON DELETE RESTRICT);
CREATE TABLE Store (Store_ID INT AUTO_INCREMENT PRIMARY KEY, Hospital_ID INT NOT NULL,
  Store_Name VARCHAR(80) NOT NULL, Store_Type ENUM('Pharmacy','Equipment','Linen','General') NOT NULL,
  CONSTRAINT fk_store_hospital_id FOREIGN KEY (Hospital_ID) REFERENCES Hospital(Hospital_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT);
CREATE TABLE Resource (Resource_ID INT AUTO_INCREMENT PRIMARY KEY, Store_ID INT NOT NULL,
  Resource_Name VARCHAR(100) NOT NULL, Resource_Type ENUM('Equipment','Consumable','Medicine') NOT NULL,
  Quantity_Available INT NOT NULL DEFAULT 0,
  Status ENUM('Available','Out of Stock','Under Repair') NOT NULL DEFAULT 'Available',
  CONSTRAINT chk_resource_stock CHECK (Quantity_Available >= 0),
  CONSTRAINT fk_resource_store_id FOREIGN KEY (Store_ID) REFERENCES Store(Store_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT);
CREATE TABLE Resource_Allocation (Allocation_ID INT AUTO_INCREMENT PRIMARY KEY, Resource_ID INT NOT NULL,
  Admission_ID INT NOT NULL, Allocation_Date DATE NOT NULL, Release_Date DATE NULL, Quantity INT NOT NULL,
  CONSTRAINT chk_alloc_quantity CHECK (Quantity > 0),
  CONSTRAINT chk_release_after_alloc CHECK (Release_Date IS NULL OR Release_Date >= Allocation_Date),
  CONSTRAINT fk_resource_allocation_resource_id FOREIGN KEY (Resource_ID) REFERENCES Resource(Resource_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_resource_allocation_admission_id FOREIGN KEY (Admission_ID) REFERENCES Admission(Admission_ID)
    ON UPDATE CASCADE ON DELETE RESTRICT);

-- --- Triggers ---
DELIMITER $$
-- 1. Bed must be Available when a new admission is created
CREATE TRIGGER trg_admission_bi BEFORE INSERT ON Admission FOR EACH ROW BEGIN
  IF (SELECT Bed_Status FROM Bed WHERE Bed_ID = NEW.Bed_ID) <> 'Available' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bed is not available for admission'; END IF; END$$
-- 2. Mark the bed Occupied after admission
CREATE TRIGGER trg_admission_ai AFTER INSERT ON Admission FOR EACH ROW BEGIN
  UPDATE Bed SET Bed_Status = 'Occupied' WHERE Bed_ID = NEW.Bed_ID; END$$
-- 3. Free the bed when the patient is discharged
CREATE TRIGGER trg_admission_au AFTER UPDATE ON Admission FOR EACH ROW BEGIN
  IF OLD.Admission_Status = 'Active' AND NEW.Admission_Status = 'Discharged' THEN
    UPDATE Bed SET Bed_Status = 'Available' WHERE Bed_ID = NEW.Bed_ID; END IF; END$$
-- 4. Validate a transfer
CREATE TRIGGER trg_transfer_bi BEFORE INSERT ON Transfer FOR EACH ROW BEGIN
  IF (SELECT Admission_Status FROM Admission WHERE Admission_ID = NEW.Admission_ID) <> 'Active' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only active admissions can be transferred'; END IF;
  IF (SELECT Bed_ID FROM Admission WHERE Admission_ID = NEW.Admission_ID) <> NEW.From_Bed_ID THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Source bed must be the current bed of the admission'; END IF;
  IF (SELECT Bed_Status FROM Bed WHERE Bed_ID = NEW.To_Bed_ID) <> 'Available' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Destination bed is not available'; END IF; END$$
-- 5. Move the patient and swap bed statuses
CREATE TRIGGER trg_transfer_ai AFTER INSERT ON Transfer FOR EACH ROW BEGIN
  UPDATE Bed SET Bed_Status = 'Available' WHERE Bed_ID = NEW.From_Bed_ID;
  UPDATE Bed SET Bed_Status = 'Occupied'  WHERE Bed_ID = NEW.To_Bed_ID;
  UPDATE Admission SET Bed_ID = NEW.To_Bed_ID WHERE Admission_ID = NEW.Admission_ID; END$$
-- 6. Allocation cannot exceed stock
CREATE TRIGGER trg_alloc_bi BEFORE INSERT ON Resource_Allocation FOR EACH ROW BEGIN
  IF NEW.Quantity > (SELECT Quantity_Available FROM Resource WHERE Resource_ID = NEW.Resource_ID) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Requested quantity exceeds available stock'; END IF; END$$
-- 7. Reduce stock after allocation
CREATE TRIGGER trg_alloc_ai AFTER INSERT ON Resource_Allocation FOR EACH ROW BEGIN
  UPDATE Resource SET Quantity_Available = Quantity_Available - NEW.Quantity,
    Status = IF(Quantity_Available - NEW.Quantity = 0, 'Out of Stock', Status)
  WHERE Resource_ID = NEW.Resource_ID; END$$
-- 8. Restore stock when a resource is released
CREATE TRIGGER trg_alloc_au AFTER UPDATE ON Resource_Allocation FOR EACH ROW BEGIN
  IF OLD.Release_Date IS NULL AND NEW.Release_Date IS NOT NULL THEN
    UPDATE Resource SET Quantity_Available = Quantity_Available + NEW.Quantity,
      Status = IF(Status = 'Out of Stock', 'Available', Status)
    WHERE Resource_ID = NEW.Resource_ID; END IF; END$$
DELIMITER ;

-- --- Views ---
CREATE VIEW vw_patient_age AS
  SELECT Patient_ID, CONCAT(First_Name,' ',IFNULL(Last_Name,'')) AS Patient_Name, Date_of_Birth,
         TIMESTAMPDIFF(YEAR, Date_of_Birth, CURDATE()) AS Age FROM Patient;
CREATE VIEW vw_bed_availability AS
  SELECT h.Hospital_Name, d.Department_Name, w.Ward_Name, w.Ward_Type, COUNT(b.Bed_ID) AS Total_Beds,
         SUM(b.Bed_Status='Available') AS Available_Beds, SUM(b.Bed_Status='Occupied') AS Occupied_Beds,
         SUM(b.Bed_Status='Maintenance') AS Beds_Under_Maintenance
  FROM Ward w JOIN Department d ON d.Department_ID = w.Department_ID
       JOIN Hospital h ON h.Hospital_ID = d.Hospital_ID LEFT JOIN Bed b ON b.Ward_ID = w.Ward_ID
  GROUP BY w.Ward_ID, h.Hospital_Name, d.Department_Name, w.Ward_Name, w.Ward_Type;
CREATE VIEW vw_unattended_patients AS
  SELECT p.Patient_ID, CONCAT(p.First_Name,' ',IFNULL(p.Last_Name,'')) AS Patient_Name, a.Admission_ID
  FROM Admission a JOIN Patient p ON p.Patient_ID = a.Patient_ID
  WHERE a.Admission_Status = 'Active'
    AND NOT EXISTS (SELECT 1 FROM Staff_Patient sp WHERE sp.Patient_ID = a.Patient_ID);

-- --- Sample data and test run ---
INSERT INTO Hospital (Hospital_Name,Street,City,State,Pincode,Phone) VALUES ('City General Hospital','12 Mall Road','Ludhiana','Punjab','141001','0161-2000000');
INSERT INTO Department (Hospital_ID,Department_Name,Floor_No) VALUES (1,'General Medicine',1),(1,'Orthopaedics',2);
INSERT INTO Ward (Department_ID,Ward_Name,Ward_Type,Capacity) VALUES (1,'Ward A','General',3),(2,'Ward B','Semi-Private',2);
-- (Bed, Patient, Staff, Store, Resource rows follow the same pattern)
INSERT INTO Admission (Patient_ID,Bed_ID,Admission_Date,Admission_Reason) VALUES (1,1,'2026-10-10 09:00:00','Fever and weakness');
INSERT INTO Transfer (Admission_ID,From_Bed_ID,To_Bed_ID,Transfer_Date,Transfer_Reason)
  VALUES (1,1,2,'2026-10-12 10:00:00','Moved closer to nursing station');            -- transfer bed 1 -> bed 2
UPDATE Resource_Allocation SET Release_Date='2026-10-13' WHERE Allocation_ID=2;       -- release oxygen cylinder
UPDATE Admission SET Admission_Status='Discharged', Discharge_Date='2026-10-14 11:00:00' WHERE Admission_ID=1;
SELECT * FROM vw_bed_availability;  SELECT * FROM vw_patient_age;  SELECT * FROM vw_unattended_patients;


-- ======================================================================
-- PHASE 3 - Normalization and table implementation (database HospitalBedNormDB)
-- ======================================================================

-- 9. SQL CREATE TABLE Statements
CREATE DATABASE HospitalBedNormDB;
USE HospitalBedNormDB;
CREATE TABLE Hospital (
  Hospital_ID    INT AUTO_INCREMENT PRIMARY KEY,
  Hospital_Name  VARCHAR(100) NOT NULL,
  Street         VARCHAR(100),
  City           VARCHAR(50),
  State          VARCHAR(50),
  Pincode        CHAR(6),
  Phone          VARCHAR(15)
);
CREATE TABLE Department (
  Department_ID    INT AUTO_INCREMENT PRIMARY KEY,
  Hospital_ID      INT NOT NULL,
  Department_Name  VARCHAR(80) NOT NULL,
  Floor_No         TINYINT,
  CONSTRAINT uq_department_name UNIQUE (Hospital_ID, Department_Name),
  CONSTRAINT fk_department_hospital_id FOREIGN KEY (Hospital_ID)
    REFERENCES Hospital(Hospital_ID) ON UPDATE CASCADE ON DELETE RESTRICT
);
CREATE TABLE Ward (
  Ward_ID        INT AUTO_INCREMENT PRIMARY KEY,
  Department_ID  INT NOT NULL,
  Ward_Name      VARCHAR(60) NOT NULL,
  Ward_Type      ENUM('General','Semi-Private','Private','ICU','Emergency','Maternity') NOT NULL,
  Capacity       INT NOT NULL,
  CONSTRAINT chk_ward_capacity CHECK (Capacity > 0),
  CONSTRAINT uq_ward_name UNIQUE (Department_ID, Ward_Name),
  CONSTRAINT fk_ward_department_id FOREIGN KEY (Department_ID)
    REFERENCES Department(Department_ID) ON UPDATE CASCADE ON DELETE RESTRICT
);
CREATE TABLE Bed (
  Bed_ID      INT AUTO_INCREMENT PRIMARY KEY,
  Ward_ID     INT NOT NULL,
  Bed_Number  VARCHAR(10) NOT NULL,
  Bed_Type    ENUM('Standard','ICU','Electric','Paediatric') NOT NULL,
  Bed_Status  ENUM('Available','Occupied','Maintenance') NOT NULL DEFAULT 'Available',
  CONSTRAINT uq_bed_number UNIQUE (Ward_ID, Bed_Number),
  CONSTRAINT fk_bed_ward_id FOREIGN KEY (Ward_ID)
    REFERENCES Ward(Ward_ID) ON UPDATE CASCADE ON DELETE RESTRICT
);
CREATE TABLE Patient (
  Patient_ID     INT AUTO_INCREMENT PRIMARY KEY,
  First_Name     VARCHAR(50) NOT NULL,
  Last_Name      VARCHAR(50),
  Date_of_Birth  DATE NOT NULL,
  Gender         ENUM('Male','Female','Other') NOT NULL,
  Street         VARCHAR(100),
  City           VARCHAR(50),
  State          VARCHAR(50),
  Pincode        CHAR(6)
);
CREATE TABLE Patient_Contact (
  Patient_ID      INT NOT NULL,
  Contact_Number  VARCHAR(15) NOT NULL,
  Contact_Type    ENUM('Primary','Emergency','Other') NOT NULL DEFAULT 'Primary',
  PRIMARY KEY (Patient_ID, Contact_Number),
  CONSTRAINT fk_patient_contact_patient_id FOREIGN KEY (Patient_ID)
    REFERENCES Patient(Patient_ID) ON UPDATE CASCADE ON DELETE CASCADE
);
CREATE TABLE Admission (
  Admission_ID      INT AUTO_INCREMENT PRIMARY KEY,
  Patient_ID        INT NOT NULL,
  Bed_ID            INT NOT NULL,
  Admission_Date    DATETIME NOT NULL,
  Discharge_Date    DATETIME NULL,
  Admission_Reason  VARCHAR(200),
  Admission_Status  ENUM('Active','Discharged') NOT NULL DEFAULT 'Active',
  -- helper columns generated by MySQL: allow only one Active admission per patient and per bed
  Active_Patient_Key INT GENERATED ALWAYS AS (IF(Admission_Status='Active', Patient_ID, NULL)) STORED,
  Active_Bed_Key     INT GENERATED ALWAYS AS (IF(Admission_Status='Active', Bed_ID, NULL)) STORED,
  CONSTRAINT uq_one_active_per_patient UNIQUE (Active_Patient_Key),
  CONSTRAINT uq_one_active_per_bed UNIQUE (Active_Bed_Key),
  CONSTRAINT chk_discharge_after_admission
    CHECK (Discharge_Date IS NULL OR Discharge_Date >= Admission_Date),
  CONSTRAINT chk_status_discharge
    CHECK ((Admission_Status='Active' AND Discharge_Date IS NULL)
        OR (Admission_Status='Discharged' AND Discharge_Date IS NOT NULL)),
  CONSTRAINT fk_admission_patient_id FOREIGN KEY (Patient_ID)
    REFERENCES Patient(Patient_ID) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_admission_bed_id FOREIGN KEY (Bed_ID)
    REFERENCES Bed(Bed_ID) ON UPDATE RESTRICT ON DELETE RESTRICT
);
CREATE TABLE Staff (
  Staff_ID        INT AUTO_INCREMENT PRIMARY KEY,
  Department_ID   INT NOT NULL,
  Staff_Name      VARCHAR(100) NOT NULL,
  Staff_Role      ENUM('Doctor','Nurse','Ward Boy','Technician','Admin') NOT NULL,
  Phone           VARCHAR(15),
  CONSTRAINT fk_staff_department_id FOREIGN KEY (Department_ID)
    REFERENCES Department(Department_ID) ON UPDATE CASCADE ON DELETE RESTRICT
);
CREATE TABLE Staff_Patient (
  Staff_ID         INT NOT NULL,
  Patient_ID       INT NOT NULL,
  Assignment_Date  DATE NOT NULL,
  Shift            ENUM('Morning','Evening','Night') NOT NULL,
  Duty_Type        ENUM('Primary Care','Consultation','Monitoring') NOT NULL,
  PRIMARY KEY (Staff_ID, Patient_ID, Assignment_Date),
  CONSTRAINT fk_staff_patient_staff_id FOREIGN KEY (Staff_ID)
    REFERENCES Staff(Staff_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_staff_patient_patient_id FOREIGN KEY (Patient_ID)
    REFERENCES Patient(Patient_ID) ON UPDATE CASCADE ON DELETE RESTRICT
);
CREATE TABLE Transfer (
  Transfer_ID      INT AUTO_INCREMENT PRIMARY KEY,
  Admission_ID     INT NOT NULL,
  From_Bed_ID      INT NOT NULL,
  To_Bed_ID        INT NOT NULL,
  Transfer_Date    DATETIME NOT NULL,
  Transfer_Reason  VARCHAR(200),
  CONSTRAINT chk_transfer_beds_differ CHECK (From_Bed_ID <> To_Bed_ID),
  CONSTRAINT fk_transfer_admission_id FOREIGN KEY (Admission_ID)
    REFERENCES Admission(Admission_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_transfer_from_bed_id FOREIGN KEY (From_Bed_ID)
    REFERENCES Bed(Bed_ID) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_transfer_to_bed_id FOREIGN KEY (To_Bed_ID)
    REFERENCES Bed(Bed_ID) ON UPDATE RESTRICT ON DELETE RESTRICT
);
CREATE TABLE Store (
  Store_ID     INT AUTO_INCREMENT PRIMARY KEY,
  Hospital_ID  INT NOT NULL,
  Store_Name   VARCHAR(80) NOT NULL,
  Store_Type   ENUM('Pharmacy','Equipment','Linen','General') NOT NULL,
  CONSTRAINT fk_store_hospital_id FOREIGN KEY (Hospital_ID)
    REFERENCES Hospital(Hospital_ID) ON UPDATE CASCADE ON DELETE RESTRICT
);
CREATE TABLE Resource (
  Resource_ID         INT AUTO_INCREMENT PRIMARY KEY,
  Store_ID            INT NOT NULL,
  Resource_Name       VARCHAR(100) NOT NULL,
  Resource_Type       ENUM('Equipment','Consumable','Medicine') NOT NULL,
  Quantity_Available  INT NOT NULL DEFAULT 0,
  Status              ENUM('Available','Out of Stock','Under Repair') NOT NULL DEFAULT 'Available',
  CONSTRAINT chk_resource_stock CHECK (Quantity_Available >= 0),
  CONSTRAINT fk_resource_store_id FOREIGN KEY (Store_ID)
    REFERENCES Store(Store_ID) ON UPDATE CASCADE ON DELETE RESTRICT
);
CREATE TABLE Resource_Allocation (
  Allocation_ID    INT AUTO_INCREMENT PRIMARY KEY,
  Resource_ID      INT NOT NULL,
  Admission_ID     INT NOT NULL,
  Allocation_Date  DATE NOT NULL,
  Release_Date     DATE NULL,
  Quantity         INT NOT NULL,
  CONSTRAINT chk_alloc_quantity CHECK (Quantity > 0),
  CONSTRAINT chk_release_after_alloc CHECK (Release_Date IS NULL OR Release_Date >= Allocation_Date),
  CONSTRAINT fk_resource_allocation_resource_id FOREIGN KEY (Resource_ID)
    REFERENCES Resource(Resource_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_resource_allocation_admission_id FOREIGN KEY (Admission_ID)
    REFERENCES Admission(Admission_ID) ON UPDATE CASCADE ON DELETE RESTRICT
);
-- Age is a derived attribute, so it is calculated in a view and not stored
CREATE VIEW vw_patient_age AS
  SELECT Patient_ID, CONCAT(First_Name,' ',IFNULL(Last_Name,'')) AS Patient_Name,
         Date_of_Birth, TIMESTAMPDIFF(YEAR, Date_of_Birth, CURDATE()) AS Age
  FROM Patient;

-- 10. SQL INSERT Statements with Sample Records
INSERT INTO Hospital (Hospital_Name, Street, City, State, Pincode, Phone)
VALUES ('City General Hospital', '12 Mall Road', 'Ludhiana', 'Punjab', '141001', '0161-2000000');
INSERT INTO Department (Hospital_ID, Department_Name, Floor_No)
VALUES (1, 'General Medicine', 1), (1, 'Orthopaedics', 2);
INSERT INTO Ward (Department_ID, Ward_Name, Ward_Type, Capacity)
VALUES (1, 'Ward A', 'General', 3), (2, 'Ward B', 'Semi-Private', 2);
INSERT INTO Bed (Ward_ID, Bed_Number, Bed_Type, Bed_Status)
VALUES (1, 'A-01', 'Standard', 'Available'),
       (1, 'A-02', 'Standard', 'Occupied'),
       (1, 'A-03', 'Electric', 'Occupied'),
       (2, 'B-01', 'Standard', 'Occupied'),
       (2, 'B-02', 'Electric', 'Maintenance');
INSERT INTO Patient (First_Name, Last_Name, Date_of_Birth, Gender, Street, City, State, Pincode)
VALUES ('Aman',   'Verma',  '1985-03-14', 'Male',   '45 Model Town', 'Ludhiana', 'Punjab', '141002'),
       ('Simran', 'Kaur',   '1992-07-21', 'Female', '8 Civil Lines', 'Ludhiana', 'Punjab', '141001'),
       ('Rahul',  'Sharma', '1978-12-02', 'Male',   '23 Sarabha Nagar', 'Ludhiana', 'Punjab', '141003');
INSERT INTO Patient_Contact (Patient_ID, Contact_Number, Contact_Type)
VALUES (1, '9876500001', 'Primary'),
       (1, '9811100002', 'Emergency'),
       (2, '9876500003', 'Primary'),
       (3, '9876500004', 'Primary'),
       (3, '9876500005', 'Emergency');
-- Admission_Status is left out of the Active rows: the DEFAULT value 'Active' is used
INSERT INTO Admission (Patient_ID, Bed_ID, Admission_Date, Discharge_Date, Admission_Reason, Admission_Status)
VALUES (1, 1, '2026-08-05 10:00:00', '2026-08-08 12:00:00', 'Viral fever', 'Discharged');
INSERT INTO Admission (Patient_ID, Bed_ID, Admission_Date, Admission_Reason)
VALUES (1, 2, '2026-10-10 09:00:00', 'Fever and weakness'),
       (2, 3, '2026-10-11 14:30:00', 'Chest infection'),
       (3, 4, '2026-10-11 18:00:00', 'Knee fracture');
INSERT INTO Staff (Department_ID, Staff_Name, Staff_Role, Phone)
VALUES (1, 'Dr. Harpreet Gill', 'Doctor', '9815000001'),
       (1, 'Jasleen Kaur',      'Nurse',  '9815000002'),
       (2, 'Dr. Amrit Bedi',    'Doctor', '9815000003');
INSERT INTO Staff_Patient (Staff_ID, Patient_ID, Assignment_Date, Shift, Duty_Type)
VALUES (1, 1, '2026-10-10', 'Morning', 'Primary Care'),
       (2, 1, '2026-10-10', 'Night',   'Monitoring'),
       (1, 2, '2026-10-11', 'Morning', 'Primary Care'),
       (3, 3, '2026-10-11', 'Evening', 'Consultation');
INSERT INTO Transfer (Admission_ID, From_Bed_ID, To_Bed_ID, Transfer_Date, Transfer_Reason)
VALUES (2, 1, 2, '2026-10-12 10:00:00', 'Moved closer to nursing station');
INSERT INTO Store (Hospital_ID, Store_Name, Store_Type)
VALUES (1, 'Main Pharmacy', 'Pharmacy'),
       (1, 'Equipment Store', 'Equipment');
INSERT INTO Resource (Store_ID, Resource_Name, Resource_Type, Quantity_Available, Status)
VALUES (2, 'Oxygen Cylinder', 'Equipment',  8,  'Available'),
       (1, 'Saline Bottle',   'Consumable', 46, 'Available'),
       (1, 'Paracetamol 500mg', 'Medicine', 90, 'Available');
INSERT INTO Resource_Allocation (Resource_ID, Admission_ID, Allocation_Date, Release_Date, Quantity)
VALUES (1, 2, '2026-10-10', '2026-10-13', 1),
       (2, 2, '2026-10-10', NULL, 4),
       (1, 3, '2026-10-11', NULL, 1),
       (3, 4, '2026-10-11', NULL, 10);

-- Query 1: List the tables
SHOW TABLES;

-- Query 2: Row count of every table
SELECT 'Hospital' AS Table_Name, COUNT(*) AS Total_Rows FROM Hospital
UNION ALL SELECT 'Department', COUNT(*) FROM Department
UNION ALL SELECT 'Ward', COUNT(*) FROM Ward
UNION ALL SELECT 'Bed', COUNT(*) FROM Bed
UNION ALL SELECT 'Patient', COUNT(*) FROM Patient
UNION ALL SELECT 'Patient_Contact', COUNT(*) FROM Patient_Contact
UNION ALL SELECT 'Admission', COUNT(*) FROM Admission
UNION ALL SELECT 'Staff', COUNT(*) FROM Staff
UNION ALL SELECT 'Staff_Patient', COUNT(*) FROM Staff_Patient
UNION ALL SELECT 'Transfer', COUNT(*) FROM Transfer
UNION ALL SELECT 'Store', COUNT(*) FROM Store
UNION ALL SELECT 'Resource', COUNT(*) FROM Resource
UNION ALL SELECT 'Resource_Allocation', COUNT(*) FROM Resource_Allocation;

-- Query 3: Structure of a table
DESCRIBE Bed;

-- Query 4: Primary key: duplicate value (expected to fail - constraint demo)
-- INSERT INTO Hospital (Hospital_ID, Hospital_Name) VALUES (1, 'Duplicate Hospital');

-- Query 5: Foreign key: child row without parent (expected to fail - constraint demo)
-- INSERT INTO Department (Hospital_ID, Department_Name, Floor_No) VALUES (99, 'Cardiology', 3);

-- Query 6: Foreign key: delete of a parent that is used (expected to fail - constraint demo)
-- DELETE FROM Hospital WHERE Hospital_ID = 1;

-- Query 7: CHECK: ward capacity must be above zero (expected to fail - constraint demo)
-- INSERT INTO Ward (Department_ID, Ward_Name, Ward_Type, Capacity) VALUES (1, 'Ward C', 'General', 0);

-- Query 8: UNIQUE: bed label repeated in the same ward (expected to fail - constraint demo)
-- INSERT INTO Bed (Ward_ID, Bed_Number, Bed_Type) VALUES (1, 'A-01', 'Standard');

-- Query 9: UNIQUE: second Active admission of a patient (expected to fail - constraint demo)
-- INSERT INTO Admission (Patient_ID, Bed_ID, Admission_Date, Admission_Reason)
-- VALUES (1, 5, '2026-11-01 08:00:00', 'Second active admission');

-- Query 10: CHECK: status and discharge date must agree (expected to fail - constraint demo)
-- INSERT INTO Admission (Patient_ID, Bed_ID, Admission_Date, Discharge_Date, Admission_Reason, Admission_Status)
-- VALUES (2, 1, '2026-11-01 08:00:00', NULL, 'Wrong status', 'Discharged');

-- Query 11: NOT NULL: required column missing (expected to fail - constraint demo)
-- INSERT INTO Patient (Last_Name, Date_of_Birth, Gender) VALUES ('Singh', '1990-01-01', 'Male');

-- Query 12: DEFAULT value
SELECT Bed_ID, Bed_Number, Bed_Status FROM Bed WHERE Bed_Number = 'A-01';

-- Query 13: Bed availability of every ward (4 tables)
SELECT h.Hospital_Name, d.Department_Name, w.Ward_Name, w.Capacity,
       COUNT(b.Bed_ID) AS Total_Beds,
       SUM(b.Bed_Status = 'Available')   AS Available_Beds,
       SUM(b.Bed_Status = 'Occupied')    AS Occupied_Beds,
       SUM(b.Bed_Status = 'Maintenance') AS Under_Maintenance
FROM Hospital h
JOIN Department d ON d.Hospital_ID = h.Hospital_ID
JOIN Ward w       ON w.Department_ID = d.Department_ID
JOIN Bed b        ON b.Ward_ID = w.Ward_ID
GROUP BY w.Ward_ID, h.Hospital_Name, d.Department_Name, w.Ward_Name, w.Capacity;

-- Query 14: Current patients with their bed, ward, department and hospital (6 tables)
SELECT a.Admission_ID, CONCAT(p.First_Name,' ',p.Last_Name) AS Patient_Name,
       h.Hospital_Name, d.Department_Name, w.Ward_Name, b.Bed_Number, a.Admission_Date
FROM Admission a
JOIN Patient p    ON p.Patient_ID = a.Patient_ID
JOIN Bed b        ON b.Bed_ID = a.Bed_ID
JOIN Ward w       ON w.Ward_ID = b.Ward_ID
JOIN Department d ON d.Department_ID = w.Department_ID
JOIN Hospital h   ON h.Hospital_ID = d.Hospital_ID
WHERE a.Admission_Status = 'Active'
ORDER BY a.Admission_ID;

-- Query 15: Transfer history (Bed joined twice)
SELECT t.Transfer_ID, CONCAT(p.First_Name,' ',p.Last_Name) AS Patient_Name,
       fb.Bed_Number AS From_Bed, tb.Bed_Number AS To_Bed,
       t.Transfer_Date, t.Transfer_Reason
FROM Transfer t
JOIN Admission a ON a.Admission_ID = t.Admission_ID
JOIN Patient p   ON p.Patient_ID = a.Patient_ID
JOIN Bed fb      ON fb.Bed_ID = t.From_Bed_ID
JOIN Bed tb      ON tb.Bed_ID = t.To_Bed_ID;

-- Query 16: Staff attending each patient
SELECT CONCAT(p.First_Name,' ',p.Last_Name) AS Patient_Name, s.Staff_Name, s.Staff_Role,
       d.Department_Name, sp.Assignment_Date, sp.Shift, sp.Duty_Type
FROM Staff_Patient sp
JOIN Staff s      ON s.Staff_ID = sp.Staff_ID
JOIN Patient p    ON p.Patient_ID = sp.Patient_ID
JOIN Department d ON d.Department_ID = s.Department_ID
ORDER BY sp.Patient_ID, sp.Staff_ID;

-- Query 17: Resources allocated to each admission
SELECT a.Admission_ID, CONCAT(p.First_Name,' ',p.Last_Name) AS Patient_Name,
       r.Resource_Name, st.Store_Name, ra.Quantity, ra.Allocation_Date, ra.Release_Date
FROM Resource_Allocation ra
JOIN Resource r   ON r.Resource_ID = ra.Resource_ID
JOIN Store st     ON st.Store_ID = r.Store_ID
JOIN Admission a  ON a.Admission_ID = ra.Admission_ID
JOIN Patient p    ON p.Patient_ID = a.Patient_ID
ORDER BY ra.Allocation_ID;

-- Query 18: Contact numbers of every patient (LEFT JOIN)
SELECT p.Patient_ID, CONCAT(p.First_Name,' ',p.Last_Name) AS Patient_Name,
       COUNT(pc.Contact_Number) AS Numbers_Stored,
       GROUP_CONCAT(pc.Contact_Number ORDER BY pc.Contact_Number SEPARATOR ', ') AS Contact_Numbers
FROM Patient p
LEFT JOIN Patient_Contact pc ON pc.Patient_ID = p.Patient_ID
GROUP BY p.Patient_ID, p.First_Name, p.Last_Name;

-- Query 19: Derived attribute Age through the view
SELECT Patient_ID, Patient_Name, Date_of_Birth, Age FROM vw_patient_age;

-- Query 20: Admission side: rows before and after joining six tables
SELECT (SELECT COUNT(*) FROM Admission) AS Admission_Rows,
       COUNT(*) AS Rows_After_Joining_Six_Tables
FROM Admission a
JOIN Patient p    ON p.Patient_ID = a.Patient_ID
JOIN Bed b        ON b.Bed_ID = a.Bed_ID
JOIN Ward w       ON w.Ward_ID = b.Ward_ID
JOIN Department d ON d.Department_ID = w.Department_ID
JOIN Hospital h   ON h.Hospital_ID = d.Hospital_ID;

-- Query 21: Resource side: rows before and after joining three tables
SELECT (SELECT COUNT(*) FROM Resource_Allocation) AS Allocation_Rows,
       COUNT(*) AS Rows_After_Joining_Three_Tables
FROM Resource_Allocation ra
JOIN Resource r ON r.Resource_ID = ra.Resource_ID
JOIN Store st   ON st.Store_ID = r.Store_ID;

-- Query 22: Rebuilding the 1NF register for one admission
SELECT a.Admission_ID, a.Patient_ID, pc.Contact_Number, sp.Staff_ID, sp.Assignment_Date,
       t.Transfer_ID, ra.Allocation_ID
FROM Admission a
JOIN Patient_Contact pc     ON pc.Patient_ID = a.Patient_ID
JOIN Staff_Patient sp       ON sp.Patient_ID = a.Patient_ID
JOIN Transfer t             ON t.Admission_ID = a.Admission_ID
JOIN Resource_Allocation ra ON ra.Admission_ID = a.Admission_ID
WHERE a.Admission_ID = 2
ORDER BY pc.Contact_Number, sp.Staff_ID, ra.Allocation_ID;


-- ======================================================================
-- PHASE 4 - MySQL programs (cursors, procedures, functions, triggers)
-- ======================================================================

USE HospitalBedNormDB;

-- ------------------------------------------------------------------
-- SUPPORTING TABLES (written to by the programs)
-- ------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS Ward_Occupancy_Report (
  Report_ID      INT AUTO_INCREMENT PRIMARY KEY,
  Report_Time    DATETIME NOT NULL,
  Ward_ID        INT NOT NULL,
  Ward_Name      VARCHAR(60) NOT NULL,
  Department_Name VARCHAR(80) NOT NULL,
  Total_Beds     INT NOT NULL,
  Occupied_Beds  INT NOT NULL,
  Available_Beds INT NOT NULL,
  Maintenance_Beds INT NOT NULL,
  Occupancy_Pct  DECIMAL(5,2) NOT NULL,
  Alert_Level    ENUM('Normal','High','Critical') NOT NULL,
  CONSTRAINT fk_wor_ward FOREIGN KEY (Ward_ID) REFERENCES Ward(Ward_ID)
);

CREATE TABLE IF NOT EXISTS Stock_Alert (
  Alert_ID      INT AUTO_INCREMENT PRIMARY KEY,
  Resource_ID   INT NOT NULL,
  Resource_Name VARCHAR(100) NOT NULL,
  Store_Name    VARCHAR(80) NOT NULL,
  Quantity_Left INT NOT NULL,
  Alert_Level   ENUM('LOW','OUT_OF_STOCK') NOT NULL,
  Alert_Time    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  Is_Resolved   TINYINT(1) NOT NULL DEFAULT 0,
  CONSTRAINT fk_sa_resource FOREIGN KEY (Resource_ID) REFERENCES Resource(Resource_ID)
);

CREATE TABLE IF NOT EXISTS Admission_Audit (
  Audit_ID     INT AUTO_INCREMENT PRIMARY KEY,
  Admission_ID INT NOT NULL,
  Patient_ID   INT NOT NULL,
  Bed_ID       INT NOT NULL,
  Old_Status   VARCHAR(20) NOT NULL,
  New_Status   VARCHAR(20) NOT NULL,
  Changed_By   VARCHAR(100) NOT NULL,
  Changed_At   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

DELIMITER $$

-- ==================================================================
-- FUNCTION 1 : fn_length_of_stay
-- ==================================================================
DROP FUNCTION IF EXISTS fn_length_of_stay$$
CREATE FUNCTION fn_length_of_stay(p_admission_id INT)
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_admit DATETIME;
  DECLARE v_discharge DATETIME;
  DECLARE v_found BOOLEAN DEFAULT TRUE;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = FALSE;

  SELECT Admission_Date, Discharge_Date
    INTO v_admit, v_discharge
    FROM Admission
   WHERE Admission_ID = p_admission_id;

  IF NOT v_found THEN
    RETURN -1;                       -- admission does not exist
  END IF;

  -- active admissions are counted up to the current moment;
  -- a stay is billed for at least one day
  RETURN GREATEST(1, DATEDIFF(COALESCE(v_discharge, NOW()), v_admit));
END$$

-- ==================================================================
-- FUNCTION 2 : fn_ward_occupancy_pct
-- ==================================================================
DROP FUNCTION IF EXISTS fn_ward_occupancy_pct$$
CREATE FUNCTION fn_ward_occupancy_pct(p_ward_id INT)
RETURNS DECIMAL(5,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_total INT DEFAULT 0;
  DECLARE v_occupied INT DEFAULT 0;

  IF p_ward_id IS NULL OR NOT EXISTS (SELECT 1 FROM Ward WHERE Ward_ID = p_ward_id) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'fn_ward_occupancy_pct: Ward_ID does not exist';
  END IF;

  SELECT COUNT(*), COALESCE(SUM(Bed_Status = 'Occupied'), 0)
    INTO v_total, v_occupied
    FROM Bed
   WHERE Ward_ID = p_ward_id;

  IF v_total = 0 THEN                -- ward without beds: avoid divide by zero
    RETURN 0.00;
  END IF;

  RETURN ROUND(v_occupied * 100 / v_total, 2);
END$$

-- ==================================================================
-- TRIGGER 1 : trg_admission_before_insert
-- ==================================================================
DROP TRIGGER IF EXISTS trg_admission_before_insert$$
CREATE TRIGGER trg_admission_before_insert
BEFORE INSERT ON Admission
FOR EACH ROW
BEGIN
  DECLARE v_bed_status VARCHAR(20);

  IF NEW.Admission_Status = 'Active' THEN

    IF NEW.Admission_Date > NOW() THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Admission date cannot be in the future';
    END IF;

    IF EXISTS (SELECT 1 FROM Admission
                WHERE Patient_ID = NEW.Patient_ID AND Admission_Status = 'Active') THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Patient already has an Active admission';
    END IF;

    SELECT Bed_Status INTO v_bed_status FROM Bed WHERE Bed_ID = NEW.Bed_ID;

    IF v_bed_status IS NULL THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bed does not exist';
    ELSEIF v_bed_status <> 'Available' THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Bed is not Available (it is Occupied or under Maintenance)';
    END IF;

    -- all checks passed: reserve the bed automatically
    UPDATE Bed SET Bed_Status = 'Occupied' WHERE Bed_ID = NEW.Bed_ID;
  END IF;
END$$

-- ==================================================================
-- TRIGGER 2 : trg_admission_after_update
-- ==================================================================
DROP TRIGGER IF EXISTS trg_admission_after_update$$
CREATE TRIGGER trg_admission_after_update
AFTER UPDATE ON Admission
FOR EACH ROW
BEGIN
  IF OLD.Admission_Status = 'Discharged' AND NEW.Admission_Status = 'Active' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'A discharged admission cannot be re-activated; create a new admission';
  END IF;

  IF OLD.Admission_Status = 'Active' AND NEW.Admission_Status = 'Discharged' THEN
    -- release the bed
    UPDATE Bed SET Bed_Status = 'Available' WHERE Bed_ID = NEW.Bed_ID;

    -- audit record built from OLD and NEW values
    INSERT INTO Admission_Audit
           (Admission_ID, Patient_ID, Bed_ID, Old_Status, New_Status, Changed_By)
    VALUES (NEW.Admission_ID, NEW.Patient_ID, NEW.Bed_ID,
            OLD.Admission_Status, NEW.Admission_Status, CURRENT_USER());
  END IF;
END$$

-- ==================================================================
-- PROCEDURE 1 : sp_allot_bed
-- ==================================================================
DROP PROCEDURE IF EXISTS sp_allot_bed$$
CREATE PROCEDURE sp_allot_bed(
  IN  p_patient_id   INT,
  IN  p_ward_id      INT,
  IN  p_reason       VARCHAR(200),
  OUT p_admission_id INT,
  OUT p_bed_number   VARCHAR(10),
  OUT p_message      VARCHAR(255))
BEGIN
  DECLARE v_bed_id INT DEFAULT NULL;
  DECLARE v_state  CHAR(5) DEFAULT '00000';
  DECLARE v_msg    VARCHAR(200) DEFAULT '';

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_bed_id = NULL;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
    ROLLBACK;
    SET p_admission_id = NULL;
    SET p_bed_number   = NULL;
    SET p_message      = CONCAT('FAILED [', v_state, ']: ', v_msg);
  END;

  SET p_admission_id = NULL;
  SET p_bed_number   = NULL;

  IF NOT EXISTS (SELECT 1 FROM Patient WHERE Patient_ID = p_patient_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient does not exist';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM Ward WHERE Ward_ID = p_ward_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ward does not exist';
  END IF;

  IF EXISTS (SELECT 1 FROM Admission
              WHERE Patient_ID = p_patient_id AND Admission_Status = 'Active') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Patient already has an Active admission';
  END IF;

  START TRANSACTION;

  -- pick the first free bed of the ward and lock it
  SELECT Bed_ID, Bed_Number
    INTO v_bed_id, p_bed_number
    FROM Bed
   WHERE Ward_ID = p_ward_id AND Bed_Status = 'Available'
   ORDER BY Bed_Number
   LIMIT 1
   FOR UPDATE;

  IF v_bed_id IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No Available bed in the selected ward';
  END IF;

  -- trigger trg_admission_before_insert marks the bed Occupied
  INSERT INTO Admission (Patient_ID, Bed_ID, Admission_Date, Admission_Reason)
  VALUES (p_patient_id, v_bed_id, NOW(), p_reason);

  SET p_admission_id = LAST_INSERT_ID();
  COMMIT;

  SET p_message = CONCAT('SUCCESS: Admission ', p_admission_id,
                         ' created, bed ', p_bed_number, ' allotted');
END$$

-- ==================================================================
-- PROCEDURE 2 : sp_discharge_patient
-- ==================================================================
DROP PROCEDURE IF EXISTS sp_discharge_patient$$
CREATE PROCEDURE sp_discharge_patient(
  IN  p_admission_id INT,
  OUT p_days_stayed  INT,
  OUT p_message      VARCHAR(255))
BEGIN
  DECLARE v_status     VARCHAR(20) DEFAULT NULL;
  DECLARE v_equipment  INT DEFAULT 0;
  DECLARE v_released   INT DEFAULT 0;
  DECLARE v_state      CHAR(5) DEFAULT '00000';
  DECLARE v_msg        VARCHAR(200) DEFAULT '';

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_status = NULL;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
    ROLLBACK;
    SET p_days_stayed = NULL;
    SET p_message = CONCAT('FAILED [', v_state, ']: ', v_msg);
  END;

  SET p_days_stayed = NULL;

  START TRANSACTION;

  SELECT Admission_Status INTO v_status
    FROM Admission
   WHERE Admission_ID = p_admission_id
   FOR UPDATE;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Admission does not exist';
  ELSEIF v_status = 'Discharged' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Admission is already Discharged';
  END IF;

  -- 1. equipment still allocated to the patient goes back to stock
  --    (consumables and medicines are used up, so they are not returned)
  UPDATE Resource r
    JOIN (SELECT Resource_ID, SUM(Quantity) AS Qty
            FROM Resource_Allocation
           WHERE Admission_ID = p_admission_id AND Release_Date IS NULL
           GROUP BY Resource_ID) x ON x.Resource_ID = r.Resource_ID
     SET r.Quantity_Available = r.Quantity_Available + x.Qty,
         r.Status = IF(r.Status = 'Out of Stock', 'Available', r.Status)
   WHERE r.Resource_Type = 'Equipment';
  SET v_equipment = ROW_COUNT();

  -- 2. close every open allocation of this admission
  UPDATE Resource_Allocation
     SET Release_Date = GREATEST(CURDATE(), Allocation_Date)
   WHERE Admission_ID = p_admission_id AND Release_Date IS NULL;
  SET v_released = ROW_COUNT();

  -- 3. discharge (trigger trg_admission_after_update frees the bed and audits)
  UPDATE Admission
     SET Admission_Status = 'Discharged',
         Discharge_Date   = GREATEST(NOW(), Admission_Date)
   WHERE Admission_ID = p_admission_id;

  SET p_days_stayed = fn_length_of_stay(p_admission_id);
  COMMIT;

  SET p_message = CONCAT('SUCCESS: Admission ', p_admission_id, ' discharged after ',
                         p_days_stayed, ' day(s); ', v_released,
                         ' allocation(s) closed, ', v_equipment,
                         ' equipment item(s) returned to stock');
END$$

-- ==================================================================
-- CURSOR PROGRAM 1 : sp_cur_ward_occupancy_report
-- ==================================================================
DROP PROCEDURE IF EXISTS sp_cur_ward_occupancy_report$$
CREATE PROCEDURE sp_cur_ward_occupancy_report(
  OUT p_wards_processed INT,
  OUT p_critical_wards  INT,
  OUT p_message         VARCHAR(255))
BEGIN
  DECLARE v_done      BOOLEAN DEFAULT FALSE;
  DECLARE v_ward_id   INT;
  DECLARE v_ward_name VARCHAR(60);
  DECLARE v_dept_name VARCHAR(80);
  DECLARE v_total     INT;
  DECLARE v_occupied  INT;
  DECLARE v_available INT;
  DECLARE v_maint     INT;
  DECLARE v_pct       DECIMAL(5,2);
  DECLARE v_level     VARCHAR(10);
  DECLARE v_batch     DATETIME;
  DECLARE v_state     CHAR(5) DEFAULT '00000';
  DECLARE v_msg       VARCHAR(200) DEFAULT '';

  DECLARE cur_ward CURSOR FOR
    SELECT w.Ward_ID, w.Ward_Name, d.Department_Name
      FROM Ward w
      JOIN Department d ON d.Department_ID = w.Department_ID
     ORDER BY w.Ward_ID;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
    ROLLBACK;
    SET p_message = CONCAT('FAILED [', v_state, ']: ', v_msg);
  END;

  SET p_wards_processed = 0;
  SET p_critical_wards  = 0;
  SET v_batch = NOW();

  START TRANSACTION;
  OPEN cur_ward;

  ward_loop: LOOP
    FETCH cur_ward INTO v_ward_id, v_ward_name, v_dept_name;
    IF v_done THEN
      LEAVE ward_loop;
    END IF;

    SELECT COUNT(*),
           COALESCE(SUM(Bed_Status = 'Occupied'), 0),
           COALESCE(SUM(Bed_Status = 'Available'), 0),
           COALESCE(SUM(Bed_Status = 'Maintenance'), 0)
      INTO v_total, v_occupied, v_available, v_maint
      FROM Bed
     WHERE Ward_ID = v_ward_id;

    SET v_pct = fn_ward_occupancy_pct(v_ward_id);

    IF v_pct >= 90 THEN
      SET v_level = 'Critical';
      SET p_critical_wards = p_critical_wards + 1;
    ELSEIF v_pct >= 70 THEN
      SET v_level = 'High';
    ELSE
      SET v_level = 'Normal';
    END IF;

    INSERT INTO Ward_Occupancy_Report
           (Report_Time, Ward_ID, Ward_Name, Department_Name, Total_Beds,
            Occupied_Beds, Available_Beds, Maintenance_Beds, Occupancy_Pct, Alert_Level)
    VALUES (v_batch, v_ward_id, v_ward_name, v_dept_name, v_total,
            v_occupied, v_available, v_maint, v_pct, v_level);

    SET p_wards_processed = p_wards_processed + 1;
  END LOOP ward_loop;

  CLOSE cur_ward;
  COMMIT;

  SET p_message = CONCAT('SUCCESS: ', p_wards_processed, ' ward(s) reported, ',
                         p_critical_wards, ' critical');
END$$

-- ==================================================================
-- CURSOR PROGRAM 2 : sp_cur_low_stock_alert
-- ==================================================================
DROP PROCEDURE IF EXISTS sp_cur_low_stock_alert$$
CREATE PROCEDURE sp_cur_low_stock_alert(
  IN  p_threshold        INT,
  OUT p_alerts_raised    INT,
  OUT p_marked_out       INT,
  OUT p_message          VARCHAR(255))
BEGIN
  DECLARE v_done     BOOLEAN DEFAULT FALSE;
  DECLARE v_res_id   INT;
  DECLARE v_res_name VARCHAR(100);
  DECLARE v_store    VARCHAR(80);
  DECLARE v_qty      INT;
  DECLARE v_state    CHAR(5) DEFAULT '00000';
  DECLARE v_msg      VARCHAR(200) DEFAULT '';

  DECLARE cur_stock CURSOR FOR
    SELECT r.Resource_ID, r.Resource_Name, s.Store_Name, r.Quantity_Available
      FROM Resource r
      JOIN Store s ON s.Store_ID = r.Store_ID
     WHERE r.Quantity_Available <= p_threshold
       AND r.Status <> 'Under Repair'
     ORDER BY r.Quantity_Available, r.Resource_ID;

  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
    ROLLBACK;
    SET p_message = CONCAT('FAILED [', v_state, ']: ', v_msg);
  END;

  SET p_alerts_raised = 0;
  SET p_marked_out    = 0;

  IF p_threshold IS NULL OR p_threshold < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Threshold must be zero or a positive number';
  END IF;

  START TRANSACTION;

  -- alerts of resources that have been refilled above the threshold are closed
  UPDATE Stock_Alert sa
    JOIN Resource r ON r.Resource_ID = sa.Resource_ID
     SET sa.Is_Resolved = 1
   WHERE sa.Is_Resolved = 0 AND r.Quantity_Available > p_threshold;

  OPEN cur_stock;

  stock_loop: LOOP
    FETCH cur_stock INTO v_res_id, v_res_name, v_store, v_qty;
    IF v_done THEN
      LEAVE stock_loop;
    END IF;

    -- do not repeat an alert that is still open
    IF EXISTS (SELECT 1 FROM Stock_Alert
                WHERE Resource_ID = v_res_id AND Is_Resolved = 0
                  AND Alert_Level = IF(v_qty = 0, 'OUT_OF_STOCK', 'LOW')) THEN
      ITERATE stock_loop;
    END IF;

    INSERT INTO Stock_Alert (Resource_ID, Resource_Name, Store_Name, Quantity_Left, Alert_Level)
    VALUES (v_res_id, v_res_name, v_store, v_qty,
            IF(v_qty = 0, 'OUT_OF_STOCK', 'LOW'));
    SET p_alerts_raised = p_alerts_raised + 1;

    IF v_qty = 0 THEN
      UPDATE Resource SET Status = 'Out of Stock'
       WHERE Resource_ID = v_res_id AND Status = 'Available';
      SET p_marked_out = p_marked_out + ROW_COUNT();
    END IF;
  END LOOP stock_loop;

  CLOSE cur_stock;
  COMMIT;

  SET p_message = CONCAT('SUCCESS: ', p_alerts_raised, ' new alert(s), ',
                         p_marked_out, ' resource(s) marked Out of Stock');
END$$

DELIMITER ;
-- extra sample rows used only to demonstrate the programs
INSERT INTO Patient (First_Name, Last_Name, Date_of_Birth, Gender, Street, City, State, Pincode)
VALUES ('Neha',  'Gupta', '1996-05-09', 'Female', '17 BRS Nagar',   'Ludhiana', 'Punjab', '141012'),
       ('Karan', 'Mehta', '1989-11-30', 'Male',   '5 Dugri Road',   'Ludhiana', 'Punjab', '141013'),
       ('Pooja', 'Arora', '2001-02-18', 'Female', '31 Pakhowal Rd', 'Ludhiana', 'Punjab', '141010');
INSERT INTO Bed (Ward_ID, Bed_Number, Bed_Type, Bed_Status)
VALUES (2, 'B-03', 'Standard', 'Available');
INSERT INTO Resource (Store_ID, Resource_Name, Resource_Type, Quantity_Available, Status)
VALUES (2, 'Ventilator',      'Equipment',  2, 'Available'),
       (1, 'Surgical Gloves', 'Consumable', 0, 'Available');

-- ======================================================================
-- PHASE 4 - test / execution scripts (commented out; run after the programs above)
-- ======================================================================

-- 4.1 Cursor Program 1: sp_cur_ward_occupancy_report
-- CALL sp_cur_ward_occupancy_report(@wards, @critical, @msg);
-- SELECT @wards AS Wards_Processed, @critical AS Critical_Wards, @msg AS Message;
-- -- simulate a busy day: bed A-01 gets occupied, then run the report again
-- UPDATE Bed SET Bed_Status = 'Occupied' WHERE Bed_ID = 1;
-- DO SLEEP(1);
-- CALL sp_cur_ward_occupancy_report(@wards, @critical, @msg);
-- SELECT @wards AS Wards_Processed, @critical AS Critical_Wards, @msg AS Message;
-- SELECT Report_ID, Ward_Name, Total_Beds, Occupied_Beds, Available_Beds,
--        Maintenance_Beds, Occupancy_Pct, Alert_Level
-- FROM Ward_Occupancy_Report ORDER BY Report_ID;
-- UPDATE Bed SET Bed_Status = 'Available' WHERE Bed_ID = 1;   -- restore

-- 4.2 Cursor Program 2: sp_cur_low_stock_alert
-- CALL sp_cur_low_stock_alert(10, @raised, @out, @msg);
-- SELECT @raised AS Alerts_Raised, @out AS Marked_Out, @msg AS Message;
-- SELECT Resource_ID, Resource_Name, Quantity_Available, Status FROM Resource;
-- SELECT Resource_Name, Store_Name, Quantity_Left, Alert_Level, Is_Resolved FROM Stock_Alert;
-- -- run again: open alerts are not repeated
-- CALL sp_cur_low_stock_alert(10, @raised, @out, @msg);
-- SELECT @raised AS Alerts_Raised, @out AS Marked_Out, @msg AS Message;
-- -- ventilators are refilled: the old alert is closed automatically
-- UPDATE Resource SET Quantity_Available = 15 WHERE Resource_Name = 'Ventilator';
-- CALL sp_cur_low_stock_alert(10, @raised, @out, @msg);
-- SELECT Resource_Name, Quantity_Left, Alert_Level, Is_Resolved FROM Stock_Alert;
-- -- exception: invalid threshold
-- CALL sp_cur_low_stock_alert(-5, @raised, @out, @msg);
-- SELECT @msg AS Message;

-- 5.1 Stored Procedure 1: sp_allot_bed
-- -- 1. normal allotment: patient 4 into Ward A
-- CALL sp_allot_bed(4, 1, 'Dengue fever', @adm, @bed, @msg);
-- SELECT @adm AS Admission_ID, @bed AS Bed_Number, @msg AS Message;
-- -- 2. Ward A is now full
-- CALL sp_allot_bed(5, 1, 'Fracture', @adm, @bed, @msg);
-- SELECT @adm AS Admission_ID, @bed AS Bed_Number, @msg AS Message;
-- -- 3. patient 4 already has an Active admission
-- CALL sp_allot_bed(4, 2, 'Second request', @adm, @bed, @msg);
-- SELECT @adm AS Admission_ID, @bed AS Bed_Number, @msg AS Message;
-- -- 4. patient does not exist
-- CALL sp_allot_bed(77, 2, 'Unknown', @adm, @bed, @msg);
-- SELECT @adm AS Admission_ID, @bed AS Bed_Number, @msg AS Message;
-- -- bed status after the allotment
-- SELECT Bed_Number, Bed_Status FROM Bed WHERE Ward_ID = 1;

-- 5.2 Stored Procedure 2: sp_discharge_patient
-- SELECT Resource_Name, Quantity_Available FROM Resource WHERE Resource_ID = 1;
-- CALL sp_discharge_patient(3, @days, @msg);
-- SELECT @days AS Days_Stayed, @msg AS Message;
-- SELECT Resource_Name, Quantity_Available FROM Resource WHERE Resource_ID = 1;
-- SELECT Allocation_ID, Resource_ID, Quantity, Release_Date
-- FROM Resource_Allocation WHERE Admission_ID = 3;
-- SELECT Admission_ID, Admission_Status, Discharge_Date FROM Admission WHERE Admission_ID = 3;
-- SELECT Bed_Number, Bed_Status FROM Bed WHERE Bed_ID = 3;
-- -- exceptions
-- CALL sp_discharge_patient(3, @days, @msg);   -- already discharged
-- SELECT @days AS Days_Stayed, @msg AS Message;
-- CALL sp_discharge_patient(500, @days, @msg); -- no such admission
-- SELECT @days AS Days_Stayed, @msg AS Message;

-- 6.1 Function 1: fn_length_of_stay
-- SELECT Admission_ID, Admission_Status, Admission_Date, Discharge_Date,
--        fn_length_of_stay(Admission_ID) AS Days_Stayed
-- FROM Admission;
-- SELECT CONCAT(p.First_Name, ' ', p.Last_Name) AS Patient, a.Admission_Status,
--        fn_length_of_stay(a.Admission_ID) AS Days_Stayed
-- FROM Admission a JOIN Patient p ON p.Patient_ID = a.Patient_ID
-- WHERE fn_length_of_stay(a.Admission_ID) > 5
-- ORDER BY Days_Stayed DESC;
-- SELECT fn_length_of_stay(999) AS Unknown_Admission;

-- 6.2 Function 2: fn_ward_occupancy_pct
-- SELECT w.Ward_Name, d.Department_Name, fn_ward_occupancy_pct(w.Ward_ID) AS Occupancy_Pct
-- FROM Ward w JOIN Department d ON d.Department_ID = w.Department_ID;
-- -- ward with no beds returns 0 instead of a divide-by-zero error
-- INSERT INTO Ward (Department_ID, Ward_Name, Ward_Type, Capacity) VALUES (1, 'Ward C', 'General', 4);
-- SELECT fn_ward_occupancy_pct(LAST_INSERT_ID()) AS Empty_Ward;
-- DELETE FROM Ward WHERE Ward_Name = 'Ward C';
-- -- exception: invalid ward
-- SELECT fn_ward_occupancy_pct(99) AS Bad_Ward;

-- 7.1 Trigger 1: trg_admission_before_insert
-- -- bed B-03 (Bed_ID 6) is Available
-- SELECT Bed_ID, Bed_Number, Bed_Status FROM Bed WHERE Bed_ID IN (2, 5, 6);
-- -- 1. bed under Maintenance        -> rejected
-- INSERT INTO Admission (Patient_ID, Bed_ID, Admission_Date, Admission_Reason)
-- VALUES (5, 5, NOW(), 'Test');
-- -- 2. bed already Occupied         -> rejected
-- INSERT INTO Admission (Patient_ID, Bed_ID, Admission_Date, Admission_Reason)
-- VALUES (5, 2, NOW(), 'Test');
-- -- 3. patient already Active       -> rejected
-- INSERT INTO Admission (Patient_ID, Bed_ID, Admission_Date, Admission_Reason)
-- VALUES (1, 6, NOW(), 'Test');
-- -- 4. future admission date        -> rejected
-- INSERT INTO Admission (Patient_ID, Bed_ID, Admission_Date, Admission_Reason)
-- VALUES (6, 6, NOW() + INTERVAL 1 DAY, 'Test');
-- SELECT Bed_Number, Bed_Status FROM Bed WHERE Bed_ID = 6;   -- unchanged
-- -- 5. valid admission              -> accepted, bed becomes Occupied automatically
-- INSERT INTO Admission (Patient_ID, Bed_ID, Admission_Date, Admission_Reason)
-- VALUES (5, 6, NOW(), 'Appendicitis');
-- SELECT Bed_Number, Bed_Status FROM Bed WHERE Bed_ID = 6;
-- SELECT Admission_ID, Patient_ID, Bed_ID, Admission_Status FROM Admission WHERE Patient_ID = 5;

-- 7.2 Trigger 2: trg_admission_after_update
-- SELECT Bed_Number, Bed_Status FROM Bed WHERE Bed_ID = 4;      -- B-01 is Occupied
-- -- discharge the admission with a plain UPDATE (no procedure)
-- UPDATE Admission
--    SET Admission_Status = 'Discharged', Discharge_Date = NOW()
--  WHERE Admission_ID = 4;
-- SELECT Bed_Number, Bed_Status FROM Bed WHERE Bed_ID = 4;      -- freed by the trigger
-- SELECT Admission_ID, Patient_ID, Bed_ID, Old_Status, New_Status, Changed_By
-- FROM Admission_Audit;
-- -- try to re-activate the discharged admission -> rejected
-- UPDATE Admission SET Admission_Status = 'Active', Discharge_Date = NULL
--  WHERE Admission_ID = 4;
-- SELECT Admission_ID, Admission_Status, Discharge_Date IS NULL AS No_Discharge_Date
-- FROM Admission WHERE Admission_ID = 4;

