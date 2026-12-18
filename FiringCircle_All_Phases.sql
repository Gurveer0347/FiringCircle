-- FiringCircle | Gurveer Singh | G9 | 2510993057
-- MySQL Workbench | SQL Editor | MySQL Server 8.4
-- Use a fresh connection. Keep Stop Script Execution on Errors enabled.
-- Execute the whole file ONCE. It creates three separate schemas:
-- firingcircle_wb2   ER mapping and empty tables
-- firingcircle_wb3   Normalized database, sample records and recovery checks
-- firingcircle_wb4   Eight stored programs and their demonstration
-- If a name exists, choose a new prefix by replacing firingcircle_wb throughout.
-- To repeat the demonstration, run section 5 only.

-- ================================================================
-- 2    ER model mapped to 17 tables
-- ================================================================

CREATE DATABASE firingcircle_wb2
    CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_as_cs;
USE firingcircle_wb2;
SET @fc_old_zone = @@SESSION.time_zone, @fc_old_mode = @@SESSION.sql_mode;
SET SESSION sql_mode = 'STRICT_ALL_TABLES,ONLY_FULL_GROUP_BY,ERROR_FOR_DIVISION_BY_ZERO,NO_ZERO_DATE,NO_ZERO_IN_DATE,NO_ENGINE_SUBSTITUTION';
SET SESSION time_zone = '+05:30';

CREATE TABLE facility (
    facility_code VARCHAR(16) NOT NULL,
    name VARCHAR(120) NOT NULL,
    address_line VARCHAR(180) NOT NULL,
    city VARCHAR(60) NOT NULL,
    state VARCHAR(60) NOT NULL,
    postal_code VARCHAR(12) NOT NULL,
    opening_date DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (facility_code),
    CHECK (status IN ('Active','Suspended','Closed'))
) ENGINE=InnoDB;

CREATE TABLE staff (
    staff_no BIGINT NOT NULL,
    facility_code VARCHAR(16) NOT NULL,
    given_name VARCHAR(60) NOT NULL,
    family_name VARCHAR(60),
    phone VARCHAR(20) NOT NULL,
    employment_start_date DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (staff_no),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (staff_no > 0),
    CHECK (status IN ('Active','Suspended','Left'))
) ENGINE=InnoDB;

CREATE TABLE artisan (
    artisan_no BIGINT NOT NULL,
    given_name VARCHAR(60) NOT NULL,
    family_name VARCHAR(60),
    address_line VARCHAR(180) NOT NULL,
    city VARCHAR(60) NOT NULL,
    state VARCHAR(60) NOT NULL,
    postal_code VARCHAR(12) NOT NULL,
    craft_speciality VARCHAR(100),
    joined_on DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (artisan_no),
    CHECK (artisan_no > 0),
    CHECK (status IN ('Active','Suspended','Inactive'))
) ENGINE=InnoDB;

CREATE TABLE kiln (
    kiln_no BIGINT NOT NULL,
    facility_code VARCHAR(16) NOT NULL,
    label VARCHAR(40) NOT NULL,
    kiln_type VARCHAR(40) NOT NULL,
    energy_source VARCHAR(30) NOT NULL,
    chamber_capacity_m3 DECIMAL(8,3) NOT NULL,
    usable_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    max_safe_temperature_c DECIMAL(6,1) NOT NULL,
    commissioned_on DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (kiln_no),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code) ON UPDATE RESTRICT ON DELETE RESTRICT,
    UNIQUE (facility_code, label),
    CHECK (kiln_no > 0),
    CHECK (chamber_capacity_m3 > 0),
    CHECK (usable_shelf_area_m2 > 0),
    CHECK (max_safe_temperature_c > 0),
    CHECK (status IN ('Available','Reserved','Firing','Cooling','Maintenance','Retired'))
) ENGINE=InnoDB;

CREATE TABLE firing_profile (
    profile_code VARCHAR(16) NOT NULL,
    facility_code VARCHAR(16) NOT NULL,
    profile_name VARCHAR(80) NOT NULL,
    firing_stage VARCHAR(12) NOT NULL,
    atmosphere VARCHAR(20) NOT NULL,
    target_peak_c DECIMAL(6,1) NOT NULL,
    ramp_schedule LONGTEXT NOT NULL,
    soak_minutes INTEGER NOT NULL,
    cooling_requirement LONGTEXT NOT NULL,
    safety_notes LONGTEXT,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (profile_code),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (firing_stage IN ('Bisque','Glaze','Other')),
    CHECK (atmosphere IN ('Oxidation','Reduction','Neutral','Other')),
    CHECK (target_peak_c > 0),
    CHECK (soak_minutes >= 0),
    CHECK (status IN ('Active','Inactive'))
) ENGINE=InnoDB;

CREATE TABLE pottery_batch (
    batch_no BIGINT NOT NULL,
    artisan_no BIGINT NOT NULL,
    prepared_on DATE NOT NULL,
    product_type VARCHAR(80) NOT NULL,
    clay_body VARCHAR(80) NOT NULL,
    original_piece_count INTEGER NOT NULL,
    max_length_cm DECIMAL(7,2) NOT NULL,
    max_width_cm DECIMAL(7,2) NOT NULL,
    max_height_cm DECIMAL(7,2) NOT NULL,
    estimated_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    handling_notes LONGTEXT,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (batch_no),
    FOREIGN KEY (artisan_no) REFERENCES artisan (artisan_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (batch_no > 0),
    CHECK (original_piece_count > 0),
    CHECK (max_length_cm > 0 AND max_width_cm > 0 AND max_height_cm > 0),
    CHECK (estimated_shelf_area_m2 > 0),
    CHECK (status IN ('Prepared','InProcess','Stored','Closed'))
) ENGINE=InnoDB;

CREATE TABLE firing_request (
    request_no BIGINT NOT NULL,
    batch_no BIGINT NOT NULL,
    profile_code VARCHAR(16) NOT NULL,
    submitted_at DATETIME(6) NOT NULL,
    required_by DATETIME(6),
    requested_piece_count INTEGER NOT NULL,
    estimated_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    priority VARCHAR(8) NOT NULL,
    special_instructions LONGTEXT,
    validator_staff_no BIGINT,
    validated_at DATETIME(6),
    validation_notes LONGTEXT,
    status VARCHAR(18) NOT NULL,
    PRIMARY KEY (request_no),
    FOREIGN KEY (batch_no) REFERENCES pottery_batch (batch_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (profile_code) REFERENCES firing_profile (profile_code) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (validator_staff_no) REFERENCES staff (staff_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (request_no > 0),
    CHECK (requested_piece_count > 0),
    CHECK (estimated_shelf_area_m2 > 0),
    CHECK (priority IN ('Normal','Urgent')),
    CHECK (required_by IS NULL OR required_by >= submitted_at),
    CHECK (status IN ('Submitted','Queued','PartlyAllocated','FullyAllocated','Completed','Cancelled')),
    CHECK ((validator_staff_no IS NULL AND validated_at IS NULL AND validation_notes IS NULL) OR (validator_staff_no IS NOT NULL AND validated_at IS NOT NULL AND validation_notes IS NOT NULL)),
    CHECK (status IN ('Submitted','Cancelled') OR validator_staff_no IS NOT NULL),
    CHECK (validated_at IS NULL OR validated_at >= submitted_at)
) ENGINE=InnoDB;

CREATE TABLE firing_load (
    load_no BIGINT NOT NULL,
    kiln_no BIGINT NOT NULL,
    profile_code VARCHAR(16) NOT NULL,
    coordinator_staff_no BIGINT NOT NULL,
    planned_at DATETIME(6) NOT NULL,
    confirmed_at DATETIME(6),
    estimated_run_charge DECIMAL(12,2) NOT NULL,
    final_run_charge DECIMAL(12,2),
    rounding_adjustment DECIMAL(4,2) DEFAULT 0 NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (load_no),
    FOREIGN KEY (kiln_no) REFERENCES kiln (kiln_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (profile_code) REFERENCES firing_profile (profile_code) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (coordinator_staff_no) REFERENCES staff (staff_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (load_no > 0),
    CHECK (estimated_run_charge >= 0),
    CHECK (final_run_charge IS NULL OR final_run_charge >= 0),
    CHECK (ABS(rounding_adjustment) <= 1.00),
    CHECK (status IN ('Forming','Confirmed','Firing','Cooling','Closed','Cancelled')),
    CHECK (status IN ('Forming','Cancelled') OR confirmed_at IS NOT NULL)
) ENGINE=InnoDB;

CREATE TABLE load_allocation (
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    accepted_piece_count INTEGER NOT NULL,
    actual_loaded_piece_count INTEGER,
    shelf_zone VARCHAR(40) NOT NULL,
    occupied_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    allocated_at DATETIME(6) NOT NULL,
    quoted_charge_share DECIMAL(12,2) NOT NULL,
    final_charge_share DECIMAL(12,2),
    status VARCHAR(18) NOT NULL,
    PRIMARY KEY (request_no, load_no),
    FOREIGN KEY (request_no) REFERENCES firing_request (request_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (load_no) REFERENCES firing_load (load_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (accepted_piece_count > 0),
    CHECK (actual_loaded_piece_count IS NULL OR (actual_loaded_piece_count > 0 AND actual_loaded_piece_count <= accepted_piece_count)),
    CHECK (occupied_shelf_area_m2 > 0),
    CHECK (quoted_charge_share >= 0),
    CHECK (final_charge_share IS NULL OR final_charge_share >= 0),
    CHECK (status IN ('Reserved','Loaded','Fired','Ready','PartlyCollected','Collected','Cancelled')),
    CHECK (status IN ('Reserved','Cancelled') OR actual_loaded_piece_count IS NOT NULL),
    CHECK (status IN ('Reserved','Cancelled') OR accepted_piece_count = actual_loaded_piece_count)
) ENGINE=InnoDB;

CREATE TABLE firing_run (
    run_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    operator_staff_no BIGINT NOT NULL,
    safety_approved_at DATETIME(6) NOT NULL,
    started_at DATETIME(6) NOT NULL,
    ended_at DATETIME(6),
    peak_temperature_c DECIMAL(6,1),
    actual_soak_minutes INTEGER,
    actual_atmosphere VARCHAR(20),
    energy_consumed_kwh DECIMAL(12,3),
    variance_notes LONGTEXT,
    status VARCHAR(10) NOT NULL,
    PRIMARY KEY (run_no),
    FOREIGN KEY (load_no) REFERENCES firing_load (load_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (operator_staff_no) REFERENCES staff (staff_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    UNIQUE (load_no),
    CHECK (run_no > 0),
    CHECK (safety_approved_at <= started_at),
    CHECK (ended_at IS NULL OR ended_at >= started_at),
    CHECK (peak_temperature_c IS NULL OR peak_temperature_c >= 0),
    CHECK (actual_soak_minutes IS NULL OR actual_soak_minutes >= 0),
    CHECK (energy_consumed_kwh IS NULL OR energy_consumed_kwh >= 0),
    CHECK (actual_atmosphere IS NULL OR actual_atmosphere IN ('Oxidation','Reduction','Neutral','Other')),
    CHECK (status IN ('Started','Completed','Aborted')),
    CHECK ((status = 'Started' AND ended_at IS NULL) OR (status IN ('Completed','Aborted') AND ended_at IS NOT NULL)),
    CHECK (status <> 'Completed' OR (peak_temperature_c IS NOT NULL AND actual_soak_minutes IS NOT NULL AND actual_atmosphere IS NOT NULL))
) ENGINE=InnoDB;

CREATE TABLE outcome_record (
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    outcome_category VARCHAR(12) NOT NULL,
    piece_count INTEGER NOT NULL,
    severity VARCHAR(8) NOT NULL,
    notes LONGTEXT,
    inspected_at DATETIME(6) NOT NULL,
    inspector_staff_no BIGINT NOT NULL,
    PRIMARY KEY (request_no, load_no, outcome_category),
    FOREIGN KEY (request_no, load_no) REFERENCES load_allocation (request_no, load_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (inspector_staff_no) REFERENCES staff (staff_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (outcome_category IN ('Acceptable','Cracked','Warped','GlazeFault','Destroyed','Other')),
    CHECK (piece_count > 0),
    CHECK (severity IN ('None','Minor','Major','Total'))
) ENGINE=InnoDB;

CREATE TABLE collection_receipt (
    receipt_no BIGINT NOT NULL,
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    issued_by_staff_no BIGINT NOT NULL,
    issued_at DATETIME(6) NOT NULL,
    returned_piece_count INTEGER NOT NULL,
    amount_received DECIMAL(12,2) NOT NULL,
    payment_mode VARCHAR(10),
    external_reference VARCHAR(100),
    collector_name VARCHAR(120) NOT NULL,
    collector_phone VARCHAR(20) NOT NULL,
    collector_kind VARCHAR(16) NOT NULL,
    authorization_reference VARCHAR(100),
    acknowledgement LONGTEXT NOT NULL,
    status VARCHAR(10) NOT NULL,
    PRIMARY KEY (receipt_no),
    FOREIGN KEY (request_no, load_no) REFERENCES load_allocation (request_no, load_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (issued_by_staff_no) REFERENCES staff (staff_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (receipt_no > 0),
    CHECK (returned_piece_count >= 0),
    CHECK (amount_received >= 0),
    CHECK (returned_piece_count > 0 OR amount_received > 0),
    CHECK (payment_mode IS NULL OR payment_mode IN ('Cash','UPI','Card','Bank')),
    CHECK (amount_received = 0 OR payment_mode IS NOT NULL),
    CHECK (collector_kind IN ('Artisan','Family','Representative')),
    CHECK (collector_kind = 'Artisan' OR authorization_reference IS NOT NULL),
    CHECK (status IN ('Issued','Completed','Disputed','Void'))
) ENGINE=InnoDB;

CREATE TABLE facility_contact (
    facility_code VARCHAR(16) NOT NULL,
    contact_number VARCHAR(20) NOT NULL,
    PRIMARY KEY (facility_code, contact_number),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code) ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE staff_role (
    staff_no BIGINT NOT NULL,
    role_name VARCHAR(12) NOT NULL,
    PRIMARY KEY (staff_no, role_name),
    FOREIGN KEY (staff_no) REFERENCES staff (staff_no) ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (role_name IN ('Coordinator','Operator','Inspector','Cashier'))
) ENGINE=InnoDB;

CREATE TABLE artisan_contact (
    artisan_no BIGINT NOT NULL,
    contact_number VARCHAR(20) NOT NULL,
    PRIMARY KEY (artisan_no, contact_number),
    FOREIGN KEY (artisan_no) REFERENCES artisan (artisan_no) ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE batch_surface_material (
    batch_no BIGINT NOT NULL,
    material_name VARCHAR(100) NOT NULL,
    PRIMARY KEY (batch_no, material_name),
    FOREIGN KEY (batch_no) REFERENCES pottery_batch (batch_no) ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE outcome_photo (
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    outcome_category VARCHAR(12) NOT NULL,
    photo_ref VARCHAR(240) NOT NULL,
    PRIMARY KEY (request_no, load_no, outcome_category, photo_ref),
    FOREIGN KEY (request_no, load_no, outcome_category) REFERENCES outcome_record (request_no, load_no, outcome_category) ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

PREPARE fc_create_index FROM 'CREATE UNIQUE INDEX uq_open_request_per_batch ON firing_request
    ((CASE WHEN status IN (''Submitted'',''Queued'',''PartlyAllocated'',''FullyAllocated'')
           THEN batch_no ELSE NULL END))';
EXECUTE fc_create_index;
DEALLOCATE PREPARE fc_create_index;

SET SESSION time_zone = @fc_old_zone, SESSION sql_mode = @fc_old_mode;

-- ================================================================
-- 3    Normalization, joins, integrity tests and lossless recovery
-- ================================================================

CREATE DATABASE firingcircle_wb3
    CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_as_cs;
USE firingcircle_wb3;
SET @fc_old_zone = @@SESSION.time_zone, @fc_old_mode = @@SESSION.sql_mode;
SET SESSION sql_mode = 'STRICT_ALL_TABLES,ONLY_FULL_GROUP_BY,ERROR_FOR_DIVISION_BY_ZERO,NO_ZERO_DATE,NO_ZERO_IN_DATE,NO_ENGINE_SUBSTITUTION';
SET SESSION time_zone = '+05:30';

CREATE TABLE facility (
    facility_code VARCHAR(16) NOT NULL,
    name VARCHAR(120) NOT NULL,
    address_line VARCHAR(180) NOT NULL,
    city VARCHAR(60) NOT NULL,
    state VARCHAR(60) NOT NULL,
    postal_code VARCHAR(12) NOT NULL,
    opening_date DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (facility_code),
    CHECK (status IN ('Active', 'Suspended', 'Closed'))
) ENGINE=InnoDB;

CREATE TABLE staff (
    staff_no BIGINT NOT NULL,
    facility_code VARCHAR(16) NOT NULL,
    given_name VARCHAR(60) NOT NULL,
    family_name VARCHAR(60),
    phone VARCHAR(20) NOT NULL,
    employment_start_date DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (staff_no),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (staff_no > 0),
    CHECK (status IN ('Active', 'Suspended', 'Left'))
) ENGINE=InnoDB;

CREATE TABLE artisan (
    artisan_no BIGINT NOT NULL,
    given_name VARCHAR(60) NOT NULL,
    family_name VARCHAR(60),
    address_line VARCHAR(180) NOT NULL,
    city VARCHAR(60) NOT NULL,
    state VARCHAR(60) NOT NULL,
    postal_code VARCHAR(12) NOT NULL,
    craft_speciality VARCHAR(100),
    joined_on DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (artisan_no),
    CHECK (artisan_no > 0),
    CHECK (status IN ('Active', 'Suspended', 'Inactive'))
) ENGINE=InnoDB;

CREATE TABLE kiln (
    kiln_no BIGINT NOT NULL,
    facility_code VARCHAR(16) NOT NULL,
    label VARCHAR(40) NOT NULL,
    kiln_type VARCHAR(40) NOT NULL,
    energy_source VARCHAR(30) NOT NULL,
    chamber_capacity_m3 DECIMAL(8,3) NOT NULL,
    usable_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    max_safe_temperature_c DECIMAL(6,1) NOT NULL,
    commissioned_on DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (kiln_no),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    UNIQUE (facility_code, label),
    CHECK (kiln_no > 0),
    CHECK (chamber_capacity_m3 > 0),
    CHECK (usable_shelf_area_m2 > 0),
    CHECK (max_safe_temperature_c > 0),
    CHECK (status IN ('Available', 'Reserved', 'Firing', 'Cooling', 'Maintenance', 'Retired'))
) ENGINE=InnoDB;

CREATE TABLE firing_profile (
    profile_code VARCHAR(16) NOT NULL,
    facility_code VARCHAR(16) NOT NULL,
    profile_name VARCHAR(80) NOT NULL,
    firing_stage VARCHAR(12) NOT NULL,
    atmosphere VARCHAR(20) NOT NULL,
    target_peak_c DECIMAL(6,1) NOT NULL,
    ramp_schedule LONGTEXT NOT NULL,
    soak_minutes INTEGER NOT NULL,
    cooling_requirement LONGTEXT NOT NULL,
    safety_notes LONGTEXT,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (profile_code),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (firing_stage IN ('Bisque', 'Glaze', 'Other')),
    CHECK (atmosphere IN ('Oxidation', 'Reduction', 'Neutral', 'Other')),
    CHECK (target_peak_c > 0),
    CHECK (soak_minutes >= 0),
    CHECK (status IN ('Active', 'Inactive'))
) ENGINE=InnoDB;

CREATE TABLE pottery_batch (
    batch_no BIGINT NOT NULL,
    artisan_no BIGINT NOT NULL,
    prepared_on DATE NOT NULL,
    product_type VARCHAR(80) NOT NULL,
    clay_body VARCHAR(80) NOT NULL,
    original_piece_count INTEGER NOT NULL,
    max_length_cm DECIMAL(7,2) NOT NULL,
    max_width_cm DECIMAL(7,2) NOT NULL,
    max_height_cm DECIMAL(7,2) NOT NULL,
    estimated_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    handling_notes LONGTEXT,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (batch_no),
    FOREIGN KEY (artisan_no) REFERENCES artisan (artisan_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (batch_no > 0),
    CHECK (original_piece_count > 0),
    CHECK (max_length_cm > 0 AND max_width_cm > 0 AND max_height_cm > 0),
    CHECK (estimated_shelf_area_m2 > 0),
    CHECK (status IN ('Prepared', 'InProcess', 'Stored', 'Closed'))
) ENGINE=InnoDB;

CREATE TABLE firing_request (
    request_no BIGINT NOT NULL,
    batch_no BIGINT NOT NULL,
    profile_code VARCHAR(16) NOT NULL,
    submitted_at DATETIME(6) NOT NULL,
    required_by DATETIME(6),
    requested_piece_count INTEGER NOT NULL,
    estimated_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    priority VARCHAR(8) NOT NULL,
    special_instructions LONGTEXT,
    validator_staff_no BIGINT,
    validated_at DATETIME(6),
    validation_notes LONGTEXT,
    status VARCHAR(18) NOT NULL,
    PRIMARY KEY (request_no),
    FOREIGN KEY (batch_no) REFERENCES pottery_batch (batch_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (profile_code) REFERENCES firing_profile (profile_code)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (validator_staff_no) REFERENCES staff (staff_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (request_no > 0),
    CHECK (requested_piece_count > 0),
    CHECK (estimated_shelf_area_m2 > 0),
    CHECK (priority IN ('Normal', 'Urgent')),
    CHECK (required_by IS NULL OR required_by >= submitted_at),
    CHECK (status IN ('Submitted', 'Queued', 'PartlyAllocated',
        'FullyAllocated', 'Completed', 'Cancelled')),
    CHECK ((validator_staff_no IS NULL AND validated_at IS NULL
            AND validation_notes IS NULL)
        OR (validator_staff_no IS NOT NULL AND validated_at IS NOT NULL
            AND validation_notes IS NOT NULL)),
    CHECK (status IN ('Submitted', 'Cancelled') OR validator_staff_no IS NOT NULL),
    CHECK (validated_at IS NULL OR validated_at >= submitted_at)
) ENGINE=InnoDB;

CREATE TABLE firing_load (
    load_no BIGINT NOT NULL,
    kiln_no BIGINT NOT NULL,
    profile_code VARCHAR(16) NOT NULL,
    coordinator_staff_no BIGINT NOT NULL,
    planned_at DATETIME(6) NOT NULL,
    confirmed_at DATETIME(6),
    estimated_run_charge DECIMAL(12,2) NOT NULL,
    final_run_charge DECIMAL(12,2),
    rounding_adjustment DECIMAL(4,2) DEFAULT 0 NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (load_no),
    FOREIGN KEY (kiln_no) REFERENCES kiln (kiln_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (profile_code) REFERENCES firing_profile (profile_code)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (coordinator_staff_no) REFERENCES staff (staff_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (load_no > 0),
    CHECK (estimated_run_charge >= 0),
    CHECK (final_run_charge IS NULL OR final_run_charge >= 0),
    CHECK (ABS(rounding_adjustment) <= 1.00),
    CHECK (status IN ('Forming', 'Confirmed', 'Firing', 'Cooling', 'Closed', 'Cancelled')),
    CHECK (status IN ('Forming', 'Cancelled') OR confirmed_at IS NOT NULL)
) ENGINE=InnoDB;

CREATE TABLE load_allocation (
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    accepted_piece_count INTEGER NOT NULL,
    actual_loaded_piece_count INTEGER,
    shelf_zone VARCHAR(40) NOT NULL,
    occupied_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    allocated_at DATETIME(6) NOT NULL,
    quoted_charge_share DECIMAL(12,2) NOT NULL,
    final_charge_share DECIMAL(12,2),
    status VARCHAR(18) NOT NULL,
    PRIMARY KEY (request_no, load_no),
    FOREIGN KEY (request_no) REFERENCES firing_request (request_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (load_no) REFERENCES firing_load (load_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (accepted_piece_count > 0),
    CHECK (actual_loaded_piece_count IS NULL OR
        (actual_loaded_piece_count > 0 AND actual_loaded_piece_count <= accepted_piece_count)),
    CHECK (occupied_shelf_area_m2 > 0),
    CHECK (quoted_charge_share >= 0),
    CHECK (final_charge_share IS NULL OR final_charge_share >= 0),
    CHECK (status IN ('Reserved', 'Loaded', 'Fired', 'Ready',
        'PartlyCollected', 'Collected', 'Cancelled')),
    CHECK (status IN ('Reserved', 'Cancelled') OR actual_loaded_piece_count IS NOT NULL),
    CHECK (status IN ('Reserved', 'Cancelled')
        OR accepted_piece_count = actual_loaded_piece_count)
) ENGINE=InnoDB;

CREATE TABLE firing_run (
    run_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    operator_staff_no BIGINT NOT NULL,
    safety_approved_at DATETIME(6) NOT NULL,
    started_at DATETIME(6) NOT NULL,
    ended_at DATETIME(6),
    peak_temperature_c DECIMAL(6,1),
    actual_soak_minutes INTEGER,
    actual_atmosphere VARCHAR(20),
    energy_consumed_kwh DECIMAL(12,3),
    variance_notes LONGTEXT,
    status VARCHAR(10) NOT NULL,
    PRIMARY KEY (run_no),
    FOREIGN KEY (load_no) REFERENCES firing_load (load_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (operator_staff_no) REFERENCES staff (staff_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    UNIQUE (load_no),
    CHECK (run_no > 0),
    CHECK (safety_approved_at <= started_at),
    CHECK (ended_at IS NULL OR ended_at >= started_at),
    CHECK (peak_temperature_c IS NULL OR peak_temperature_c >= 0),
    CHECK (actual_soak_minutes IS NULL OR actual_soak_minutes >= 0),
    CHECK (energy_consumed_kwh IS NULL OR energy_consumed_kwh >= 0),
    CHECK (actual_atmosphere IS NULL
        OR actual_atmosphere IN ('Oxidation', 'Reduction', 'Neutral', 'Other')),
    CHECK (status IN ('Started', 'Completed', 'Aborted')),
    CHECK ((status = 'Started' AND ended_at IS NULL)
        OR (status IN ('Completed', 'Aborted') AND ended_at IS NOT NULL)),
    CHECK (status <> 'Completed' OR (peak_temperature_c IS NOT NULL
        AND actual_soak_minutes IS NOT NULL AND actual_atmosphere IS NOT NULL))
) ENGINE=InnoDB;

CREATE TABLE outcome_record (
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    outcome_category VARCHAR(12) NOT NULL,
    piece_count INTEGER NOT NULL,
    severity VARCHAR(8) NOT NULL,
    notes LONGTEXT,
    inspected_at DATETIME(6) NOT NULL,
    inspector_staff_no BIGINT NOT NULL,
    PRIMARY KEY (request_no, load_no, outcome_category),
    FOREIGN KEY (request_no, load_no)
        REFERENCES load_allocation (request_no, load_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (inspector_staff_no) REFERENCES staff (staff_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (outcome_category IN ('Acceptable', 'Cracked', 'Warped',
        'GlazeFault', 'Destroyed', 'Other')),
    CHECK (piece_count > 0),
    CHECK (severity IN ('None', 'Minor', 'Major', 'Total'))
) ENGINE=InnoDB;

CREATE TABLE collection_receipt (
    receipt_no BIGINT NOT NULL,
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    issued_by_staff_no BIGINT NOT NULL,
    issued_at DATETIME(6) NOT NULL,
    returned_piece_count INTEGER NOT NULL,
    amount_received DECIMAL(12,2) NOT NULL,
    payment_mode VARCHAR(10),
    external_reference VARCHAR(100),
    collector_name VARCHAR(120) NOT NULL,
    collector_phone VARCHAR(20) NOT NULL,
    collector_kind VARCHAR(16) NOT NULL,
    authorization_reference VARCHAR(100),
    acknowledgement LONGTEXT NOT NULL,
    status VARCHAR(10) NOT NULL,
    PRIMARY KEY (receipt_no),
    FOREIGN KEY (request_no, load_no) REFERENCES load_allocation (request_no, load_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (issued_by_staff_no) REFERENCES staff (staff_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (receipt_no > 0),
    CHECK (returned_piece_count >= 0),
    CHECK (amount_received >= 0),
    CHECK (returned_piece_count > 0 OR amount_received > 0),
    CHECK (payment_mode IS NULL OR payment_mode IN ('Cash', 'UPI', 'Card', 'Bank')),
    CHECK (amount_received = 0 OR payment_mode IS NOT NULL),
    CHECK (collector_kind IN ('Artisan', 'Family', 'Representative')),
    CHECK (collector_kind = 'Artisan' OR authorization_reference IS NOT NULL),
    CHECK (status IN ('Issued', 'Completed', 'Disputed', 'Void'))
) ENGINE=InnoDB;

CREATE TABLE facility_contact (
    facility_code VARCHAR(16) NOT NULL,
    contact_number VARCHAR(20) NOT NULL,
    PRIMARY KEY (facility_code, contact_number),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE staff_role (
    staff_no BIGINT NOT NULL,
    role_name VARCHAR(12) NOT NULL,
    PRIMARY KEY (staff_no, role_name),
    FOREIGN KEY (staff_no) REFERENCES staff (staff_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CHECK (role_name IN ('Coordinator', 'Operator', 'Inspector', 'Cashier'))
) ENGINE=InnoDB;

CREATE TABLE artisan_contact (
    artisan_no BIGINT NOT NULL,
    contact_number VARCHAR(20) NOT NULL,
    PRIMARY KEY (artisan_no, contact_number),
    FOREIGN KEY (artisan_no) REFERENCES artisan (artisan_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE batch_surface_material (
    batch_no BIGINT NOT NULL,
    material_name VARCHAR(100) NOT NULL,
    PRIMARY KEY (batch_no, material_name),
    FOREIGN KEY (batch_no) REFERENCES pottery_batch (batch_no)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE outcome_photo (
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    outcome_category VARCHAR(12) NOT NULL,
    photo_ref VARCHAR(240) NOT NULL,
    PRIMARY KEY (request_no, load_no, outcome_category, photo_ref),
    FOREIGN KEY (request_no, load_no, outcome_category)
        REFERENCES outcome_record (request_no, load_no, outcome_category)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

PREPARE fc_create_index FROM 'CREATE UNIQUE INDEX uq_open_request_per_batch ON firing_request
    ((CASE WHEN status IN (''Submitted'',''Queued'',''PartlyAllocated'',''FullyAllocated'')
           THEN batch_no ELSE NULL END))';
EXECUTE fc_create_index;
DEALLOCATE PREPARE fc_create_index;

PREPARE fc_create_index FROM 'CREATE UNIQUE INDEX uq_live_shelf_zone ON load_allocation
    (load_no, (CASE WHEN status <> ''Cancelled'' THEN shelf_zone ELSE NULL END))';
EXECUTE fc_create_index;
DEALLOCATE PREPARE fc_create_index;

DELIMITER $$
CREATE PROCEDURE fc_assert_business_rules()
BEGIN
    IF EXISTS (SELECT 1 FROM facility f WHERE f.status = 'Active' AND (
        NOT EXISTS (SELECT 1 FROM staff s WHERE s.facility_code = f.facility_code)
        OR NOT EXISTS (SELECT 1 FROM kiln k WHERE k.facility_code = f.facility_code)
        OR NOT EXISTS (SELECT 1 FROM firing_profile p WHERE p.facility_code = f.facility_code))) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Active facility needs staff, kiln and profile';
    END IF;
    IF EXISTS (SELECT 1 FROM staff s WHERE NOT EXISTS
        (SELECT 1 FROM staff_role r WHERE r.staff_no = s.staff_no)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Staff member needs at least one role';
    END IF;
    IF EXISTS (SELECT 1 FROM firing_load l WHERE
        NOT EXISTS (SELECT 1 FROM load_allocation a WHERE a.load_no = l.load_no)
        OR (l.status <> 'Cancelled' AND NOT EXISTS (SELECT 1 FROM load_allocation a
            WHERE a.load_no = l.load_no AND a.status <> 'Cancelled'))) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Load needs retained allocation and live allocation when active';
    END IF;
    IF EXISTS (SELECT 1 FROM firing_load l JOIN kiln k USING (kiln_no)
        JOIN firing_profile p USING (profile_code) JOIN staff s ON s.staff_no = l.coordinator_staff_no
        WHERE k.facility_code <> p.facility_code OR k.facility_code <> s.facility_code
           OR p.target_peak_c > k.max_safe_temperature_c) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Load site/profile/temperature mismatch';
    END IF;
    IF EXISTS (SELECT 1 FROM load_allocation a JOIN firing_request q USING (request_no)
        JOIN firing_load l USING (load_no) WHERE q.profile_code <> l.profile_code) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Request and load profiles must match';
    END IF;
    IF EXISTS (SELECT 1 FROM firing_request q JOIN pottery_batch b USING (batch_no)
        WHERE q.requested_piece_count > b.original_piece_count
        OR (q.validator_staff_no IS NOT NULL AND NOT EXISTS
            (SELECT 1 FROM batch_surface_material m WHERE m.batch_no = q.batch_no))
        OR q.requested_piece_count < COALESCE((SELECT SUM(a.accepted_piece_count)
            FROM load_allocation a WHERE a.request_no = q.request_no AND a.status <> 'Cancelled'), 0)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Batch/material/request quantity rule failed';
    END IF;
    IF EXISTS (SELECT 1 FROM load_allocation a JOIN firing_request q USING (request_no)
        WHERE a.status <> 'Cancelled' AND (q.validator_staff_no IS NULL
            OR q.status IN ('Submitted','Queued','Cancelled'))) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocation requires validation and allocated request state';
    END IF;
    IF EXISTS (SELECT 1 FROM firing_load l JOIN kiln k USING (kiln_no)
        WHERE k.usable_shelf_area_m2 < COALESCE((SELECT SUM(a.occupied_shelf_area_m2)
            FROM load_allocation a WHERE a.load_no = l.load_no AND a.status <> 'Cancelled'),0)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Load shelf capacity exceeded';
    END IF;
    IF EXISTS (SELECT 1 FROM firing_run r JOIN firing_load l USING (load_no)
        JOIN kiln k USING (kiln_no) WHERE r.peak_temperature_c > k.max_safe_temperature_c
        OR (r.status = 'Started' AND l.status <> 'Firing')
        OR (r.status IN ('Completed','Aborted') AND l.status NOT IN ('Cooling','Closed'))) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Run/load state or temperature inconsistent';
    END IF;
    IF EXISTS (SELECT 1 FROM firing_load l WHERE l.status IN ('Firing','Cooling','Closed')
        AND NOT EXISTS (SELECT 1 FROM firing_run r WHERE r.load_no = l.load_no)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Load state requires its run';
    END IF;
    IF EXISTS (SELECT 1 FROM load_allocation a JOIN firing_load l USING (load_no)
        WHERE l.status IN ('Firing','Cooling','Closed') AND a.status <> 'Cancelled'
            AND (a.actual_loaded_piece_count IS NULL OR a.status='Reserved')) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reconcile loading before firing';
    END IF;
    IF EXISTS (SELECT 1 FROM load_allocation a WHERE
        COALESCE((SELECT SUM(o.piece_count) FROM outcome_record o
            WHERE (o.request_no,o.load_no)=(a.request_no,a.load_no)),0)
            > COALESCE(a.actual_loaded_piece_count,0)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Outcome count exceeds loaded quantity';
    END IF;
    IF EXISTS (SELECT 1 FROM outcome_record o LEFT JOIN firing_run r USING (load_no)
        WHERE r.ended_at IS NULL OR o.inspected_at < r.ended_at) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Inspection must follow run end';
    END IF;
    IF EXISTS (
        SELECT 1 FROM load_allocation a JOIN firing_load l USING (load_no)
        LEFT JOIN (SELECT request_no, load_no, SUM(piece_count) AS inspected,
            SUM(CASE WHEN outcome_category <> 'Destroyed' THEN piece_count END) AS returnable,
            MAX(inspected_at) AS last_inspection FROM outcome_record o
            GROUP BY request_no, load_no) o USING (request_no,load_no)
        LEFT JOIN (SELECT request_no, load_no, COUNT(*) AS events, SUM(returned_piece_count) AS returned,
            SUM(amount_received) AS paid, MIN(issued_at) AS first_receipt FROM collection_receipt c
            WHERE c.status <> 'Void' GROUP BY request_no, load_no) c USING (request_no,load_no)
        WHERE c.events > 0 AND (l.status NOT IN ('Cooling','Closed')
            OR NOT o.inspected <=> a.actual_loaded_piece_count
            OR c.first_receipt < o.last_inspection
            OR c.returned > COALESCE(o.returnable,0)
            OR (c.paid > 0 AND (a.final_charge_share IS NULL OR c.paid > a.final_charge_share)))
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Receipt exceeds returnable/charge or precedes complete inspection';
    END IF;
    IF EXISTS (SELECT 1 FROM firing_load l WHERE l.status = 'Closed' AND (
        l.final_run_charge IS NULL
        OR EXISTS (SELECT 1 FROM load_allocation a WHERE a.load_no=l.load_no
            AND a.status <> 'Cancelled' AND (a.actual_loaded_piece_count IS NULL
              OR a.final_charge_share IS NULL OR NOT a.actual_loaded_piece_count <=>
                (SELECT SUM(o.piece_count) FROM outcome_record o
                 WHERE (o.request_no,o.load_no)=(a.request_no,a.load_no))))
        OR NOT l.final_run_charge <=> l.rounding_adjustment +
            (SELECT SUM(a.final_charge_share) FROM load_allocation a
             WHERE a.load_no=l.load_no AND a.status <> 'Cancelled'))) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Closed load needs complete outcomes and reconciled charges';
    END IF;
    IF EXISTS (SELECT 1 FROM firing_request q WHERE q.status = 'Completed' AND (
        NOT q.requested_piece_count <=> (SELECT SUM(a.actual_loaded_piece_count)
            FROM load_allocation a JOIN firing_run r USING (load_no)
            WHERE a.request_no=q.request_no AND a.status <> 'Cancelled'
                AND r.status IN ('Completed','Aborted'))
        OR EXISTS (SELECT 1 FROM load_allocation a WHERE a.request_no=q.request_no
            AND a.status <> 'Cancelled' AND
            NOT COALESCE((SELECT SUM(c.returned_piece_count) FROM collection_receipt c
                WHERE (c.request_no,c.load_no)=(a.request_no,a.load_no) AND c.status <> 'Void'),0)
            <=> COALESCE((SELECT SUM(o.piece_count) FROM outcome_record o
                WHERE (o.request_no,o.load_no)=(a.request_no,a.load_no)
                  AND o.outcome_category <> 'Destroyed'),0)))) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Completed request requires firing and all returnable pieces collected';
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE PROCEDURE fc_authorize(IN who BIGINT, IN needed_role VARCHAR(32),
    IN site VARCHAR(16), IN event_at DATETIME(6))
BEGIN
    DECLARE msg VARCHAR(128);
    IF EXISTS (SELECT 1 FROM staff WHERE staff_no = who)
       AND NOT EXISTS (
          SELECT 1 FROM staff s JOIN staff_role r USING (staff_no)
          WHERE s.staff_no = who AND s.status = 'Active'
            AND s.facility_code = site AND r.role_name = needed_role
            AND s.employment_start_date <= DATE(event_at)
       ) THEN
        SET msg = CONCAT('Event requires active ',needed_role,' at the same facility');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg;
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE PROCEDURE fc_write_guard()
BEGIN
    IF NOT (IS_USED_LOCK(CONCAT(DATABASE(),'.writer')) <=> CONNECTION_ID()) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Use a checked FiringCircle write procedure';
    END IF;
END$$

CREATE TRIGGER fc_facility_insert BEFORE INSERT ON facility
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_facility_update BEFORE UPDATE ON facility
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_facility_delete BEFORE DELETE ON facility
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_staff_insert BEFORE INSERT ON staff
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_staff_update BEFORE UPDATE ON staff
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
    IF NOT NEW.facility_code <=> OLD.facility_code AND (
        EXISTS (SELECT 1 FROM firing_request WHERE validator_staff_no = OLD.staff_no)
        OR EXISTS (SELECT 1 FROM firing_load WHERE coordinator_staff_no = OLD.staff_no)
        OR EXISTS (SELECT 1 FROM firing_run WHERE operator_staff_no = OLD.staff_no)
        OR EXISTS (SELECT 1 FROM outcome_record WHERE inspector_staff_no = OLD.staff_no)
        OR EXISTS (SELECT 1 FROM collection_receipt WHERE issued_by_staff_no = OLD.staff_no)
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Preserve staff site in referenced history';
    END IF;
END$$

CREATE TRIGGER fc_staff_delete BEFORE DELETE ON staff
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_artisan_insert BEFORE INSERT ON artisan
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_artisan_update BEFORE UPDATE ON artisan
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_artisan_delete BEFORE DELETE ON artisan
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_kiln_insert BEFORE INSERT ON kiln
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_kiln_update BEFORE UPDATE ON kiln
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_kiln_delete BEFORE DELETE ON kiln
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_firing_profile_insert BEFORE INSERT ON firing_profile
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_firing_profile_update BEFORE UPDATE ON firing_profile
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
    IF NOT (NEW.profile_code <=> OLD.profile_code AND
            NEW.facility_code <=> OLD.facility_code AND
            NEW.profile_name <=> OLD.profile_name AND
            NEW.firing_stage <=> OLD.firing_stage AND
            NEW.atmosphere <=> OLD.atmosphere AND
            NEW.target_peak_c <=> OLD.target_peak_c AND
            NEW.ramp_schedule <=> OLD.ramp_schedule AND
            NEW.soak_minutes <=> OLD.soak_minutes AND
            NEW.cooling_requirement <=> OLD.cooling_requirement AND
            NEW.safety_notes <=> OLD.safety_notes) AND (
        EXISTS (SELECT 1 FROM firing_request WHERE profile_code = OLD.profile_code)
        OR EXISTS (SELECT 1 FROM firing_load WHERE profile_code = OLD.profile_code)
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Used profile is immutable; create a new version';
    END IF;
END$$

CREATE TRIGGER fc_firing_profile_delete BEFORE DELETE ON firing_profile
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_pottery_batch_insert BEFORE INSERT ON pottery_batch
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_pottery_batch_update BEFORE UPDATE ON pottery_batch
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_pottery_batch_delete BEFORE DELETE ON pottery_batch
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_firing_request_insert BEFORE INSERT ON firing_request
FOR EACH ROW
BEGIN
    DECLARE v_site VARCHAR(16);
    CALL fc_write_guard();
    IF NEW.validator_staff_no IS NOT NULL AND TRUE THEN
        SET v_site = (SELECT facility_code FROM firing_profile WHERE profile_code=NEW.profile_code);
        IF v_site IS NOT NULL THEN
            IF EXISTS (SELECT 1 FROM firing_profile WHERE profile_code=NEW.profile_code AND status <> 'Active') THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'New validation requires an active profile';
            END IF;
            CALL fc_authorize(NEW.validator_staff_no,'Coordinator',v_site,NEW.validated_at);
        END IF;
    END IF;
END$$

CREATE TRIGGER fc_firing_request_update BEFORE UPDATE ON firing_request
FOR EACH ROW
BEGIN
    DECLARE v_site VARCHAR(16);
    CALL fc_write_guard();
    IF NEW.validator_staff_no IS NOT NULL AND NOT (NEW.validator_staff_no <=> OLD.validator_staff_no AND NEW.validated_at <=> OLD.validated_at AND NEW.profile_code <=> OLD.profile_code AND NEW.validation_notes <=> OLD.validation_notes) THEN
        SET v_site = (SELECT facility_code FROM firing_profile WHERE profile_code=NEW.profile_code);
        IF v_site IS NOT NULL THEN
            IF EXISTS (SELECT 1 FROM firing_profile WHERE profile_code=NEW.profile_code AND status <> 'Active') THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'New validation requires an active profile';
            END IF;
            CALL fc_authorize(NEW.validator_staff_no,'Coordinator',v_site,NEW.validated_at);
        END IF;
    END IF;
END$$

CREATE TRIGGER fc_firing_request_delete BEFORE DELETE ON firing_request
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_firing_load_insert BEFORE INSERT ON firing_load
FOR EACH ROW
BEGIN
    DECLARE v_site VARCHAR(16);
    CALL fc_write_guard();
    IF TRUE THEN
        SET v_site = (SELECT facility_code FROM kiln WHERE kiln_no=NEW.kiln_no);
        IF v_site IS NOT NULL THEN
            IF EXISTS (SELECT 1 FROM firing_profile WHERE profile_code=NEW.profile_code AND status <> 'Active') THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'New/confirmed load requires an active profile';
            END IF;
            CALL fc_authorize(NEW.coordinator_staff_no,'Coordinator',v_site,NEW.planned_at);
        END IF;
    END IF;
END$$

CREATE TRIGGER fc_firing_load_update BEFORE UPDATE ON firing_load
FOR EACH ROW
BEGIN
    DECLARE v_site VARCHAR(16);
    CALL fc_write_guard();
    IF OLD.status='Closed' AND NOT (NEW.load_no <=> OLD.load_no AND
            NEW.kiln_no <=> OLD.kiln_no AND
            NEW.profile_code <=> OLD.profile_code AND
            NEW.coordinator_staff_no <=> OLD.coordinator_staff_no AND
            NEW.planned_at <=> OLD.planned_at AND
            NEW.confirmed_at <=> OLD.confirmed_at AND
            NEW.estimated_run_charge <=> OLD.estimated_run_charge AND
            NEW.final_run_charge <=> OLD.final_run_charge AND
            NEW.rounding_adjustment <=> OLD.rounding_adjustment AND
            NEW.status <=> OLD.status) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Closed load history is immutable';
    END IF;
    IF NOT (NEW.coordinator_staff_no <=> OLD.coordinator_staff_no AND NEW.kiln_no <=> OLD.kiln_no) OR (NEW.status='Confirmed' AND OLD.status <> NEW.status) THEN
        SET v_site = (SELECT facility_code FROM kiln WHERE kiln_no=NEW.kiln_no);
        IF v_site IS NOT NULL THEN
            IF EXISTS (SELECT 1 FROM firing_profile WHERE profile_code=NEW.profile_code AND status <> 'Active') THEN
                SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'New/confirmed load requires an active profile';
            END IF;
            CALL fc_authorize(NEW.coordinator_staff_no,'Coordinator',v_site,NEW.planned_at);
        END IF;
    END IF;
END$$

CREATE TRIGGER fc_firing_load_delete BEFORE DELETE ON firing_load
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
    IF OLD.status='Closed' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Closed load history is immutable';
    END IF;
END$$

CREATE TRIGGER fc_load_allocation_insert BEFORE INSERT ON load_allocation
FOR EACH ROW
BEGIN
    DECLARE v_state VARCHAR(16);
    CALL fc_write_guard();
    SET v_state = (SELECT status FROM firing_load WHERE load_no=NEW.load_no);
    IF v_state='Closed' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Closed allocation history is immutable';
    END IF;
    IF v_state <> 'Forming' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No new allocation after confirmation';
    END IF;
END$$

CREATE TRIGGER fc_load_allocation_update BEFORE UPDATE ON load_allocation
FOR EACH ROW
BEGIN
    DECLARE v_state VARCHAR(16);
    CALL fc_write_guard();
    SET v_state = (SELECT status FROM firing_load WHERE load_no=NEW.load_no);
    IF v_state='Closed' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Closed allocation history is immutable';
    END IF;
    IF NOT (NEW.request_no <=> OLD.request_no AND NEW.load_no <=> OLD.load_no) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocation identity is immutable';
    END IF;
    IF v_state <> 'Forming' AND (
        NEW.accepted_piece_count > OLD.accepted_piece_count
        OR NEW.occupied_shelf_area_m2 > OLD.occupied_shelf_area_m2
        OR NOT (NEW.shelf_zone <=> OLD.shelf_zone)
        OR (OLD.status='Cancelled' AND NEW.status <> 'Cancelled')) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Confirmed reservation cannot increase or move';
    END IF;
    IF v_state IN ('Firing','Cooling') AND NOT (NEW.accepted_piece_count <=> OLD.accepted_piece_count AND NEW.actual_loaded_piece_count <=> OLD.actual_loaded_piece_count AND NEW.occupied_shelf_area_m2 <=> OLD.occupied_shelf_area_m2) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loading quantities freeze when firing starts';
    END IF;
END$$

CREATE TRIGGER fc_load_allocation_delete BEFORE DELETE ON load_allocation
FOR EACH ROW
BEGIN
    DECLARE v_state VARCHAR(16);
    CALL fc_write_guard();
    SET v_state = (SELECT status FROM firing_load WHERE load_no=OLD.load_no);
    IF v_state='Closed' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Closed allocation history is immutable';
    END IF;
END$$

CREATE TRIGGER fc_firing_run_insert BEFORE INSERT ON firing_run
FOR EACH ROW
BEGIN
    DECLARE v_site VARCHAR(16);
    CALL fc_write_guard();
    IF NOT EXISTS (SELECT 1 FROM firing_run WHERE load_no=NEW.load_no)
        AND EXISTS (SELECT 1 FROM firing_load WHERE load_no=NEW.load_no AND status <> 'Confirmed') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Run must start from a confirmed load';
    END IF;
    IF TRUE THEN
        SET v_site = (SELECT k.facility_code FROM firing_load l
            JOIN kiln k USING (kiln_no) WHERE l.load_no=NEW.load_no);
        IF v_site IS NOT NULL THEN
            CALL fc_authorize(NEW.operator_staff_no,'Operator',v_site,NEW.safety_approved_at);
        END IF;
    END IF;
END$$

CREATE TRIGGER fc_firing_run_update BEFORE UPDATE ON firing_run
FOR EACH ROW
BEGIN
    DECLARE v_site VARCHAR(16);
    CALL fc_write_guard();
    IF NOT (NEW.run_no <=> OLD.run_no AND
            NEW.load_no <=> OLD.load_no AND
            NEW.operator_staff_no <=> OLD.operator_staff_no AND
            NEW.safety_approved_at <=> OLD.safety_approved_at AND
            NEW.started_at <=> OLD.started_at AND
            NEW.ended_at <=> OLD.ended_at AND
            NEW.peak_temperature_c <=> OLD.peak_temperature_c AND
            NEW.actual_soak_minutes <=> OLD.actual_soak_minutes AND
            NEW.actual_atmosphere <=> OLD.actual_atmosphere AND
            NEW.energy_consumed_kwh <=> OLD.energy_consumed_kwh AND
            NEW.variance_notes <=> OLD.variance_notes AND
            NEW.status <=> OLD.status) AND EXISTS
        (SELECT 1 FROM firing_load WHERE load_no=OLD.load_no AND status='Closed') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Closed run history is immutable';
    END IF;
    IF NOT (NEW.operator_staff_no <=> OLD.operator_staff_no AND NEW.safety_approved_at <=> OLD.safety_approved_at) THEN
        SET v_site = (SELECT k.facility_code FROM firing_load l
            JOIN kiln k USING (kiln_no) WHERE l.load_no=NEW.load_no);
        IF v_site IS NOT NULL THEN
            CALL fc_authorize(NEW.operator_staff_no,'Operator',v_site,NEW.safety_approved_at);
        END IF;
    END IF;
END$$

CREATE TRIGGER fc_firing_run_delete BEFORE DELETE ON firing_run
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_outcome_record_insert BEFORE INSERT ON outcome_record
FOR EACH ROW
BEGIN
    DECLARE v_site VARCHAR(16);
    DECLARE v_state VARCHAR(16);
    CALL fc_write_guard();
    SET v_state = (SELECT status FROM firing_load WHERE load_no=NEW.load_no);
    IF EXISTS (SELECT 1 FROM load_allocation WHERE request_no=NEW.request_no AND load_no=NEW.load_no) THEN
        IF v_state='Closed' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Closed inspection history is immutable';
        END IF;
        IF v_state <> 'Cooling' THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Inspect only after run completion and cooling clearance';
        END IF;
        SET v_site = (SELECT k.facility_code FROM firing_load l
                JOIN kiln k USING (kiln_no) WHERE l.load_no=NEW.load_no);
        CALL fc_authorize(NEW.inspector_staff_no,'Inspector',v_site,NEW.inspected_at);
    END IF;
END$$

CREATE TRIGGER fc_outcome_record_update BEFORE UPDATE ON outcome_record
FOR EACH ROW
BEGIN
    DECLARE v_site VARCHAR(16);
    DECLARE v_state VARCHAR(16);
    CALL fc_write_guard();
    SET v_state = (SELECT status FROM firing_load WHERE load_no=NEW.load_no);
    IF v_state='Closed' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Closed inspection history is immutable';
    END IF;
    IF v_state <> 'Cooling' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Inspect only after run completion and cooling clearance';
    END IF;
    SET v_site = (SELECT k.facility_code FROM firing_load l
            JOIN kiln k USING (kiln_no) WHERE l.load_no=NEW.load_no);
    CALL fc_authorize(NEW.inspector_staff_no,'Inspector',v_site,NEW.inspected_at);
END$$

CREATE TRIGGER fc_outcome_record_delete BEFORE DELETE ON outcome_record
FOR EACH ROW
BEGIN
    DECLARE v_state VARCHAR(16);
    CALL fc_write_guard();
    SET v_state = (SELECT status FROM firing_load WHERE load_no=OLD.load_no);
    IF v_state='Closed' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Closed inspection history is immutable';
    END IF;
END$$

CREATE TRIGGER fc_collection_receipt_insert BEFORE INSERT ON collection_receipt
FOR EACH ROW
BEGIN
    DECLARE v_site VARCHAR(16);
    CALL fc_write_guard();
    SET v_site = (SELECT k.facility_code FROM firing_load l
            JOIN kiln k USING (kiln_no) WHERE l.load_no=NEW.load_no);
    IF v_site IS NOT NULL THEN
        CALL fc_authorize(NEW.issued_by_staff_no,'Cashier',v_site,NEW.issued_at);
    END IF;
END$$

CREATE TRIGGER fc_collection_receipt_update BEFORE UPDATE ON collection_receipt
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
    IF NOT (NEW.status='Void' AND OLD.status <> 'Void' AND (NEW.receipt_no <=> OLD.receipt_no AND
            NEW.request_no <=> OLD.request_no AND
            NEW.load_no <=> OLD.load_no AND
            NEW.issued_by_staff_no <=> OLD.issued_by_staff_no AND
            NEW.issued_at <=> OLD.issued_at AND
            NEW.returned_piece_count <=> OLD.returned_piece_count AND
            NEW.amount_received <=> OLD.amount_received AND
            NEW.payment_mode <=> OLD.payment_mode AND
            NEW.external_reference <=> OLD.external_reference AND
            NEW.collector_name <=> OLD.collector_name AND
            NEW.collector_phone <=> OLD.collector_phone AND
            NEW.collector_kind <=> OLD.collector_kind AND
            NEW.authorization_reference <=> OLD.authorization_reference AND
            NEW.acknowledgement <=> OLD.acknowledgement)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Receipt correction requires void and reissue';
    END IF;
END$$

CREATE TRIGGER fc_collection_receipt_delete BEFORE DELETE ON collection_receipt
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Void and reissue receipts; do not delete';
END$$

CREATE TRIGGER fc_facility_contact_insert BEFORE INSERT ON facility_contact
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_facility_contact_update BEFORE UPDATE ON facility_contact
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_facility_contact_delete BEFORE DELETE ON facility_contact
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_staff_role_insert BEFORE INSERT ON staff_role
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_staff_role_update BEFORE UPDATE ON staff_role
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_staff_role_delete BEFORE DELETE ON staff_role
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_artisan_contact_insert BEFORE INSERT ON artisan_contact
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_artisan_contact_update BEFORE UPDATE ON artisan_contact
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_artisan_contact_delete BEFORE DELETE ON artisan_contact
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_batch_surface_material_insert BEFORE INSERT ON batch_surface_material
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_batch_surface_material_update BEFORE UPDATE ON batch_surface_material
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_batch_surface_material_delete BEFORE DELETE ON batch_surface_material
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_outcome_photo_insert BEFORE INSERT ON outcome_photo
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_outcome_photo_update BEFORE UPDATE ON outcome_photo
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

CREATE TRIGGER fc_outcome_photo_delete BEFORE DELETE ON outcome_photo
FOR EACH ROW
BEGIN
    CALL fc_write_guard();
END$$

DELIMITER ;

DELIMITER $$
CREATE PROCEDURE fc_seed()
BEGIN
    DECLARE v_lock INT DEFAULT 0;
    DECLARE v_safe BOOL DEFAULT @@SESSION.sql_safe_updates;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET SESSION sql_safe_updates = v_safe;
        IF v_lock = 1 THEN DO RELEASE_LOCK(CONCAT(DATABASE(),'.writer')); END IF;
        RESIGNAL;
    END;
    SET v_lock = GET_LOCK(CONCAT(DATABASE(),'.writer'),10);
    IF COALESCE(v_lock,0) <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Writer lock unavailable';
    END IF;
    SET SESSION sql_safe_updates = 0;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    START TRANSACTION;
    INSERT INTO facility
        (facility_code, name, address_line, city, state, postal_code, opening_date, status)
    VALUES
        ('FC-KH', 'Khurja Shared Kiln Centre', 'Potters Lane', 'Khurja',
         'Uttar Pradesh', '203131', '2022-04-01', 'Active'),
        ('FC-PT', 'Patiala Pottery Facility', 'Craft Court', 'Patiala',
         'Punjab', '147001', '2023-05-15', 'Active');

    INSERT INTO staff
        (staff_no, facility_code, given_name, family_name, phone, employment_start_date, status)
    VALUES
        (101, 'FC-KH', 'Noor', 'Bedi', '+91-0000000101', '2022-04-05', 'Active'),
        (102, 'FC-KH', 'Rohit', 'Saini', '+91-0000000102', '2022-07-11', 'Active'),
        (103, 'FC-PT', 'Sana', 'Mir', '+91-0000000103', '2023-05-18', 'Active'),
        (104, 'FC-KH', 'Arjun', 'Singh', '+91-0000000104', '2023-02-02', 'Active');

    INSERT INTO staff_role (staff_no, role_name) VALUES
        (101, 'Coordinator'), (101, 'Inspector'),
        (102, 'Operator'), (102, 'Cashier'),
        (103, 'Coordinator'), (103, 'Operator'), (103, 'Inspector'), (103, 'Cashier'),
        (104, 'Inspector'), (104, 'Cashier');

    INSERT INTO artisan
        (artisan_no, given_name, family_name, address_line, city, state, postal_code,
         craft_speciality, joined_on, status)
    VALUES
        (11, 'Meera', 'Pal', 'Ceramics Row', 'Khurja', 'Uttar Pradesh',
         '203131', 'Wheel-thrown cups', '2024-03-01', 'Active'),
        (12, 'Harjit', 'Kaur', 'Clay Market', 'Patiala', 'Punjab',
         '147001', 'Glazed bowls', '2024-09-10', 'Active'),
        (13, 'Isha', NULL, 'Craft Lane', 'Patiala', 'Punjab',
         '147001', NULL, '2026-10-27', 'Active'),
        (14, 'Kabir', 'Dutt', 'Studio Lane', 'Khurja', 'Uttar Pradesh',
         '203131', 'Planters', '2025-02-01', 'Active');

    INSERT INTO kiln
        (kiln_no, facility_code, label, kiln_type, energy_source, chamber_capacity_m3,
         usable_shelf_area_m2, max_safe_temperature_c, commissioned_on, status)
    VALUES
        (201, 'FC-KH', 'K-01', 'Electric top-loading', 'Electric',
         0.850, 1.6000, 1220.0, '2022-03-30', 'Available'),
        (202, 'FC-PT', 'K-01', 'Electric front-loading', 'Electric',
         1.200, 2.1000, 1250.0, '2023-05-12', 'Available');

    INSERT INTO firing_profile
        (profile_code, facility_code, profile_name, firing_stage, atmosphere,
         target_peak_c, ramp_schedule, soak_minutes, cooling_requirement, safety_notes, status)
    VALUES
        ('KH-B01', 'FC-KH', 'Earthenware bisque', 'Bisque', 'Oxidation',
         980.0, 'Approved bisque ramp', 20, 'Cool to room temperature',
         'Check that ware is dry', 'Active'),
        ('PT-G01', 'FC-PT', 'Stoneware glaze', 'Glaze', 'Oxidation',
         1140.0, 'Approved stoneware glaze ramp', 30, 'Cool to room temperature',
         'Check clearance between pieces', 'Active'),
        ('KH-G01', 'FC-KH', 'Earthenware glaze', 'Glaze', 'Oxidation',
         1060.0, 'Approved earthenware glaze ramp', 15, 'Cool to room temperature',
         NULL, 'Active');

    INSERT INTO pottery_batch
        (batch_no, artisan_no, prepared_on, product_type, clay_body, original_piece_count,
         max_length_cm, max_width_cm, max_height_cm, estimated_shelf_area_m2,
         handling_notes, status)
    VALUES
        (301, 11, '2026-10-17', 'Cups', 'Red earthenware', 12,
         9.00, 8.00, 10.00, 0.3200, 'Keep upright', 'InProcess'),
        (302, 12, '2026-10-18', 'Bowls', 'Stoneware', 8,
         16.00, 16.00, 7.00, 0.3800, 'No stacking', 'Closed'),
        (303, 14, '2026-10-19', 'Planters', 'Red earthenware', 6,
         18.00, 18.00, 12.00, 0.3600, NULL, 'InProcess'),
        (304, 11, '2026-11-06', 'Tiles', 'Red earthenware', 6,
         12.00, 12.00, 1.00, 0.1100, 'Keep flat', 'Prepared');

    INSERT INTO batch_surface_material (batch_no, material_name) VALUES
        (301, 'Iron slip'), (301, 'Clear earthenware glaze'),
        (302, 'Blue stoneware glaze'), (303, 'Clear earthenware glaze'), (304, 'Unglazed');

    INSERT INTO firing_request
        (request_no, batch_no, profile_code, submitted_at, required_by, requested_piece_count,
         estimated_shelf_area_m2, priority, special_instructions, validator_staff_no,
         validated_at, validation_notes, status)
    VALUES
        (401, 301, 'KH-B01', '2026-10-18 09:00', '2026-10-23 18:00', 12,
         0.3200, 'Normal', NULL, 101, '2026-10-18 10:00', 'Dry ware declared', 'Completed'),
        (402, 302, 'PT-G01', '2026-10-23 09:30', '2026-10-28 18:00', 8,
         0.3800, 'Normal', 'Keep glaze surfaces clear', 103,
         '2026-10-23 11:00', 'Profile and finish checked', 'Completed'),
        (403, 303, 'KH-G01', '2026-11-05 09:00', '2026-11-09 18:00', 6,
         0.3600, 'Urgent', NULL, 101, '2026-11-05 10:00', 'Glaze checked', 'FullyAllocated'),
        (404, 301, 'KH-G01', '2026-11-06 09:00', NULL, 10,
         0.2800, 'Normal', 'Acceptable bisque pieces only', NULL, NULL, NULL, 'Submitted'),
        (405, 302, 'PT-G01', '2026-10-19 09:00', NULL, 8,
         0.3800, 'Normal', 'Withdrawn before validation', NULL, NULL, NULL, 'Cancelled'),
        (406, 303, 'KH-B01', '2026-10-19 11:00', '2026-10-23 18:00', 6,
         0.3600, 'Normal', NULL, 101, '2026-10-19 12:00', 'Dry ware declared', 'Completed');

    INSERT INTO firing_load
        (load_no, kiln_no, profile_code, coordinator_staff_no, planned_at, confirmed_at,
         estimated_run_charge, final_run_charge, status)
    VALUES
        (501, 201, 'KH-B01', 101, '2026-10-20 09:00', NULL,
         600.00, 600.00, 'Forming'),
        (502, 202, 'PT-G01', 103, '2026-10-25 09:00', NULL,
         550.00, 560.00, 'Forming'),
        (503, 201, 'KH-G01', 101, '2026-11-08 14:00', NULL, 250.00, NULL, 'Forming');

    INSERT INTO load_allocation
        (request_no, load_no, accepted_piece_count, actual_loaded_piece_count,
         shelf_zone, occupied_shelf_area_m2, allocated_at, quoted_charge_share,
         final_charge_share, status)
    VALUES
        (401, 501, 12, 12, 'Upper-A', 0.3200, '2026-10-19 14:00', 400.00, 400.00, 'Loaded'),
        (406, 501, 6, 6, 'Lower-A', 0.3600, '2026-10-19 14:30', 200.00, 200.00, 'Loaded'),
        (402, 502, 8, 8, 'Centre-A', 0.3800, '2026-10-24 14:00', 550.00, 560.00, 'Loaded'),
        (403, 503, 6, NULL, 'Upper-A', 0.3600, '2026-11-05 15:00', 250.00, NULL, 'Reserved');

    UPDATE firing_load SET status = 'Confirmed', confirmed_at = '2026-10-19 16:00' WHERE load_no = 501;
    UPDATE firing_load SET status = 'Confirmed', confirmed_at = '2026-10-24 17:00' WHERE load_no = 502;

    INSERT INTO firing_run
        (run_no, load_no, operator_staff_no, safety_approved_at, started_at, ended_at,
         peak_temperature_c, actual_soak_minutes, actual_atmosphere, energy_consumed_kwh,
         variance_notes, status)
    VALUES
        (601, 501, 102, '2026-10-20 08:40', '2026-10-20 09:00', '2026-10-20 17:00',
         980.0, 20, 'Oxidation', 24.600, NULL, 'Completed'),
        (602, 502, 103, '2026-10-25 08:40', '2026-10-25 09:00', '2026-10-25 18:00',
         1138.0, 30, 'Oxidation', 31.200, 'Peak 2 C below target', 'Completed');

    UPDATE firing_load SET status = 'Cooling' WHERE load_no IN (501,502);
    UPDATE load_allocation SET status = 'Ready' WHERE load_no IN (501,502);

    INSERT INTO outcome_record
        (request_no, load_no, outcome_category, piece_count, severity, notes,
         inspected_at, inspector_staff_no)
    VALUES
        (401, 501, 'Acceptable', 10, 'None', NULL, '2026-10-21 10:00', 104),
        (401, 501, 'Cracked', 1, 'Minor', 'Surface crack', '2026-10-21 10:03', 104),
        (401, 501, 'Destroyed', 1, 'Total', 'Collapsed during firing', '2026-10-21 10:06', 104),
        (406, 501, 'Acceptable', 6, 'None', NULL, '2026-10-21 10:20', 101),
        (402, 502, 'Acceptable', 7, 'None', NULL, '2026-10-26 11:00', 103),
        (402, 502, 'GlazeFault', 1, 'Minor', 'Pinholes', '2026-10-26 11:03', 103);

    INSERT INTO collection_receipt
        (receipt_no, request_no, load_no, issued_by_staff_no, issued_at, returned_piece_count,
         amount_received, payment_mode, external_reference, collector_name, collector_phone,
         collector_kind, authorization_reference, acknowledgement, status)
    VALUES
        (701, 401, 501, 104, '2026-10-21 14:00', 6, 250.00, 'UPI', 'DEMO-701',
         'Meera Pal', '+91-0000000011', 'Artisan', NULL, 'Received six cups', 'Completed'),
        (702, 401, 501, 104, '2026-10-22 12:00', 5, 150.00, 'Cash', NULL,
         'Dev Pal', '+91-0000000092', 'Family', 'AUTH-702',
         'Received remaining five cups', 'Completed'),
        (703, 402, 502, 103, '2026-10-26 16:00', 8, 560.00, 'Card', 'DEMO-703',
         'Harjit Kaur', '+91-0000000012', 'Artisan', NULL, 'Received eight bowls', 'Completed'),
        (704, 406, 501, 102, '2026-10-21 15:00', 6, 200.00, 'UPI', 'DEMO-704',
         'Kabir Dutt', '+91-0000000014', 'Artisan', NULL, 'Received six planters', 'Completed');

    INSERT INTO facility_contact (facility_code, contact_number) VALUES
        ('FC-KH', '+91-0000000201'), ('FC-KH', '+91-0000000203'), ('FC-PT', '+91-0000000202');

    INSERT INTO artisan_contact (artisan_no, contact_number) VALUES
        (11, '+91-0000000011'), (11, '+91-0000000092'),
        (12, '+91-0000000012'), (13, '+91-0000000013'), (14, '+91-0000000014');

    INSERT INTO outcome_photo (request_no, load_no, outcome_category, photo_ref) VALUES
        (401, 501, 'Cracked', 'sample/401-501-cracked-detail.jpg'),
        (401, 501, 'Cracked', 'sample/401-501-cracked-overview.jpg'),
        (402, 502, 'GlazeFault', 'sample/402-502-glaze-fault.jpg');

    UPDATE load_allocation SET status = 'Collected' WHERE load_no IN (501,502);
    UPDATE firing_load SET status = 'Closed' WHERE load_no IN (501,502);
    CALL fc_assert_business_rules();
    COMMIT;
    SET SESSION sql_safe_updates = v_safe;
    DO RELEASE_LOCK(CONCAT(DATABASE(),'.writer'));
END$$
DELIMITER ;
CALL fc_seed();

SELECT c.table_name, c.column_count AS `columns`, k.pk_count, k.fk_count
FROM (
    SELECT table_name, COUNT(*) AS column_count
    FROM information_schema.columns WHERE table_schema = DATABASE()
    GROUP BY table_name
) c JOIN (
    SELECT table_name, SUM(constraint_type='PRIMARY KEY') AS pk_count,
           SUM(constraint_type='FOREIGN KEY') AS fk_count
    FROM information_schema.table_constraints WHERE table_schema = DATABASE()
    GROUP BY table_name
) k USING (table_name)
ORDER BY c.table_name;

SELECT 'artisan' AS table_name, COUNT(*) AS row_count FROM artisan
UNION ALL SELECT 'artisan_contact', COUNT(*) FROM artisan_contact
UNION ALL SELECT 'batch_surface_material', COUNT(*) FROM batch_surface_material
UNION ALL SELECT 'collection_receipt', COUNT(*) FROM collection_receipt
UNION ALL SELECT 'facility', COUNT(*) FROM facility
UNION ALL SELECT 'facility_contact', COUNT(*) FROM facility_contact
UNION ALL SELECT 'firing_load', COUNT(*) FROM firing_load
UNION ALL SELECT 'firing_profile', COUNT(*) FROM firing_profile
UNION ALL SELECT 'firing_request', COUNT(*) FROM firing_request
UNION ALL SELECT 'firing_run', COUNT(*) FROM firing_run
UNION ALL SELECT 'kiln', COUNT(*) FROM kiln
UNION ALL SELECT 'load_allocation', COUNT(*) FROM load_allocation
UNION ALL SELECT 'outcome_photo', COUNT(*) FROM outcome_photo
UNION ALL SELECT 'outcome_record', COUNT(*) FROM outcome_record
UNION ALL SELECT 'pottery_batch', COUNT(*) FROM pottery_batch
UNION ALL SELECT 'staff', COUNT(*) FROM staff
UNION ALL SELECT 'staff_role', COUNT(*) FROM staff_role
ORDER BY table_name;

SELECT q.request_no, CONCAT_WS(' ', a.given_name, a.family_name) AS artisan,
       b.product_type AS product, q.status AS request_status, x.load_no, r.run_no
FROM firing_request AS q
JOIN pottery_batch AS b ON b.batch_no = q.batch_no
JOIN artisan AS a ON a.artisan_no = b.artisan_no
LEFT JOIN load_allocation AS x ON x.request_no = q.request_no
LEFT JOIN firing_run AS r ON r.load_no = x.load_no
ORDER BY q.request_no, x.load_no;

SELECT x.request_no, x.load_no, x.actual_loaded_piece_count AS loaded,
       o.inspected, o.returnable, COALESCE(p.returned, 0) AS returned,
       COALESCE(p.paid_inr, 0) AS paid_inr,
       x.final_charge_share - COALESCE(p.paid_inr, 0) AS balance_inr
FROM load_allocation AS x
LEFT JOIN (
    SELECT request_no, load_no, SUM(piece_count) AS inspected,
           SUM(CASE WHEN outcome_category <> 'Destroyed' THEN piece_count ELSE 0 END)
               AS returnable
    FROM outcome_record GROUP BY request_no, load_no) AS o USING (request_no, load_no)
LEFT JOIN (
    SELECT request_no, load_no, SUM(returned_piece_count) AS returned,
           SUM(amount_received) AS paid_inr
    FROM collection_receipt WHERE status <> 'Void' GROUP BY request_no, load_no
) AS p USING (request_no, load_no)
ORDER BY x.request_no, x.load_no;

SELECT p.receipt_no, p.load_no, v.given_name AS validator,
       c.given_name AS coordinator, s.given_name AS operator, i.given_name AS inspector,
       t.given_name AS issuer
FROM collection_receipt AS p
JOIN firing_request AS q ON q.request_no = p.request_no
JOIN staff AS v ON v.staff_no = q.validator_staff_no
JOIN firing_load AS l ON l.load_no = p.load_no
JOIN staff AS c ON c.staff_no = l.coordinator_staff_no
JOIN firing_run AS r ON r.load_no = p.load_no
JOIN staff AS s ON s.staff_no = r.operator_staff_no
JOIN outcome_record AS o ON (o.request_no, o.load_no) = (p.request_no, p.load_no)
                        AND o.outcome_category = 'Acceptable'
JOIN staff AS i ON i.staff_no = o.inspector_staff_no
JOIN staff AS t ON t.staff_no = p.issued_by_staff_no
ORDER BY p.receipt_no;

SELECT 'Active facility children' AS business_rule, COUNT(*) AS violations
FROM facility f WHERE f.status = 'Active' AND (
    NOT EXISTS (SELECT 1 FROM staff s WHERE s.facility_code = f.facility_code)
    OR NOT EXISTS (SELECT 1 FROM kiln k WHERE k.facility_code = f.facility_code)
    OR NOT EXISTS (SELECT 1 FROM firing_profile p WHERE p.facility_code = f.facility_code))
UNION ALL
SELECT 'Every staff member has a role', COUNT(*) FROM staff s
WHERE NOT EXISTS (SELECT 1 FROM staff_role r WHERE r.staff_no = s.staff_no)
UNION ALL
SELECT 'Each load has required allocations', COUNT(*) FROM firing_load l
WHERE NOT EXISTS (SELECT 1 FROM load_allocation x WHERE x.load_no = l.load_no)
   OR (l.status <> 'Cancelled' AND NOT EXISTS (
       SELECT 1 FROM load_allocation x WHERE x.load_no = l.load_no
           AND x.status <> 'Cancelled'))
UNION ALL
SELECT 'Compatible load profile and kiln', COUNT(*)
FROM firing_load l JOIN firing_profile p USING (profile_code) JOIN kiln k USING (kiln_no)
WHERE p.facility_code <> k.facility_code OR p.target_peak_c > k.max_safe_temperature_c
UNION ALL
SELECT 'Request profile matches allocated load', COUNT(*) FROM load_allocation x
JOIN firing_request q USING (request_no) JOIN firing_load l USING (load_no)
WHERE x.status <> 'Cancelled' AND q.profile_code <> l.profile_code
UNION ALL
SELECT 'Validated batch has declared material', COUNT(*) FROM firing_request q
WHERE q.validator_staff_no IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM batch_surface_material m WHERE m.batch_no = q.batch_no)
UNION ALL
SELECT 'Allocation does not exceed request', COUNT(*) FROM firing_request q
JOIN pottery_batch b USING (batch_no)
WHERE q.requested_piece_count > b.original_piece_count
   OR q.requested_piece_count < COALESCE((SELECT SUM(x.accepted_piece_count)
       FROM load_allocation x WHERE x.request_no = q.request_no AND x.status <> 'Cancelled'), 0)
UNION ALL
SELECT 'Shelf area and exclusive zone limits', COUNT(*) FROM firing_load l
JOIN kiln k USING (kiln_no) WHERE k.usable_shelf_area_m2 < COALESCE((
    SELECT SUM(x.occupied_shelf_area_m2) FROM load_allocation x
    WHERE x.load_no = l.load_no AND x.status <> 'Cancelled'), 0)
OR EXISTS (SELECT 1 FROM load_allocation x WHERE x.load_no = l.load_no
    AND x.status <> 'Cancelled' GROUP BY x.shelf_zone HAVING COUNT(*) > 1)
UNION ALL
SELECT 'Staff roles and facilities in sample', COUNT(*) FROM (
    SELECT l.coordinator_staff_no AS staff_no, k.facility_code, 'Coordinator' AS role_name
    FROM firing_load l JOIN kiln k USING (kiln_no)
    UNION ALL
    SELECT r.operator_staff_no, k.facility_code, 'Operator'
    FROM firing_run r JOIN firing_load l USING (load_no) JOIN kiln k USING (kiln_no)
    UNION ALL
    SELECT o.inspector_staff_no, k.facility_code, 'Inspector'
    FROM outcome_record o JOIN firing_load l USING (load_no) JOIN kiln k USING (kiln_no)
    UNION ALL
    SELECT p.issued_by_staff_no, k.facility_code, 'Cashier'
    FROM collection_receipt p JOIN firing_load l USING (load_no) JOIN kiln k USING (kiln_no)) e
JOIN staff s USING (staff_no)
WHERE s.facility_code <> e.facility_code OR s.status <> 'Active' OR NOT EXISTS (
    SELECT 1 FROM staff_role r WHERE r.staff_no = e.staff_no AND r.role_name = e.role_name)
UNION ALL
SELECT 'Run participation follows load status', COUNT(*) FROM firing_load l
LEFT JOIN firing_run r USING (load_no)
WHERE (l.status = 'Closed' AND r.run_no IS NULL)
   OR (l.status IN ('Forming', 'Cancelled') AND r.run_no IS NOT NULL)
UNION ALL
SELECT 'Outcome counts and receipt totals', COUNT(*) FROM load_allocation x
JOIN firing_load l USING (load_no)
LEFT JOIN (
    SELECT request_no, load_no, SUM(piece_count) AS inspected,
           SUM(CASE WHEN outcome_category <> 'Destroyed' THEN piece_count ELSE 0 END)
               AS returnable,
           MAX(inspected_at) AS last_inspection
    FROM outcome_record GROUP BY request_no, load_no) o USING (request_no, load_no)
LEFT JOIN (
    SELECT request_no, load_no, SUM(returned_piece_count) AS returned,
           SUM(amount_received) AS paid, MIN(issued_at) AS first_receipt
    FROM collection_receipt WHERE status <> 'Void' GROUP BY request_no, load_no
) p USING (request_no, load_no)
WHERE (l.status = 'Closed' AND x.status <> 'Cancelled'
    AND NOT o.inspected <=> x.actual_loaded_piece_count)
   OR (p.returned IS NOT NULL AND (o.inspected IS NULL OR p.returned > o.returnable
       OR p.paid > x.final_charge_share OR p.first_receipt < o.last_inspection))
UNION ALL
SELECT 'Closed load charges reconcile', COUNT(*) FROM firing_load l
WHERE l.status = 'Closed' AND NOT l.final_run_charge <=> (
    SELECT SUM(x.final_charge_share) + l.rounding_adjustment FROM load_allocation x
    WHERE x.load_no = l.load_no AND x.status <> 'Cancelled')
ORDER BY business_rule;

DELIMITER $$
-- Capture the SQLSTATE, error number and message for each integrity test.
CREATE PROCEDURE fc_check_constraints()
BEGIN
    DECLARE v_lock INT DEFAULT 0;
    DECLARE v_safe BOOL DEFAULT @@SESSION.sql_safe_updates;
    DECLARE v_errno INT DEFAULT 0;
    DECLARE v_detail TEXT;
    DECLARE v_msg VARCHAR(128);
    DECLARE v_state CHAR(5);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET SESSION sql_safe_updates = v_safe;
        IF v_lock = 1 THEN DO RELEASE_LOCK(CONCAT(DATABASE(),'.writer')); END IF;
        RESIGNAL;
    END;
    SET v_lock = GET_LOCK(CONCAT(DATABASE(),'.writer'),10);
    IF COALESCE(v_lock,0) <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Writer lock unavailable';
    END IF;
    SET SESSION sql_safe_updates = 0;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    START TRANSACTION;
    CREATE TEMPORARY TABLE constraint_results (
        test_no INT PRIMARY KEY, rule TEXT, actual_state CHAR(5), result TEXT
    );
    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO staff_role VALUES (101, 'Coordinator');
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1062 OR v_state <> '23000' THEN
        SET v_msg=LEFT(CONCAT('Test 1 expected 1062, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO constraint_results VALUES (1, 'Composite PK duplicate', v_state, 'Rejected');

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO artisan_contact VALUES (9999, '+91-0000000999');
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1452 OR v_state <> '23000' THEN
        SET v_msg=LEFT(CONCAT('Test 2 expected 1452, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO constraint_results VALUES (2, 'Orphan artisan FK', v_state, 'Rejected');

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO outcome_record VALUES
            (401, 502, 'Acceptable', 1, 'None', NULL, '2026-10-26 12:00', 103);
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1452 OR v_state <> '23000' THEN
        SET v_msg=LEFT(CONCAT('Test 3 expected 1452, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO constraint_results VALUES (3, 'Missing allocation pair', v_state, 'Rejected');

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO kiln SELECT 299, facility_code, label, kiln_type, energy_source,
            chamber_capacity_m3, usable_shelf_area_m2, max_safe_temperature_c,
            commissioned_on, status FROM kiln WHERE kiln_no = 201;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1062 OR v_state <> '23000' THEN
        SET v_msg=LEFT(CONCAT('Test 4 expected 1062, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO constraint_results VALUES (4, 'Alternate kiln key', v_state, 'Rejected');

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO firing_run SELECT 699, load_no, operator_staff_no, safety_approved_at,
            started_at, ended_at, peak_temperature_c, actual_soak_minutes, actual_atmosphere,
            energy_consumed_kwh, variance_notes, status FROM firing_run WHERE run_no = 601;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1062 OR v_state <> '23000' THEN
        SET v_msg=LEFT(CONCAT('Test 5 expected 1062, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO constraint_results VALUES (5, 'One run per load', v_state, 'Rejected');

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO firing_request SELECT 499, batch_no, profile_code, submitted_at,
            required_by, requested_piece_count, estimated_shelf_area_m2, priority,
            special_instructions, validator_staff_no, validated_at, validation_notes,
            status FROM firing_request WHERE request_no = 404;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1062 OR v_state <> '23000' THEN
        SET v_msg=LEFT(CONCAT('Test 6 expected 1062, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO constraint_results VALUES (6, 'One open request per batch', v_state, 'Rejected');

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE kiln SET chamber_capacity_m3 = -1 WHERE kiln_no = 201;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 3819 OR v_state <> 'HY000' THEN
        SET v_msg=LEFT(CONCAT('Test 7 expected 3819, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO constraint_results VALUES (7, 'Positive kiln volume CHECK', v_state, 'Rejected');

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE facility SET name = NULL WHERE facility_code = 'FC-KH';
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1048 OR v_state <> '23000' THEN
        SET v_msg=LEFT(CONCAT('Test 8 expected 1048, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO constraint_results VALUES (8, 'Facility name NOT NULL', v_state, 'Rejected');

    IF NOT EXISTS (SELECT 1 FROM firing_load WHERE load_no=503 AND rounding_adjustment=0) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Omitted rounding adjustment must default to zero';
    END IF;
    INSERT INTO constraint_results VALUES (9,'Rounding DEFAULT','00000','Value 0');
    INSERT INTO staff_role VALUES (101,'Cashier');
    CALL fc_assert_business_rules();
    INSERT INTO constraint_results VALUES (10,'Valid role with existing staff','00000','Accepted');
    SELECT * FROM constraint_results ORDER BY test_no;
    DROP TEMPORARY TABLE constraint_results;
    ROLLBACK;
    SET SESSION sql_safe_updates = v_safe;
    DO RELEASE_LOCK(CONCAT(DATABASE(),'.writer'));
END$$
DELIMITER ;
CALL fc_check_constraints();
SELECT COUNT(*) AS trial_rows_after_rollback FROM firingcircle_wb3.staff_role
WHERE staff_no = 101 AND role_name = 'Cashier';

DELIMITER $$
CREATE PROCEDURE fc_roundtrip()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    START TRANSACTION WITH CONSISTENT SNAPSHOT;
    CREATE TEMPORARY TABLE u_source AS
    SELECT STRAIGHT_JOIN
        f.facility_code AS kiln_facility_code,
        f.name AS site_name,
        f.address_line AS site_address_line,
        f.city AS site_city,
        f.state AS site_state,
        f.postal_code AS site_postal_code,
        f.opening_date AS site_opening_date,
        f.status AS site_status,
        k.kiln_no AS kiln_no,
        k.label AS kiln_label,
        k.kiln_type AS kiln_kiln_type,
        k.energy_source AS kiln_energy_source,
        k.chamber_capacity_m3 AS kiln_chamber_capacity_m3,
        k.usable_shelf_area_m2 AS kiln_usable_shelf_area_m2,
        k.max_safe_temperature_c AS kiln_max_safe_temperature_c,
        k.commissioned_on AS kiln_commissioned_on,
        k.status AS kiln_status,
        p.profile_code AS load_profile_code,
        p.facility_code AS profile_facility_code,
        p.profile_name AS profile_name,
        p.firing_stage AS profile_firing_stage,
        p.atmosphere AS profile_atmosphere,
        p.target_peak_c AS profile_target_peak_c,
        p.ramp_schedule AS profile_ramp_schedule,
        p.soak_minutes AS profile_soak_minutes,
        p.cooling_requirement AS profile_cooling_requirement,
        p.safety_notes AS profile_safety_notes,
        p.status AS profile_status,
        ar.artisan_no AS artisan_no,
        ar.given_name AS artisan_given_name,
        ar.family_name AS artisan_family_name,
        ar.address_line AS artisan_address_line,
        ar.city AS artisan_city,
        ar.state AS artisan_state,
        ar.postal_code AS artisan_postal_code,
        ar.craft_speciality AS artisan_craft_speciality,
        ar.joined_on AS artisan_joined_on,
        ar.status AS artisan_status,
        b.batch_no AS batch_no,
        b.prepared_on AS batch_prepared_on,
        b.product_type AS batch_product_type,
        b.clay_body AS batch_clay_body,
        b.original_piece_count AS batch_original_piece_count,
        b.max_length_cm AS batch_max_length_cm,
        b.max_width_cm AS batch_max_width_cm,
        b.max_height_cm AS batch_max_height_cm,
        b.estimated_shelf_area_m2 AS batch_estimated_shelf_area_m2,
        b.handling_notes AS batch_handling_notes,
        b.status AS batch_status,
        q.request_no AS request_no,
        q.profile_code AS request_profile_code,
        q.submitted_at AS request_submitted_at,
        q.required_by AS request_required_by,
        q.requested_piece_count AS requested_piece_count,
        q.estimated_shelf_area_m2 AS request_estimated_shelf_area_m2,
        q.priority AS request_priority,
        q.special_instructions AS request_special_instructions,
        q.validator_staff_no AS validator_staff_no,
        q.validated_at AS request_validated_at,
        q.validation_notes AS request_validation_notes,
        q.status AS request_status,
        l.load_no AS load_no,
        l.coordinator_staff_no AS coordinator_staff_no,
        l.planned_at AS load_planned_at,
        l.confirmed_at AS load_confirmed_at,
        l.estimated_run_charge AS load_estimated_run_charge,
        l.final_run_charge AS load_final_run_charge,
        l.rounding_adjustment AS load_rounding_adjustment,
        l.status AS load_status,
        a.accepted_piece_count AS allocation_accepted_piece_count,
        a.actual_loaded_piece_count AS allocation_actual_loaded_piece_count,
        a.shelf_zone AS allocation_shelf_zone,
        a.occupied_shelf_area_m2 AS allocation_occupied_shelf_area_m2,
        a.allocated_at AS allocation_allocated_at,
        a.quoted_charge_share AS allocation_quoted_charge_share,
        a.final_charge_share AS allocation_final_charge_share,
        a.status AS allocation_status,
        r.run_no AS run_no,
        r.operator_staff_no AS operator_staff_no,
        r.safety_approved_at AS run_safety_approved_at,
        r.started_at AS run_started_at,
        r.ended_at AS run_ended_at,
        r.peak_temperature_c AS run_peak_temperature_c,
        r.actual_soak_minutes AS run_actual_soak_minutes,
        r.actual_atmosphere AS run_actual_atmosphere,
        r.energy_consumed_kwh AS run_energy_consumed_kwh,
        r.variance_notes AS run_variance_notes,
        r.status AS run_status,
        o.outcome_category AS outcome_category,
        o.piece_count AS outcome_piece_count,
        o.severity AS outcome_severity,
        o.notes AS outcome_notes,
        o.inspected_at AS outcome_inspected_at,
        o.inspector_staff_no AS inspector_staff_no,
        c.receipt_no AS receipt_no,
        c.issued_by_staff_no AS issuer_staff_no,
        c.issued_at AS receipt_issued_at,
        c.returned_piece_count AS receipt_returned_piece_count,
        c.amount_received AS receipt_amount_received,
        c.payment_mode AS receipt_payment_mode,
        c.external_reference AS receipt_external_reference,
        c.collector_name AS receipt_collector_name,
        c.collector_phone AS receipt_collector_phone,
        c.collector_kind AS receipt_collector_kind,
        c.authorization_reference AS receipt_authorization_reference,
        c.acknowledgement AS receipt_acknowledgement,
        c.status AS receipt_status,
        v.facility_code AS validator_facility_code,
        v.given_name AS validator_given_name,
        v.family_name AS validator_family_name,
        v.phone AS validator_phone,
        v.employment_start_date AS validator_employment_start_date,
        v.status AS validator_status,
        co.facility_code AS coordinator_facility_code,
        co.given_name AS coordinator_given_name,
        co.family_name AS coordinator_family_name,
        co.phone AS coordinator_phone,
        co.employment_start_date AS coordinator_employment_start_date,
        co.status AS coordinator_status,
        op.facility_code AS operator_facility_code,
        op.given_name AS operator_given_name,
        op.family_name AS operator_family_name,
        op.phone AS operator_phone,
        op.employment_start_date AS operator_employment_start_date,
        op.status AS operator_status,
        i.facility_code AS inspector_facility_code,
        i.given_name AS inspector_given_name,
        i.family_name AS inspector_family_name,
        i.phone AS inspector_phone,
        i.employment_start_date AS inspector_employment_start_date,
        i.status AS inspector_status,
        iss.facility_code AS issuer_facility_code,
        iss.given_name AS issuer_given_name,
        iss.family_name AS issuer_family_name,
        iss.phone AS issuer_phone,
        iss.employment_start_date AS issuer_employment_start_date,
        iss.status AS issuer_status,
        fc.contact_number AS facility_contact_number,
        ac.contact_number AS artisan_contact_number,
        bm.material_name AS surface_material_name,
        ph.photo_ref AS outcome_photo_ref,
        vr.role_name AS validator_role_name,
        cor.role_name AS coordinator_role_name,
        opr.role_name AS operator_role_name,
        ir.role_name AS inspector_role_name,
        issr.role_name AS issuer_role_name
    FROM load_allocation a
    JOIN firing_request q ON q.request_no = a.request_no
    JOIN firing_load l ON l.load_no = a.load_no AND l.profile_code = q.profile_code
    JOIN kiln k ON k.kiln_no = l.kiln_no
    JOIN firing_profile p ON p.profile_code = l.profile_code AND p.facility_code = k.facility_code
    JOIN facility f ON f.facility_code = k.facility_code
    JOIN pottery_batch b ON b.batch_no = q.batch_no
    JOIN artisan ar ON ar.artisan_no = b.artisan_no
    JOIN firing_run r ON r.load_no = l.load_no
    JOIN outcome_record o ON o.request_no = a.request_no AND o.load_no = a.load_no
    JOIN collection_receipt c ON c.request_no = a.request_no AND c.load_no = a.load_no
    JOIN staff v ON v.staff_no = q.validator_staff_no
    JOIN staff co ON co.staff_no = l.coordinator_staff_no AND co.facility_code = k.facility_code
    JOIN staff op ON op.staff_no = r.operator_staff_no
    JOIN staff i ON i.staff_no = o.inspector_staff_no
    JOIN staff iss ON iss.staff_no = c.issued_by_staff_no
    JOIN facility_contact fc ON fc.facility_code = f.facility_code
    JOIN artisan_contact ac ON ac.artisan_no = ar.artisan_no
    JOIN batch_surface_material bm ON bm.batch_no = b.batch_no
    JOIN outcome_photo ph ON ph.request_no = o.request_no AND ph.load_no = o.load_no
     AND ph.outcome_category = o.outcome_category
    JOIN staff_role vr ON vr.staff_no = v.staff_no
    JOIN staff_role cor ON cor.staff_no = co.staff_no
    JOIN staff_role opr ON opr.staff_no = op.staff_no
    JOIN staff_role ir ON ir.staff_no = i.staff_no
    JOIN staff_role issr ON issr.staff_no = iss.staff_no;
    CREATE TEMPORARY TABLE u1_core AS
    SELECT DISTINCT
        kiln_facility_code, site_name, site_address_line, site_city, site_state,
        site_postal_code, site_opening_date, site_status, kiln_no, kiln_label, kiln_kiln_type,
        kiln_energy_source, kiln_chamber_capacity_m3, kiln_usable_shelf_area_m2,
        kiln_max_safe_temperature_c, kiln_commissioned_on, kiln_status, load_profile_code,
        profile_facility_code, profile_name, profile_firing_stage, profile_atmosphere,
        profile_target_peak_c, profile_ramp_schedule, profile_soak_minutes,
        profile_cooling_requirement, profile_safety_notes, profile_status, artisan_no,
        artisan_given_name, artisan_family_name, artisan_address_line, artisan_city,
        artisan_state, artisan_postal_code, artisan_craft_speciality, artisan_joined_on,
        artisan_status, batch_no, batch_prepared_on, batch_product_type, batch_clay_body,
        batch_original_piece_count, batch_max_length_cm, batch_max_width_cm,
        batch_max_height_cm, batch_estimated_shelf_area_m2, batch_handling_notes, batch_status,
        request_no, request_profile_code, request_submitted_at, request_required_by,
        requested_piece_count, request_estimated_shelf_area_m2, request_priority,
        request_special_instructions, validator_staff_no, request_validated_at,
        request_validation_notes, request_status, load_no, coordinator_staff_no,
        load_planned_at, load_confirmed_at, load_estimated_run_charge, load_final_run_charge,
        load_rounding_adjustment, load_status, allocation_accepted_piece_count,
        allocation_actual_loaded_piece_count, allocation_shelf_zone,
        allocation_occupied_shelf_area_m2, allocation_allocated_at,
        allocation_quoted_charge_share, allocation_final_charge_share, allocation_status,
        run_no, operator_staff_no, run_safety_approved_at, run_started_at, run_ended_at,
        run_peak_temperature_c, run_actual_soak_minutes, run_actual_atmosphere,
        run_energy_consumed_kwh, run_variance_notes, run_status, outcome_category,
        outcome_piece_count, outcome_severity, outcome_notes, outcome_inspected_at,
        inspector_staff_no, receipt_no, issuer_staff_no, receipt_issued_at,
        receipt_returned_piece_count, receipt_amount_received, receipt_payment_mode,
        receipt_external_reference, receipt_collector_name, receipt_collector_phone,
        receipt_collector_kind, receipt_authorization_reference, receipt_acknowledgement,
        receipt_status, validator_facility_code, validator_given_name, validator_family_name,
        validator_phone, validator_employment_start_date, validator_status,
        coordinator_facility_code, coordinator_given_name, coordinator_family_name,
        coordinator_phone, coordinator_employment_start_date, coordinator_status,
        operator_facility_code, operator_given_name, operator_family_name, operator_phone,
        operator_employment_start_date, operator_status, inspector_facility_code,
        inspector_given_name, inspector_family_name, inspector_phone,
        inspector_employment_start_date, inspector_status, issuer_facility_code,
        issuer_given_name, issuer_family_name, issuer_phone, issuer_employment_start_date,
        issuer_status
    FROM u_source;
    CREATE TEMPORARY TABLE sat_facility_contacts AS
    SELECT DISTINCT
        kiln_facility_code, facility_contact_number
    FROM u_source;
    CREATE TEMPORARY TABLE sat_artisan_contacts AS
    SELECT DISTINCT
        artisan_no, artisan_contact_number
    FROM u_source;
    CREATE TEMPORARY TABLE sat_batch_materials AS
    SELECT DISTINCT
        batch_no, surface_material_name
    FROM u_source;
    CREATE TEMPORARY TABLE sat_outcome_photos AS
    SELECT DISTINCT
        request_no, load_no, outcome_category, outcome_photo_ref
    FROM u_source;
    CREATE TEMPORARY TABLE sat_validator_roles AS
    SELECT DISTINCT
        validator_staff_no, validator_role_name
    FROM u_source;
    CREATE TEMPORARY TABLE sat_coordinator_roles AS
    SELECT DISTINCT
        coordinator_staff_no, coordinator_role_name
    FROM u_source;
    CREATE TEMPORARY TABLE sat_operator_roles AS
    SELECT DISTINCT
        operator_staff_no, operator_role_name
    FROM u_source;
    CREATE TEMPORARY TABLE sat_inspector_roles AS
    SELECT DISTINCT
        inspector_staff_no, inspector_role_name
    FROM u_source;
    CREATE TEMPORARY TABLE sat_issuer_roles AS
    SELECT DISTINCT
        issuer_staff_no, issuer_role_name
    FROM u_source;
    CREATE TEMPORARY TABLE r1 AS
    SELECT STRAIGHT_JOIN
        kiln_facility_code, site_name, site_address_line, site_city, site_state,
        site_postal_code, site_opening_date, site_status, kiln_no, kiln_label, kiln_kiln_type,
        kiln_energy_source, kiln_chamber_capacity_m3, kiln_usable_shelf_area_m2,
        kiln_max_safe_temperature_c, kiln_commissioned_on, kiln_status, load_profile_code,
        profile_facility_code, profile_name, profile_firing_stage, profile_atmosphere,
        profile_target_peak_c, profile_ramp_schedule, profile_soak_minutes,
        profile_cooling_requirement, profile_safety_notes, profile_status, artisan_no,
        artisan_given_name, artisan_family_name, artisan_address_line, artisan_city,
        artisan_state, artisan_postal_code, artisan_craft_speciality, artisan_joined_on,
        artisan_status, batch_no, batch_prepared_on, batch_product_type, batch_clay_body,
        batch_original_piece_count, batch_max_length_cm, batch_max_width_cm,
        batch_max_height_cm, batch_estimated_shelf_area_m2, batch_handling_notes, batch_status,
        request_no, request_profile_code, request_submitted_at, request_required_by,
        requested_piece_count, request_estimated_shelf_area_m2, request_priority,
        request_special_instructions, validator_staff_no, request_validated_at,
        request_validation_notes, request_status, load_no, coordinator_staff_no,
        load_planned_at, load_confirmed_at, load_estimated_run_charge, load_final_run_charge,
        load_rounding_adjustment, load_status, allocation_accepted_piece_count,
        allocation_actual_loaded_piece_count, allocation_shelf_zone,
        allocation_occupied_shelf_area_m2, allocation_allocated_at,
        allocation_quoted_charge_share, allocation_final_charge_share, allocation_status,
        run_no, operator_staff_no, run_safety_approved_at, run_started_at, run_ended_at,
        run_peak_temperature_c, run_actual_soak_minutes, run_actual_atmosphere,
        run_energy_consumed_kwh, run_variance_notes, run_status, outcome_category,
        outcome_piece_count, outcome_severity, outcome_notes, outcome_inspected_at,
        inspector_staff_no, receipt_no, issuer_staff_no, receipt_issued_at,
        receipt_returned_piece_count, receipt_amount_received, receipt_payment_mode,
        receipt_external_reference, receipt_collector_name, receipt_collector_phone,
        receipt_collector_kind, receipt_authorization_reference, receipt_acknowledgement,
        receipt_status, validator_facility_code, validator_given_name, validator_family_name,
        validator_phone, validator_employment_start_date, validator_status,
        coordinator_facility_code, coordinator_given_name, coordinator_family_name,
        coordinator_phone, coordinator_employment_start_date, coordinator_status,
        operator_facility_code, operator_given_name, operator_family_name, operator_phone,
        operator_employment_start_date, operator_status, inspector_facility_code,
        inspector_given_name, inspector_family_name, inspector_phone,
        inspector_employment_start_date, inspector_status, issuer_facility_code,
        issuer_given_name, issuer_family_name, issuer_phone, issuer_employment_start_date,
        issuer_status, facility_contact_number, artisan_contact_number, surface_material_name,
        outcome_photo_ref, validator_role_name, coordinator_role_name, operator_role_name,
        inspector_role_name, issuer_role_name
    FROM u1_core
    JOIN sat_facility_contacts USING (kiln_facility_code)
    JOIN sat_artisan_contacts USING (artisan_no)
    JOIN sat_batch_materials USING (batch_no)
    JOIN sat_outcome_photos USING (request_no, load_no, outcome_category)
    JOIN sat_validator_roles USING (validator_staff_no)
    JOIN sat_coordinator_roles USING (coordinator_staff_no)
    JOIN sat_operator_roles USING (operator_staff_no)
    JOIN sat_inspector_roles USING (inspector_staff_no)
    JOIN sat_issuer_roles USING (issuer_staff_no);
    CREATE TEMPORARY TABLE w2_receipt AS
    SELECT DISTINCT
        kiln_facility_code, site_name, site_address_line, site_city, site_state,
        site_postal_code, site_opening_date, site_status, kiln_no, kiln_label, kiln_kiln_type,
        kiln_energy_source, kiln_chamber_capacity_m3, kiln_usable_shelf_area_m2,
        kiln_max_safe_temperature_c, kiln_commissioned_on, kiln_status, load_profile_code,
        profile_facility_code, profile_name, profile_firing_stage, profile_atmosphere,
        profile_target_peak_c, profile_ramp_schedule, profile_soak_minutes,
        profile_cooling_requirement, profile_safety_notes, profile_status, artisan_no,
        artisan_given_name, artisan_family_name, artisan_address_line, artisan_city,
        artisan_state, artisan_postal_code, artisan_craft_speciality, artisan_joined_on,
        artisan_status, batch_no, batch_prepared_on, batch_product_type, batch_clay_body,
        batch_original_piece_count, batch_max_length_cm, batch_max_width_cm,
        batch_max_height_cm, batch_estimated_shelf_area_m2, batch_handling_notes, batch_status,
        request_no, request_profile_code, request_submitted_at, request_required_by,
        requested_piece_count, request_estimated_shelf_area_m2, request_priority,
        request_special_instructions, validator_staff_no, request_validated_at,
        request_validation_notes, request_status, load_no, coordinator_staff_no,
        load_planned_at, load_confirmed_at, load_estimated_run_charge, load_final_run_charge,
        load_rounding_adjustment, load_status, allocation_accepted_piece_count,
        allocation_actual_loaded_piece_count, allocation_shelf_zone,
        allocation_occupied_shelf_area_m2, allocation_allocated_at,
        allocation_quoted_charge_share, allocation_final_charge_share, allocation_status,
        run_no, operator_staff_no, run_safety_approved_at, run_started_at, run_ended_at,
        run_peak_temperature_c, run_actual_soak_minutes, run_actual_atmosphere,
        run_energy_consumed_kwh, run_variance_notes, run_status, receipt_no, issuer_staff_no,
        receipt_issued_at, receipt_returned_piece_count, receipt_amount_received,
        receipt_payment_mode, receipt_external_reference, receipt_collector_name,
        receipt_collector_phone, receipt_collector_kind, receipt_authorization_reference,
        receipt_acknowledgement, receipt_status, validator_facility_code, validator_given_name,
        validator_family_name, validator_phone, validator_employment_start_date,
        validator_status, coordinator_facility_code, coordinator_given_name,
        coordinator_family_name, coordinator_phone, coordinator_employment_start_date,
        coordinator_status, operator_facility_code, operator_given_name, operator_family_name,
        operator_phone, operator_employment_start_date, operator_status, issuer_facility_code,
        issuer_given_name, issuer_family_name, issuer_phone, issuer_employment_start_date,
        issuer_status
    FROM u1_core;
    CREATE TEMPORARY TABLE h2_outcome AS
    SELECT DISTINCT
        request_no, load_no, outcome_category, outcome_piece_count, outcome_severity,
        outcome_notes, outcome_inspected_at, inspector_staff_no, inspector_facility_code,
        inspector_given_name, inspector_family_name, inspector_phone,
        inspector_employment_start_date, inspector_status
    FROM u1_core;
    CREATE TEMPORARY TABLE a2_owner AS
    SELECT DISTINCT
        request_no, load_no
    FROM u1_core;
    CREATE TEMPORARY TABLE u2_core AS
    SELECT STRAIGHT_JOIN
        kiln_facility_code, site_name, site_address_line, site_city, site_state,
        site_postal_code, site_opening_date, site_status, kiln_no, kiln_label, kiln_kiln_type,
        kiln_energy_source, kiln_chamber_capacity_m3, kiln_usable_shelf_area_m2,
        kiln_max_safe_temperature_c, kiln_commissioned_on, kiln_status, load_profile_code,
        profile_facility_code, profile_name, profile_firing_stage, profile_atmosphere,
        profile_target_peak_c, profile_ramp_schedule, profile_soak_minutes,
        profile_cooling_requirement, profile_safety_notes, profile_status, artisan_no,
        artisan_given_name, artisan_family_name, artisan_address_line, artisan_city,
        artisan_state, artisan_postal_code, artisan_craft_speciality, artisan_joined_on,
        artisan_status, batch_no, batch_prepared_on, batch_product_type, batch_clay_body,
        batch_original_piece_count, batch_max_length_cm, batch_max_width_cm,
        batch_max_height_cm, batch_estimated_shelf_area_m2, batch_handling_notes, batch_status,
        request_no, request_profile_code, request_submitted_at, request_required_by,
        requested_piece_count, request_estimated_shelf_area_m2, request_priority,
        request_special_instructions, validator_staff_no, request_validated_at,
        request_validation_notes, request_status, load_no, coordinator_staff_no,
        load_planned_at, load_confirmed_at, load_estimated_run_charge, load_final_run_charge,
        load_rounding_adjustment, load_status, allocation_accepted_piece_count,
        allocation_actual_loaded_piece_count, allocation_shelf_zone,
        allocation_occupied_shelf_area_m2, allocation_allocated_at,
        allocation_quoted_charge_share, allocation_final_charge_share, allocation_status,
        run_no, operator_staff_no, run_safety_approved_at, run_started_at, run_ended_at,
        run_peak_temperature_c, run_actual_soak_minutes, run_actual_atmosphere,
        run_energy_consumed_kwh, run_variance_notes, run_status, outcome_category,
        outcome_piece_count, outcome_severity, outcome_notes, outcome_inspected_at,
        inspector_staff_no, receipt_no, issuer_staff_no, receipt_issued_at,
        receipt_returned_piece_count, receipt_amount_received, receipt_payment_mode,
        receipt_external_reference, receipt_collector_name, receipt_collector_phone,
        receipt_collector_kind, receipt_authorization_reference, receipt_acknowledgement,
        receipt_status, validator_facility_code, validator_given_name, validator_family_name,
        validator_phone, validator_employment_start_date, validator_status,
        coordinator_facility_code, coordinator_given_name, coordinator_family_name,
        coordinator_phone, coordinator_employment_start_date, coordinator_status,
        operator_facility_code, operator_given_name, operator_family_name, operator_phone,
        operator_employment_start_date, operator_status, inspector_facility_code,
        inspector_given_name, inspector_family_name, inspector_phone,
        inspector_employment_start_date, inspector_status, issuer_facility_code,
        issuer_given_name, issuer_family_name, issuer_phone, issuer_employment_start_date,
        issuer_status
    FROM w2_receipt
    JOIN a2_owner USING (request_no, load_no)
    JOIN h2_outcome USING (request_no, load_no);
    CREATE TEMPORARY TABLE r2 AS
    SELECT STRAIGHT_JOIN
        kiln_facility_code, site_name, site_address_line, site_city, site_state,
        site_postal_code, site_opening_date, site_status, kiln_no, kiln_label, kiln_kiln_type,
        kiln_energy_source, kiln_chamber_capacity_m3, kiln_usable_shelf_area_m2,
        kiln_max_safe_temperature_c, kiln_commissioned_on, kiln_status, load_profile_code,
        profile_facility_code, profile_name, profile_firing_stage, profile_atmosphere,
        profile_target_peak_c, profile_ramp_schedule, profile_soak_minutes,
        profile_cooling_requirement, profile_safety_notes, profile_status, artisan_no,
        artisan_given_name, artisan_family_name, artisan_address_line, artisan_city,
        artisan_state, artisan_postal_code, artisan_craft_speciality, artisan_joined_on,
        artisan_status, batch_no, batch_prepared_on, batch_product_type, batch_clay_body,
        batch_original_piece_count, batch_max_length_cm, batch_max_width_cm,
        batch_max_height_cm, batch_estimated_shelf_area_m2, batch_handling_notes, batch_status,
        request_no, request_profile_code, request_submitted_at, request_required_by,
        requested_piece_count, request_estimated_shelf_area_m2, request_priority,
        request_special_instructions, validator_staff_no, request_validated_at,
        request_validation_notes, request_status, load_no, coordinator_staff_no,
        load_planned_at, load_confirmed_at, load_estimated_run_charge, load_final_run_charge,
        load_rounding_adjustment, load_status, allocation_accepted_piece_count,
        allocation_actual_loaded_piece_count, allocation_shelf_zone,
        allocation_occupied_shelf_area_m2, allocation_allocated_at,
        allocation_quoted_charge_share, allocation_final_charge_share, allocation_status,
        run_no, operator_staff_no, run_safety_approved_at, run_started_at, run_ended_at,
        run_peak_temperature_c, run_actual_soak_minutes, run_actual_atmosphere,
        run_energy_consumed_kwh, run_variance_notes, run_status, outcome_category,
        outcome_piece_count, outcome_severity, outcome_notes, outcome_inspected_at,
        inspector_staff_no, receipt_no, issuer_staff_no, receipt_issued_at,
        receipt_returned_piece_count, receipt_amount_received, receipt_payment_mode,
        receipt_external_reference, receipt_collector_name, receipt_collector_phone,
        receipt_collector_kind, receipt_authorization_reference, receipt_acknowledgement,
        receipt_status, validator_facility_code, validator_given_name, validator_family_name,
        validator_phone, validator_employment_start_date, validator_status,
        coordinator_facility_code, coordinator_given_name, coordinator_family_name,
        coordinator_phone, coordinator_employment_start_date, coordinator_status,
        operator_facility_code, operator_given_name, operator_family_name, operator_phone,
        operator_employment_start_date, operator_status, inspector_facility_code,
        inspector_given_name, inspector_family_name, inspector_phone,
        inspector_employment_start_date, inspector_status, issuer_facility_code,
        issuer_given_name, issuer_family_name, issuer_phone, issuer_employment_start_date,
        issuer_status, facility_contact_number, artisan_contact_number, surface_material_name,
        outcome_photo_ref, validator_role_name, coordinator_role_name, operator_role_name,
        inspector_role_name, issuer_role_name
    FROM u2_core
    JOIN sat_facility_contacts USING (kiln_facility_code)
    JOIN sat_artisan_contacts USING (artisan_no)
    JOIN sat_batch_materials USING (batch_no)
    JOIN sat_outcome_photos USING (request_no, load_no, outcome_category)
    JOIN sat_validator_roles USING (validator_staff_no)
    JOIN sat_coordinator_roles USING (coordinator_staff_no)
    JOIN sat_operator_roles USING (operator_staff_no)
    JOIN sat_inspector_roles USING (inspector_staff_no)
    JOIN sat_issuer_roles USING (issuer_staff_no);
    CREATE TEMPORARY TABLE n_facility AS
    SELECT DISTINCT
        kiln_facility_code AS facility_code, site_name AS name,
        site_address_line AS address_line, site_city AS city, site_state AS state,
        site_postal_code AS postal_code, site_opening_date AS opening_date,
        site_status AS status
    FROM w2_receipt;
    CREATE TEMPORARY TABLE n_kiln AS
    SELECT DISTINCT
        kiln_no AS kiln_no, kiln_facility_code AS facility_code, kiln_label AS label,
        kiln_kiln_type AS kiln_type, kiln_energy_source AS energy_source,
        kiln_chamber_capacity_m3 AS chamber_capacity_m3,
        kiln_usable_shelf_area_m2 AS usable_shelf_area_m2,
        kiln_max_safe_temperature_c AS max_safe_temperature_c,
        kiln_commissioned_on AS commissioned_on, kiln_status AS status
    FROM w2_receipt;
    CREATE TEMPORARY TABLE n_firing_profile AS
    SELECT DISTINCT
        load_profile_code AS profile_code, profile_facility_code AS facility_code,
        profile_name AS profile_name, profile_firing_stage AS firing_stage,
        profile_atmosphere AS atmosphere, profile_target_peak_c AS target_peak_c,
        profile_ramp_schedule AS ramp_schedule, profile_soak_minutes AS soak_minutes,
        profile_cooling_requirement AS cooling_requirement,
        profile_safety_notes AS safety_notes, profile_status AS status
    FROM w2_receipt;
    CREATE TEMPORARY TABLE n_artisan AS
    SELECT DISTINCT
        artisan_no AS artisan_no, artisan_given_name AS given_name,
        artisan_family_name AS family_name, artisan_address_line AS address_line,
        artisan_city AS city, artisan_state AS state, artisan_postal_code AS postal_code,
        artisan_craft_speciality AS craft_speciality, artisan_joined_on AS joined_on,
        artisan_status AS status
    FROM w2_receipt;
    CREATE TEMPORARY TABLE n_pottery_batch AS
    SELECT DISTINCT
        batch_no AS batch_no, artisan_no AS artisan_no, batch_prepared_on AS prepared_on,
        batch_product_type AS product_type, batch_clay_body AS clay_body,
        batch_original_piece_count AS original_piece_count,
        batch_max_length_cm AS max_length_cm, batch_max_width_cm AS max_width_cm,
        batch_max_height_cm AS max_height_cm,
        batch_estimated_shelf_area_m2 AS estimated_shelf_area_m2,
        batch_handling_notes AS handling_notes, batch_status AS status
    FROM w2_receipt;
    CREATE TEMPORARY TABLE n_firing_request AS
    SELECT DISTINCT
        request_no AS request_no, batch_no AS batch_no, request_profile_code AS profile_code,
        request_submitted_at AS submitted_at, request_required_by AS required_by,
        requested_piece_count AS requested_piece_count,
        request_estimated_shelf_area_m2 AS estimated_shelf_area_m2,
        request_priority AS priority, request_special_instructions AS special_instructions,
        validator_staff_no AS validator_staff_no, request_validated_at AS validated_at,
        request_validation_notes AS validation_notes, request_status AS status
    FROM w2_receipt;
    CREATE TEMPORARY TABLE n_firing_load AS
    SELECT DISTINCT
        load_no AS load_no, kiln_no AS kiln_no, load_profile_code AS profile_code,
        coordinator_staff_no AS coordinator_staff_no, load_planned_at AS planned_at,
        load_confirmed_at AS confirmed_at, load_estimated_run_charge AS estimated_run_charge,
        load_final_run_charge AS final_run_charge,
        load_rounding_adjustment AS rounding_adjustment, load_status AS status
    FROM w2_receipt;
    CREATE TEMPORARY TABLE n_load_allocation AS
    SELECT DISTINCT
        request_no AS request_no, load_no AS load_no,
        allocation_accepted_piece_count AS accepted_piece_count,
        allocation_actual_loaded_piece_count AS actual_loaded_piece_count,
        allocation_shelf_zone AS shelf_zone,
        allocation_occupied_shelf_area_m2 AS occupied_shelf_area_m2,
        allocation_allocated_at AS allocated_at,
        allocation_quoted_charge_share AS quoted_charge_share,
        allocation_final_charge_share AS final_charge_share, allocation_status AS status
    FROM w2_receipt;
    CREATE TEMPORARY TABLE n_firing_run AS
    SELECT DISTINCT
        run_no AS run_no, load_no AS load_no, operator_staff_no AS operator_staff_no,
        run_safety_approved_at AS safety_approved_at, run_started_at AS started_at,
        run_ended_at AS ended_at, run_peak_temperature_c AS peak_temperature_c,
        run_actual_soak_minutes AS actual_soak_minutes,
        run_actual_atmosphere AS actual_atmosphere,
        run_energy_consumed_kwh AS energy_consumed_kwh, run_variance_notes AS variance_notes,
        run_status AS status
    FROM w2_receipt;
    CREATE TEMPORARY TABLE n_outcome_record AS
    SELECT DISTINCT
        request_no AS request_no, load_no AS load_no, outcome_category AS outcome_category,
        outcome_piece_count AS piece_count, outcome_severity AS severity,
        outcome_notes AS notes, outcome_inspected_at AS inspected_at,
        inspector_staff_no AS inspector_staff_no
    FROM h2_outcome;
    CREATE TEMPORARY TABLE n_collection_receipt AS
    SELECT DISTINCT
        receipt_no AS receipt_no, request_no AS request_no, load_no AS load_no,
        issuer_staff_no AS issued_by_staff_no, receipt_issued_at AS issued_at,
        receipt_returned_piece_count AS returned_piece_count,
        receipt_amount_received AS amount_received, receipt_payment_mode AS payment_mode,
        receipt_external_reference AS external_reference,
        receipt_collector_name AS collector_name, receipt_collector_phone AS collector_phone,
        receipt_collector_kind AS collector_kind,
        receipt_authorization_reference AS authorization_reference,
        receipt_acknowledgement AS acknowledgement, receipt_status AS status
    FROM w2_receipt;
    CREATE TEMPORARY TABLE fc_copy_28_0 AS SELECT * FROM w2_receipt;
    CREATE TEMPORARY TABLE fc_copy_28_1 AS SELECT * FROM w2_receipt;
    CREATE TEMPORARY TABLE fc_copy_28_2 AS SELECT * FROM w2_receipt;
    CREATE TEMPORARY TABLE n_staff AS
    SELECT DISTINCT
        validator_staff_no AS staff_no, validator_facility_code AS facility_code,
        validator_given_name AS given_name, validator_family_name AS family_name,
        validator_phone AS phone, validator_employment_start_date AS employment_start_date,
        validator_status AS status
    FROM w2_receipt
    UNION
    SELECT DISTINCT
        coordinator_staff_no AS staff_no, coordinator_facility_code AS facility_code,
        coordinator_given_name AS given_name, coordinator_family_name AS family_name,
        coordinator_phone AS phone, coordinator_employment_start_date AS employment_start_date,
        coordinator_status AS status
    FROM fc_copy_28_0
    UNION
    SELECT DISTINCT
        operator_staff_no AS staff_no, operator_facility_code AS facility_code,
        operator_given_name AS given_name, operator_family_name AS family_name,
        operator_phone AS phone, operator_employment_start_date AS employment_start_date,
        operator_status AS status
    FROM fc_copy_28_1
    UNION
    SELECT DISTINCT
        inspector_staff_no AS staff_no, inspector_facility_code AS facility_code,
        inspector_given_name AS given_name, inspector_family_name AS family_name,
        inspector_phone AS phone, inspector_employment_start_date AS employment_start_date,
        inspector_status AS status
    FROM h2_outcome
    UNION
    SELECT DISTINCT
        issuer_staff_no AS staff_no, issuer_facility_code AS facility_code,
        issuer_given_name AS given_name, issuer_family_name AS family_name,
        issuer_phone AS phone, issuer_employment_start_date AS employment_start_date,
        issuer_status AS status
    FROM fc_copy_28_2;
    DROP TEMPORARY TABLE fc_copy_28_0;
    DROP TEMPORARY TABLE fc_copy_28_1;
    DROP TEMPORARY TABLE fc_copy_28_2;
    CREATE TEMPORARY TABLE n_facility_contact AS
    SELECT DISTINCT
        kiln_facility_code AS facility_code, facility_contact_number AS contact_number
    FROM sat_facility_contacts;
    CREATE TEMPORARY TABLE n_artisan_contact AS
    SELECT DISTINCT
        artisan_no AS artisan_no, artisan_contact_number AS contact_number
    FROM sat_artisan_contacts;
    CREATE TEMPORARY TABLE n_batch_surface_material AS
    SELECT DISTINCT
        batch_no AS batch_no, surface_material_name AS material_name
    FROM sat_batch_materials;
    CREATE TEMPORARY TABLE n_outcome_photo AS
    SELECT DISTINCT
        request_no AS request_no, load_no AS load_no, outcome_category AS outcome_category,
        outcome_photo_ref AS photo_ref
    FROM sat_outcome_photos;
    CREATE TEMPORARY TABLE n_staff_role AS
    SELECT DISTINCT
        validator_staff_no AS staff_no, validator_role_name AS role_name
    FROM sat_validator_roles
    UNION
    SELECT DISTINCT
        coordinator_staff_no AS staff_no, coordinator_role_name AS role_name
    FROM sat_coordinator_roles
    UNION
    SELECT DISTINCT
        operator_staff_no AS staff_no, operator_role_name AS role_name
    FROM sat_operator_roles
    UNION
    SELECT DISTINCT
        inspector_staff_no AS staff_no, inspector_role_name AS role_name
    FROM sat_inspector_roles
    UNION
    SELECT DISTINCT
        issuer_staff_no AS staff_no, issuer_role_name AS role_name
    FROM sat_issuer_roles;
    CREATE TEMPORARY TABLE fc_copy_34_0 AS SELECT * FROM n_staff;
    CREATE TEMPORARY TABLE fc_copy_34_1 AS SELECT * FROM n_staff;
    CREATE TEMPORARY TABLE fc_copy_34_2 AS SELECT * FROM n_staff;
    CREATE TEMPORARY TABLE fc_copy_34_3 AS SELECT * FROM n_staff;
    CREATE TEMPORARY TABLE fc_copy_34_4 AS SELECT * FROM n_staff_role;
    CREATE TEMPORARY TABLE fc_copy_34_5 AS SELECT * FROM n_staff_role;
    CREATE TEMPORARY TABLE fc_copy_34_6 AS SELECT * FROM n_staff_role;
    CREATE TEMPORARY TABLE fc_copy_34_7 AS SELECT * FROM n_staff_role;
    CREATE TEMPORARY TABLE r3 AS
    SELECT STRAIGHT_JOIN
        f.facility_code AS kiln_facility_code,
        f.name AS site_name,
        f.address_line AS site_address_line,
        f.city AS site_city,
        f.state AS site_state,
        f.postal_code AS site_postal_code,
        f.opening_date AS site_opening_date,
        f.status AS site_status,
        k.kiln_no AS kiln_no,
        k.label AS kiln_label,
        k.kiln_type AS kiln_kiln_type,
        k.energy_source AS kiln_energy_source,
        k.chamber_capacity_m3 AS kiln_chamber_capacity_m3,
        k.usable_shelf_area_m2 AS kiln_usable_shelf_area_m2,
        k.max_safe_temperature_c AS kiln_max_safe_temperature_c,
        k.commissioned_on AS kiln_commissioned_on,
        k.status AS kiln_status,
        p.profile_code AS load_profile_code,
        p.facility_code AS profile_facility_code,
        p.profile_name AS profile_name,
        p.firing_stage AS profile_firing_stage,
        p.atmosphere AS profile_atmosphere,
        p.target_peak_c AS profile_target_peak_c,
        p.ramp_schedule AS profile_ramp_schedule,
        p.soak_minutes AS profile_soak_minutes,
        p.cooling_requirement AS profile_cooling_requirement,
        p.safety_notes AS profile_safety_notes,
        p.status AS profile_status,
        ar.artisan_no AS artisan_no,
        ar.given_name AS artisan_given_name,
        ar.family_name AS artisan_family_name,
        ar.address_line AS artisan_address_line,
        ar.city AS artisan_city,
        ar.state AS artisan_state,
        ar.postal_code AS artisan_postal_code,
        ar.craft_speciality AS artisan_craft_speciality,
        ar.joined_on AS artisan_joined_on,
        ar.status AS artisan_status,
        b.batch_no AS batch_no,
        b.prepared_on AS batch_prepared_on,
        b.product_type AS batch_product_type,
        b.clay_body AS batch_clay_body,
        b.original_piece_count AS batch_original_piece_count,
        b.max_length_cm AS batch_max_length_cm,
        b.max_width_cm AS batch_max_width_cm,
        b.max_height_cm AS batch_max_height_cm,
        b.estimated_shelf_area_m2 AS batch_estimated_shelf_area_m2,
        b.handling_notes AS batch_handling_notes,
        b.status AS batch_status,
        q.request_no AS request_no,
        q.profile_code AS request_profile_code,
        q.submitted_at AS request_submitted_at,
        q.required_by AS request_required_by,
        q.requested_piece_count AS requested_piece_count,
        q.estimated_shelf_area_m2 AS request_estimated_shelf_area_m2,
        q.priority AS request_priority,
        q.special_instructions AS request_special_instructions,
        q.validator_staff_no AS validator_staff_no,
        q.validated_at AS request_validated_at,
        q.validation_notes AS request_validation_notes,
        q.status AS request_status,
        l.load_no AS load_no,
        l.coordinator_staff_no AS coordinator_staff_no,
        l.planned_at AS load_planned_at,
        l.confirmed_at AS load_confirmed_at,
        l.estimated_run_charge AS load_estimated_run_charge,
        l.final_run_charge AS load_final_run_charge,
        l.rounding_adjustment AS load_rounding_adjustment,
        l.status AS load_status,
        a.accepted_piece_count AS allocation_accepted_piece_count,
        a.actual_loaded_piece_count AS allocation_actual_loaded_piece_count,
        a.shelf_zone AS allocation_shelf_zone,
        a.occupied_shelf_area_m2 AS allocation_occupied_shelf_area_m2,
        a.allocated_at AS allocation_allocated_at,
        a.quoted_charge_share AS allocation_quoted_charge_share,
        a.final_charge_share AS allocation_final_charge_share,
        a.status AS allocation_status,
        r.run_no AS run_no,
        r.operator_staff_no AS operator_staff_no,
        r.safety_approved_at AS run_safety_approved_at,
        r.started_at AS run_started_at,
        r.ended_at AS run_ended_at,
        r.peak_temperature_c AS run_peak_temperature_c,
        r.actual_soak_minutes AS run_actual_soak_minutes,
        r.actual_atmosphere AS run_actual_atmosphere,
        r.energy_consumed_kwh AS run_energy_consumed_kwh,
        r.variance_notes AS run_variance_notes,
        r.status AS run_status,
        o.outcome_category AS outcome_category,
        o.piece_count AS outcome_piece_count,
        o.severity AS outcome_severity,
        o.notes AS outcome_notes,
        o.inspected_at AS outcome_inspected_at,
        o.inspector_staff_no AS inspector_staff_no,
        c.receipt_no AS receipt_no,
        c.issued_by_staff_no AS issuer_staff_no,
        c.issued_at AS receipt_issued_at,
        c.returned_piece_count AS receipt_returned_piece_count,
        c.amount_received AS receipt_amount_received,
        c.payment_mode AS receipt_payment_mode,
        c.external_reference AS receipt_external_reference,
        c.collector_name AS receipt_collector_name,
        c.collector_phone AS receipt_collector_phone,
        c.collector_kind AS receipt_collector_kind,
        c.authorization_reference AS receipt_authorization_reference,
        c.acknowledgement AS receipt_acknowledgement,
        c.status AS receipt_status,
        v.facility_code AS validator_facility_code,
        v.given_name AS validator_given_name,
        v.family_name AS validator_family_name,
        v.phone AS validator_phone,
        v.employment_start_date AS validator_employment_start_date,
        v.status AS validator_status,
        co.facility_code AS coordinator_facility_code,
        co.given_name AS coordinator_given_name,
        co.family_name AS coordinator_family_name,
        co.phone AS coordinator_phone,
        co.employment_start_date AS coordinator_employment_start_date,
        co.status AS coordinator_status,
        op.facility_code AS operator_facility_code,
        op.given_name AS operator_given_name,
        op.family_name AS operator_family_name,
        op.phone AS operator_phone,
        op.employment_start_date AS operator_employment_start_date,
        op.status AS operator_status,
        i.facility_code AS inspector_facility_code,
        i.given_name AS inspector_given_name,
        i.family_name AS inspector_family_name,
        i.phone AS inspector_phone,
        i.employment_start_date AS inspector_employment_start_date,
        i.status AS inspector_status,
        iss.facility_code AS issuer_facility_code,
        iss.given_name AS issuer_given_name,
        iss.family_name AS issuer_family_name,
        iss.phone AS issuer_phone,
        iss.employment_start_date AS issuer_employment_start_date,
        iss.status AS issuer_status,
        fc.contact_number AS facility_contact_number,
        ac.contact_number AS artisan_contact_number,
        bm.material_name AS surface_material_name,
        ph.photo_ref AS outcome_photo_ref,
        vr.role_name AS validator_role_name,
        cor.role_name AS coordinator_role_name,
        opr.role_name AS operator_role_name,
        ir.role_name AS inspector_role_name,
        issr.role_name AS issuer_role_name
    FROM n_load_allocation a
    JOIN n_firing_request q ON q.request_no = a.request_no
    JOIN n_firing_load l ON l.load_no = a.load_no AND l.profile_code = q.profile_code
    JOIN n_kiln k ON k.kiln_no = l.kiln_no
    JOIN n_firing_profile p ON p.profile_code = l.profile_code AND p.facility_code = k.facility_code
    JOIN n_facility f ON f.facility_code = k.facility_code
    JOIN n_pottery_batch b ON b.batch_no = q.batch_no
    JOIN n_artisan ar ON ar.artisan_no = b.artisan_no
    JOIN n_firing_run r ON r.load_no = l.load_no
    JOIN n_outcome_record o ON o.request_no = a.request_no AND o.load_no = a.load_no
    JOIN n_collection_receipt c ON c.request_no = a.request_no AND c.load_no = a.load_no
    JOIN n_staff v ON v.staff_no = q.validator_staff_no
    JOIN fc_copy_34_0 co ON co.staff_no = l.coordinator_staff_no AND co.facility_code = k.facility_code
    JOIN fc_copy_34_1 op ON op.staff_no = r.operator_staff_no
    JOIN fc_copy_34_2 i ON i.staff_no = o.inspector_staff_no
    JOIN fc_copy_34_3 iss ON iss.staff_no = c.issued_by_staff_no
    JOIN n_facility_contact fc ON fc.facility_code = f.facility_code
    JOIN n_artisan_contact ac ON ac.artisan_no = ar.artisan_no
    JOIN n_batch_surface_material bm ON bm.batch_no = b.batch_no
    JOIN n_outcome_photo ph ON ph.request_no = o.request_no AND ph.load_no = o.load_no
     AND ph.outcome_category = o.outcome_category
    JOIN n_staff_role vr ON vr.staff_no = v.staff_no
    JOIN fc_copy_34_4 cor ON cor.staff_no = co.staff_no
    JOIN fc_copy_34_5 opr ON opr.staff_no = op.staff_no
    JOIN fc_copy_34_6 ir ON ir.staff_no = i.staff_no
    JOIN fc_copy_34_7 issr ON issr.staff_no = iss.staff_no;
    DROP TEMPORARY TABLE fc_copy_34_0;
    DROP TEMPORARY TABLE fc_copy_34_1;
    DROP TEMPORARY TABLE fc_copy_34_2;
    DROP TEMPORARY TABLE fc_copy_34_3;
    DROP TEMPORARY TABLE fc_copy_34_4;
    DROP TEMPORARY TABLE fc_copy_34_5;
    DROP TEMPORARY TABLE fc_copy_34_6;
    DROP TEMPORARY TABLE fc_copy_34_7;
    -- Group identical rows, including NULLs. Positive counts are missing
    -- copies and negative counts are extra copies. Duplicates count separately.
    CREATE TEMPORARY TABLE fc_diff_1 AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM u_source a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM r1 b
        ) combined_rows
        GROUP BY
            `kiln_facility_code`, `site_name`, `site_address_line`, `site_city`, `site_state`,
            `site_postal_code`, `site_opening_date`, `site_status`, `kiln_no`, `kiln_label`,
            `kiln_kiln_type`, `kiln_energy_source`, `kiln_chamber_capacity_m3`,
            `kiln_usable_shelf_area_m2`, `kiln_max_safe_temperature_c`, `kiln_commissioned_on`,
            `kiln_status`, `load_profile_code`, `profile_facility_code`, `profile_name`,
            `profile_firing_stage`, `profile_atmosphere`, `profile_target_peak_c`,
            `profile_ramp_schedule`, `profile_soak_minutes`, `profile_cooling_requirement`,
            `profile_safety_notes`, `profile_status`, `artisan_no`, `artisan_given_name`,
            `artisan_family_name`, `artisan_address_line`, `artisan_city`, `artisan_state`,
            `artisan_postal_code`, `artisan_craft_speciality`, `artisan_joined_on`, `artisan_status`,
            `batch_no`, `batch_prepared_on`, `batch_product_type`, `batch_clay_body`,
            `batch_original_piece_count`, `batch_max_length_cm`, `batch_max_width_cm`,
            `batch_max_height_cm`, `batch_estimated_shelf_area_m2`, `batch_handling_notes`,
            `batch_status`, `request_no`, `request_profile_code`, `request_submitted_at`,
            `request_required_by`, `requested_piece_count`, `request_estimated_shelf_area_m2`,
            `request_priority`, `request_special_instructions`, `validator_staff_no`,
            `request_validated_at`, `request_validation_notes`, `request_status`, `load_no`,
            `coordinator_staff_no`, `load_planned_at`, `load_confirmed_at`, `load_estimated_run_charge`,
            `load_final_run_charge`, `load_rounding_adjustment`, `load_status`,
            `allocation_accepted_piece_count`, `allocation_actual_loaded_piece_count`,
            `allocation_shelf_zone`, `allocation_occupied_shelf_area_m2`, `allocation_allocated_at`,
            `allocation_quoted_charge_share`, `allocation_final_charge_share`, `allocation_status`,
            `run_no`, `operator_staff_no`, `run_safety_approved_at`, `run_started_at`, `run_ended_at`,
            `run_peak_temperature_c`, `run_actual_soak_minutes`, `run_actual_atmosphere`,
            `run_energy_consumed_kwh`, `run_variance_notes`, `run_status`, `outcome_category`,
            `outcome_piece_count`, `outcome_severity`, `outcome_notes`, `outcome_inspected_at`,
            `inspector_staff_no`, `receipt_no`, `issuer_staff_no`, `receipt_issued_at`,
            `receipt_returned_piece_count`, `receipt_amount_received`, `receipt_payment_mode`,
            `receipt_external_reference`, `receipt_collector_name`, `receipt_collector_phone`,
            `receipt_collector_kind`, `receipt_authorization_reference`, `receipt_acknowledgement`,
            `receipt_status`, `validator_facility_code`, `validator_given_name`, `validator_family_name`,
            `validator_phone`, `validator_employment_start_date`, `validator_status`,
            `coordinator_facility_code`, `coordinator_given_name`, `coordinator_family_name`,
            `coordinator_phone`, `coordinator_employment_start_date`, `coordinator_status`,
            `operator_facility_code`, `operator_given_name`, `operator_family_name`, `operator_phone`,
            `operator_employment_start_date`, `operator_status`, `inspector_facility_code`,
            `inspector_given_name`, `inspector_family_name`, `inspector_phone`,
            `inspector_employment_start_date`, `inspector_status`, `issuer_facility_code`,
            `issuer_given_name`, `issuer_family_name`, `issuer_phone`, `issuer_employment_start_date`,
            `issuer_status`, `facility_contact_number`, `artisan_contact_number`, `surface_material_name`,
            `outcome_photo_ref`, `validator_role_name`, `coordinator_role_name`, `operator_role_name`,
            `inspector_role_name`, `issuer_role_name`
        HAVING SUM(fc_sign) <> 0;
    CREATE TEMPORARY TABLE fc_diff_2 AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM u_source a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM r2 b
        ) combined_rows
        GROUP BY
            `kiln_facility_code`, `site_name`, `site_address_line`, `site_city`, `site_state`,
            `site_postal_code`, `site_opening_date`, `site_status`, `kiln_no`, `kiln_label`,
            `kiln_kiln_type`, `kiln_energy_source`, `kiln_chamber_capacity_m3`,
            `kiln_usable_shelf_area_m2`, `kiln_max_safe_temperature_c`, `kiln_commissioned_on`,
            `kiln_status`, `load_profile_code`, `profile_facility_code`, `profile_name`,
            `profile_firing_stage`, `profile_atmosphere`, `profile_target_peak_c`,
            `profile_ramp_schedule`, `profile_soak_minutes`, `profile_cooling_requirement`,
            `profile_safety_notes`, `profile_status`, `artisan_no`, `artisan_given_name`,
            `artisan_family_name`, `artisan_address_line`, `artisan_city`, `artisan_state`,
            `artisan_postal_code`, `artisan_craft_speciality`, `artisan_joined_on`, `artisan_status`,
            `batch_no`, `batch_prepared_on`, `batch_product_type`, `batch_clay_body`,
            `batch_original_piece_count`, `batch_max_length_cm`, `batch_max_width_cm`,
            `batch_max_height_cm`, `batch_estimated_shelf_area_m2`, `batch_handling_notes`,
            `batch_status`, `request_no`, `request_profile_code`, `request_submitted_at`,
            `request_required_by`, `requested_piece_count`, `request_estimated_shelf_area_m2`,
            `request_priority`, `request_special_instructions`, `validator_staff_no`,
            `request_validated_at`, `request_validation_notes`, `request_status`, `load_no`,
            `coordinator_staff_no`, `load_planned_at`, `load_confirmed_at`, `load_estimated_run_charge`,
            `load_final_run_charge`, `load_rounding_adjustment`, `load_status`,
            `allocation_accepted_piece_count`, `allocation_actual_loaded_piece_count`,
            `allocation_shelf_zone`, `allocation_occupied_shelf_area_m2`, `allocation_allocated_at`,
            `allocation_quoted_charge_share`, `allocation_final_charge_share`, `allocation_status`,
            `run_no`, `operator_staff_no`, `run_safety_approved_at`, `run_started_at`, `run_ended_at`,
            `run_peak_temperature_c`, `run_actual_soak_minutes`, `run_actual_atmosphere`,
            `run_energy_consumed_kwh`, `run_variance_notes`, `run_status`, `outcome_category`,
            `outcome_piece_count`, `outcome_severity`, `outcome_notes`, `outcome_inspected_at`,
            `inspector_staff_no`, `receipt_no`, `issuer_staff_no`, `receipt_issued_at`,
            `receipt_returned_piece_count`, `receipt_amount_received`, `receipt_payment_mode`,
            `receipt_external_reference`, `receipt_collector_name`, `receipt_collector_phone`,
            `receipt_collector_kind`, `receipt_authorization_reference`, `receipt_acknowledgement`,
            `receipt_status`, `validator_facility_code`, `validator_given_name`, `validator_family_name`,
            `validator_phone`, `validator_employment_start_date`, `validator_status`,
            `coordinator_facility_code`, `coordinator_given_name`, `coordinator_family_name`,
            `coordinator_phone`, `coordinator_employment_start_date`, `coordinator_status`,
            `operator_facility_code`, `operator_given_name`, `operator_family_name`, `operator_phone`,
            `operator_employment_start_date`, `operator_status`, `inspector_facility_code`,
            `inspector_given_name`, `inspector_family_name`, `inspector_phone`,
            `inspector_employment_start_date`, `inspector_status`, `issuer_facility_code`,
            `issuer_given_name`, `issuer_family_name`, `issuer_phone`, `issuer_employment_start_date`,
            `issuer_status`, `facility_contact_number`, `artisan_contact_number`, `surface_material_name`,
            `outcome_photo_ref`, `validator_role_name`, `coordinator_role_name`, `operator_role_name`,
            `inspector_role_name`, `issuer_role_name`
        HAVING SUM(fc_sign) <> 0;
    CREATE TEMPORARY TABLE fc_diff_3 AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM u_source a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM r3 b
        ) combined_rows
        GROUP BY
            `kiln_facility_code`, `site_name`, `site_address_line`, `site_city`, `site_state`,
            `site_postal_code`, `site_opening_date`, `site_status`, `kiln_no`, `kiln_label`,
            `kiln_kiln_type`, `kiln_energy_source`, `kiln_chamber_capacity_m3`,
            `kiln_usable_shelf_area_m2`, `kiln_max_safe_temperature_c`, `kiln_commissioned_on`,
            `kiln_status`, `load_profile_code`, `profile_facility_code`, `profile_name`,
            `profile_firing_stage`, `profile_atmosphere`, `profile_target_peak_c`,
            `profile_ramp_schedule`, `profile_soak_minutes`, `profile_cooling_requirement`,
            `profile_safety_notes`, `profile_status`, `artisan_no`, `artisan_given_name`,
            `artisan_family_name`, `artisan_address_line`, `artisan_city`, `artisan_state`,
            `artisan_postal_code`, `artisan_craft_speciality`, `artisan_joined_on`, `artisan_status`,
            `batch_no`, `batch_prepared_on`, `batch_product_type`, `batch_clay_body`,
            `batch_original_piece_count`, `batch_max_length_cm`, `batch_max_width_cm`,
            `batch_max_height_cm`, `batch_estimated_shelf_area_m2`, `batch_handling_notes`,
            `batch_status`, `request_no`, `request_profile_code`, `request_submitted_at`,
            `request_required_by`, `requested_piece_count`, `request_estimated_shelf_area_m2`,
            `request_priority`, `request_special_instructions`, `validator_staff_no`,
            `request_validated_at`, `request_validation_notes`, `request_status`, `load_no`,
            `coordinator_staff_no`, `load_planned_at`, `load_confirmed_at`, `load_estimated_run_charge`,
            `load_final_run_charge`, `load_rounding_adjustment`, `load_status`,
            `allocation_accepted_piece_count`, `allocation_actual_loaded_piece_count`,
            `allocation_shelf_zone`, `allocation_occupied_shelf_area_m2`, `allocation_allocated_at`,
            `allocation_quoted_charge_share`, `allocation_final_charge_share`, `allocation_status`,
            `run_no`, `operator_staff_no`, `run_safety_approved_at`, `run_started_at`, `run_ended_at`,
            `run_peak_temperature_c`, `run_actual_soak_minutes`, `run_actual_atmosphere`,
            `run_energy_consumed_kwh`, `run_variance_notes`, `run_status`, `outcome_category`,
            `outcome_piece_count`, `outcome_severity`, `outcome_notes`, `outcome_inspected_at`,
            `inspector_staff_no`, `receipt_no`, `issuer_staff_no`, `receipt_issued_at`,
            `receipt_returned_piece_count`, `receipt_amount_received`, `receipt_payment_mode`,
            `receipt_external_reference`, `receipt_collector_name`, `receipt_collector_phone`,
            `receipt_collector_kind`, `receipt_authorization_reference`, `receipt_acknowledgement`,
            `receipt_status`, `validator_facility_code`, `validator_given_name`, `validator_family_name`,
            `validator_phone`, `validator_employment_start_date`, `validator_status`,
            `coordinator_facility_code`, `coordinator_given_name`, `coordinator_family_name`,
            `coordinator_phone`, `coordinator_employment_start_date`, `coordinator_status`,
            `operator_facility_code`, `operator_given_name`, `operator_family_name`, `operator_phone`,
            `operator_employment_start_date`, `operator_status`, `inspector_facility_code`,
            `inspector_given_name`, `inspector_family_name`, `inspector_phone`,
            `inspector_employment_start_date`, `inspector_status`, `issuer_facility_code`,
            `issuer_given_name`, `issuer_family_name`, `issuer_phone`, `issuer_employment_start_date`,
            `issuer_status`, `facility_contact_number`, `artisan_contact_number`, `surface_material_name`,
            `outcome_photo_ref`, `validator_role_name`, `coordinator_role_name`, `operator_role_name`,
            `inspector_role_name`, `issuer_role_name`
        HAVING SUM(fc_sign) <> 0;
    SELECT
      (SELECT count(*) FROM u_source) AS source_rows,
      (SELECT count(*) FROM r1) AS stage_1nf_rows,
      (SELECT count(*) FROM r2) AS stage_2nf_rows,
      (SELECT count(*) FROM r3) AS normalized_rows,
      (SELECT COALESCE(SUM(ABS(delta)),0) FROM fc_diff_1) AS differences_1nf,
      (SELECT COALESCE(SUM(ABS(delta)),0) FROM fc_diff_2) AS differences_2nf,
      d.missing_rows AS missing_after_rejoin,
      d.extra_rows AS extra_after_rejoin,
      (SELECT count(*) FROM firing_request q WHERE NOT EXISTS
        (SELECT 1 FROM load_allocation a WHERE a.request_no = q.request_no))
        AS unallocated_requests,
      (SELECT count(*) FROM firing_load l WHERE NOT EXISTS
        (SELECT 1 FROM firing_run r WHERE r.load_no = l.load_no)) AS loads_without_runs,
      (SELECT count(*) FROM load_allocation a WHERE NOT EXISTS
        (SELECT 1 FROM outcome_record o WHERE (o.request_no, o.load_no) =
          (a.request_no, a.load_no))) AS allocations_without_outcomes,
      (SELECT count(*) FROM load_allocation a WHERE NOT EXISTS
        (SELECT 1 FROM collection_receipt c WHERE (c.request_no, c.load_no) =
          (a.request_no, a.load_no))) AS allocations_without_receipts
    FROM (SELECT COALESCE(SUM(GREATEST(delta,0)),0) AS missing_rows,
                 COALESCE(SUM(GREATEST(-delta,0)),0) AS extra_rows
          FROM fc_diff_3) d;
    DROP TEMPORARY TABLE fc_diff_1, fc_diff_2, fc_diff_3;
    DROP TEMPORARY TABLE a2_owner;
    DROP TEMPORARY TABLE h2_outcome;
    DROP TEMPORARY TABLE n_artisan;
    DROP TEMPORARY TABLE n_artisan_contact;
    DROP TEMPORARY TABLE n_batch_surface_material;
    DROP TEMPORARY TABLE n_collection_receipt;
    DROP TEMPORARY TABLE n_facility;
    DROP TEMPORARY TABLE n_facility_contact;
    DROP TEMPORARY TABLE n_firing_load;
    DROP TEMPORARY TABLE n_firing_profile;
    DROP TEMPORARY TABLE n_firing_request;
    DROP TEMPORARY TABLE n_firing_run;
    DROP TEMPORARY TABLE n_kiln;
    DROP TEMPORARY TABLE n_load_allocation;
    DROP TEMPORARY TABLE n_outcome_photo;
    DROP TEMPORARY TABLE n_outcome_record;
    DROP TEMPORARY TABLE n_pottery_batch;
    DROP TEMPORARY TABLE n_staff;
    DROP TEMPORARY TABLE n_staff_role;
    DROP TEMPORARY TABLE r1;
    DROP TEMPORARY TABLE r2;
    DROP TEMPORARY TABLE r3;
    DROP TEMPORARY TABLE sat_artisan_contacts;
    DROP TEMPORARY TABLE sat_batch_materials;
    DROP TEMPORARY TABLE sat_coordinator_roles;
    DROP TEMPORARY TABLE sat_facility_contacts;
    DROP TEMPORARY TABLE sat_inspector_roles;
    DROP TEMPORARY TABLE sat_issuer_roles;
    DROP TEMPORARY TABLE sat_operator_roles;
    DROP TEMPORARY TABLE sat_outcome_photos;
    DROP TEMPORARY TABLE sat_validator_roles;
    DROP TEMPORARY TABLE u1_core;
    DROP TEMPORARY TABLE u2_core;
    DROP TEMPORARY TABLE u_source;
    DROP TEMPORARY TABLE w2_receipt;
    COMMIT;
END$$
DELIMITER ;
CALL fc_roundtrip();

DELIMITER $$
CREATE PROCEDURE fc_check_business()
BEGIN
    DECLARE v_lock INT DEFAULT 0;
    DECLARE v_safe BOOL DEFAULT @@SESSION.sql_safe_updates;
    DECLARE v_errno INT DEFAULT 0;
    DECLARE v_detail TEXT;
    DECLARE v_msg VARCHAR(128);
    DECLARE v_state CHAR(5);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET SESSION sql_safe_updates = v_safe;
        IF v_lock = 1 THEN DO RELEASE_LOCK(CONCAT(DATABASE(),'.writer')); END IF;
        RESIGNAL;
    END;
    SET v_lock = GET_LOCK(CONCAT(DATABASE(),'.writer'),10);
    IF COALESCE(v_lock,0) <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Writer lock unavailable';
    END IF;
    SET SESSION sql_safe_updates = 0;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    START TRANSACTION;
    CREATE TEMPORARY TABLE business_test_results (
        test_no INT PRIMARY KEY, rule TEXT, operation TEXT,
        expected_state CHAR(5), actual_state CHAR(5), result TEXT, detail TEXT
    );
    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE firing_request SET profile_code='KH-B01' WHERE request_no=403;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 1 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (1, 'Profile mismatch on UPDATE',
        'UPDATE firing_request SET profile_code=''KH-B01'' WHERE request_no=403;',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO firing_request VALUES (408,304,'KH-B01','2026-11-12 09:00',NULL,6,
                    0.11,'Normal',NULL,101,'2026-11-12 10:00','Checked','FullyAllocated');
                INSERT INTO load_allocation VALUES (408,503,6,NULL,'Other',0.11,
                    '2026-11-12 10:10',50,NULL,'Reserved');
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 2 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (2, 'Profile mismatch on INSERT',
        'INSERT INTO firing_request VALUES (408,304,''KH-B01'',''2026-11-12 09:00'',NULL,6, 0.11,''Normal'',NULL,101,''2026-11-12 10:00'',''Checked'',''FullyAllocated''); INSERT INTO load_allocation VALUES (408,503,6,NULL,''Other'',0.11, ''2026-11-12 10:10'',50,NULL,''Reserved'');',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE load_allocation SET occupied_shelf_area_m2=2.0 WHERE (request_no,load_no)=(403,503);
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 3 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (3, 'Shelf capacity on UPDATE',
        'UPDATE load_allocation SET occupied_shelf_area_m2=2.0 WHERE (request_no,load_no)=(403,503);',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE load_allocation SET accepted_piece_count=7 WHERE (request_no,load_no)=(403,503);
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 4 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (4, 'Request total on UPDATE',
        'UPDATE load_allocation SET accepted_piece_count=7 WHERE (request_no,load_no)=(403,503);',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE firing_load SET profile_code='PT-G01' WHERE load_no=503;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 5 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (5, 'Facility mismatch on UPDATE',
        'UPDATE firing_load SET profile_code=''PT-G01'' WHERE load_no=503;',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE firing_load SET coordinator_staff_no=102 WHERE load_no=503;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 6 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (6, 'Wrong staff role on UPDATE',
        'UPDATE firing_load SET coordinator_staff_no=102 WHERE load_no=503;',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO firing_load VALUES (504,201,'KH-G01',102,'2026-11-13 09:00',NULL,
                    100,NULL,0,'Forming');
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 7 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (7, 'Wrong staff role on INSERT',
        'INSERT INTO firing_load VALUES (504,201,''KH-G01'',102,''2026-11-13 09:00'',NULL, 100,NULL,0,''Forming'');',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE staff SET status='Suspended' WHERE staff_no=101;
                INSERT INTO firing_load VALUES (504,201,'KH-G01',101,'2026-11-13 09:00',NULL,
                    100,NULL,0,'Forming');
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 8 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (8, 'Suspended staff at new event',
        'UPDATE staff SET status=''Suspended'' WHERE staff_no=101; INSERT INTO firing_load VALUES (504,201,''KH-G01'',101,''2026-11-13 09:00'',NULL, 100,NULL,0,''Forming'');',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE kiln SET max_safe_temperature_c=1000 WHERE kiln_no=201;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 9 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (9, 'Kiln temperature on UPDATE',
        'UPDATE kiln SET max_safe_temperature_c=1000 WHERE kiln_no=201;',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO firing_request VALUES (408,304,'KH-G01','2026-11-12 09:00',NULL,6,
                    0.11,'Normal',NULL,101,'2026-11-12 10:00','Checked','FullyAllocated');
                INSERT INTO load_allocation VALUES (408,503,6,NULL,'Upper-A',0.11,
                    '2026-11-12 10:10',50,NULL,'Reserved');
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1062 OR v_state <> '23000' THEN
        SET v_msg=LEFT(CONCAT('Test 10 expected 1062, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (10, 'Exclusive shelf zone on INSERT',
        'INSERT INTO firing_request VALUES (408,304,''KH-G01'',''2026-11-12 09:00'',NULL,6, 0.11,''Normal'',NULL,101,''2026-11-12 10:00'',''Checked'',''FullyAllocated''); INSERT INTO load_allocation VALUES (408,503,6,NULL,''Upper-A'',0.11, ''2026-11-12 10:10'',50,NULL,''Reserved'');',
        '23000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO collection_receipt SELECT 799,request_no,load_no,issued_by_staff_no,
                    '2026-11-12 14:00',1,0,NULL,NULL,collector_name,collector_phone,collector_kind,
                    authorization_reference,'Extra pickup','Completed' FROM collection_receipt WHERE receipt_no=701;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 11 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (11, 'Over-collection on INSERT',
        'INSERT INTO collection_receipt SELECT 799,request_no,load_no,issued_by_staff_no, ''2026-11-12 14:00'',1,0,NULL,NULL,collector_name,collector_phone,collector_kind, authorization_reference,''Extra pickup'',''Completed'' FROM collection_receipt WHERE receipt_no=701;',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO collection_receipt SELECT 799,request_no,load_no,issued_by_staff_no,
                    '2026-11-12 14:00',0,1,'Cash',NULL,collector_name,collector_phone,collector_kind,
                    authorization_reference,'Extra payment','Completed' FROM collection_receipt WHERE receipt_no=701;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 12 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (12, 'Over-payment on INSERT',
        'INSERT INTO collection_receipt SELECT 799,request_no,load_no,issued_by_staff_no, ''2026-11-12 14:00'',0,1,''Cash'',NULL,collector_name,collector_phone,collector_kind, authorization_reference,''Extra payment'',''Completed'' FROM collection_receipt WHERE receipt_no=701;',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        DELETE FROM staff_role WHERE staff_no=101;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 13 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (13, 'Last role on DELETE',
        'DELETE FROM staff_role WHERE staff_no=101;',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO firing_load VALUES (504,201,'KH-G01',101,'2026-11-13 09:00',NULL,
                    100,NULL,0,'Forming');
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 14 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (14, 'Load minimum on INSERT',
        'INSERT INTO firing_load VALUES (504,201,''KH-G01'',101,''2026-11-13 09:00'',NULL, 100,NULL,0,''Forming'');',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO facility VALUES ('FC-X','Test','Lane','Khurja','UP','203131','2026-11-12','Active');
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 15 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (15, 'Active facility minimum on INSERT',
        'INSERT INTO facility VALUES (''FC-X'',''Test'',''Lane'',''Khurja'',''UP'',''203131'',''2026-11-12'',''Active'');',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        DELETE FROM load_allocation WHERE (request_no,load_no)=(403,503);
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 16 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (16, 'Last allocation on DELETE',
        'DELETE FROM load_allocation WHERE (request_no,load_no)=(403,503);',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE firing_load SET status='Confirmed',confirmed_at='2026-11-12 10:00' WHERE load_no=503;
                INSERT INTO firing_request VALUES (408,304,'KH-G01','2026-11-12 09:00',NULL,6,
                    0.11,'Normal',NULL,101,'2026-11-12 10:00','Checked','FullyAllocated');
                INSERT INTO load_allocation VALUES (408,503,6,NULL,'Other',0.11,
                    '2026-11-12 10:10',50,NULL,'Reserved');
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 17 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (17, 'New reservation after confirmation',
        'UPDATE firing_load SET status=''Confirmed'',confirmed_at=''2026-11-12 10:00'' WHERE load_no=503; INSERT INTO firing_request VALUES (408,304,''KH-G01'',''2026-11-12 09:00'',NULL,6, 0.11,''Normal'',NULL,101,''2026-11-12 10:00'',''Checked'',''FullyAllocated''); INSERT INTO load_allocation VALUES (408,503,6,NULL,''Other'',0.11, ''2026-11-12 10:10'',50,NULL,''Reserved'');',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE firing_load SET status='Confirmed',confirmed_at='2026-11-12 10:00' WHERE load_no=503;
                UPDATE load_allocation SET accepted_piece_count=7 WHERE (request_no,load_no)=(403,503);
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 18 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (18, 'Increase after confirmation',
        'UPDATE firing_load SET status=''Confirmed'',confirmed_at=''2026-11-12 10:00'' WHERE load_no=503; UPDATE load_allocation SET accepted_piece_count=7 WHERE (request_no,load_no)=(403,503);',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE firing_profile SET target_peak_c=1055 WHERE profile_code='KH-G01';
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 19 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (19, 'Used profile immutability',
        'UPDATE firing_profile SET target_peak_c=1055 WHERE profile_code=''KH-G01'';',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE load_allocation SET final_charge_share=399 WHERE (request_no,load_no)=(401,501);
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 20 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (20, 'Closed history on UPDATE',
        'UPDATE load_allocation SET final_charge_share=399 WHERE (request_no,load_no)=(401,501);',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        DELETE FROM collection_receipt WHERE receipt_no=701;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 21 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (21, 'Receipt deletion protection',
        'DELETE FROM collection_receipt WHERE receipt_no=701;',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        INSERT INTO outcome_record VALUES (403,503,'Acceptable',6,'None',NULL,'2026-11-12 15:00',104);
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 22 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (22, 'Inspection before cooling',
        'INSERT INTO outcome_record VALUES (403,503,''Acceptable'',6,''None'',NULL,''2026-11-12 15:00'',104);',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE firing_load SET status='Closed',confirmed_at='2026-11-12 10:00',
                    final_run_charge=250 WHERE load_no=503;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 23 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (23, 'Close without run/outcomes',
        'UPDATE firing_load SET status=''Closed'',confirmed_at=''2026-11-12 10:00'', final_run_charge=250 WHERE load_no=503;',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        DELETE FROM batch_surface_material WHERE batch_no=303;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 24 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (24, 'Material declaration on DELETE',
        'DELETE FROM batch_surface_material WHERE batch_no=303;',
        '45000', v_state, 'Rejected', v_detail);

    UPDATE firing_load SET status='Confirmed',confirmed_at='2026-11-12 10:00' WHERE load_no=503;
    UPDATE load_allocation SET accepted_piece_count=5,actual_loaded_piece_count=5,
        occupied_shelf_area_m2=0.3000,status='Loaded' WHERE (request_no,load_no)=(403,503);
    INSERT INTO firing_run VALUES (603,503,102,'2026-11-12 10:40','2026-11-12 11:00',
        NULL,NULL,NULL,NULL,NULL,NULL,'Started');
    UPDATE firing_load SET status='Firing' WHERE load_no=503;
    CALL fc_assert_business_rules();
    INSERT INTO business_test_results VALUES (25,'Downward loading reconciliation and valid run',
        'Confirm, reduce reservation, authorize operator, start run','00000','00000','Accepted','Checks passed');
    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE firing_run SET status='Completed',ended_at='2026-11-12 13:00',
                    peak_temperature_c=1060,actual_soak_minutes=15,actual_atmosphere='Oxidation',
                    energy_consumed_kwh=20 WHERE run_no=603;
                UPDATE firing_load SET status='Cooling' WHERE load_no=503;
                UPDATE load_allocation SET status='Ready',final_charge_share=250
                    WHERE (request_no,load_no)=(403,503);
                INSERT INTO outcome_record VALUES (403,503,'Acceptable',6,'None',NULL,
                    '2026-11-12 14:00',104);
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 27 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (27, 'Outcome total after a completed run',
        'UPDATE firing_run SET status=''Completed'',ended_at=''2026-11-12 13:00'', peak_temperature_c=1060,actual_soak_minutes=15,actual_atmosphere=''Oxidation'', energy_consumed_kwh=20 WHERE run_no=603; UPDATE firing_load SET status=''Cooling'' WHERE load_no=503; UPDATE load_allocation SET status=''Ready'',final_charge_share=250 WHERE (request_no,load_no)=(403,503); INSERT INTO outcome_record VALUES (403,503,''Acceptable'',6,''None'',NULL, ''2026-11-12 14:00'',104);',
        '45000', v_state, 'Rejected', v_detail);

    SAVEPOINT fc_trial;
    SET v_errno=0, v_detail='', v_state='00000';
    BEGIN
        DECLARE EXIT HANDLER FOR SQLEXCEPTION
        BEGIN
            /*!50604 GET DIAGNOSTICS CONDITION 1 v_state=RETURNED_SQLSTATE,
                v_errno=MYSQL_ERRNO, v_detail=MESSAGE_TEXT; */
        END;
        UPDATE firing_run SET status='Completed',ended_at='2026-11-12 13:00',
                    peak_temperature_c=1060,actual_soak_minutes=15,actual_atmosphere='Oxidation',
                    energy_consumed_kwh=20 WHERE run_no=603;
                UPDATE firing_load SET status='Cooling' WHERE load_no=503;
                UPDATE load_allocation SET status='Ready',final_charge_share=250
                    WHERE (request_no,load_no)=(403,503);
                INSERT INTO outcome_record VALUES (403,503,'Acceptable',5,'None',NULL,
                    '2026-11-12 14:00',104);
                UPDATE firing_load SET status='Closed',final_run_charge=249 WHERE load_no=503;
        CALL fc_assert_business_rules();
    END;
    ROLLBACK TO SAVEPOINT fc_trial;
    IF v_errno <> 1644 OR v_state <> '45000' THEN
        SET v_msg=LEFT(CONCAT('Test 28 expected 1644, got ',v_errno,' ',v_detail),128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT=v_msg;
    END IF;
    INSERT INTO business_test_results VALUES (28, 'Final shared-charge reconciliation',
        'UPDATE firing_run SET status=''Completed'',ended_at=''2026-11-12 13:00'', peak_temperature_c=1060,actual_soak_minutes=15,actual_atmosphere=''Oxidation'', energy_consumed_kwh=20 WHERE run_no=603; UPDATE firing_load SET status=''Cooling'' WHERE load_no=503; UPDATE load_allocation SET status=''Ready'',final_charge_share=250 WHERE (request_no,load_no)=(403,503); INSERT INTO outcome_record VALUES (403,503,''Acceptable'',5,''None'',NULL, ''2026-11-12 14:00'',104); UPDATE firing_load SET status=''Closed'',final_run_charge=249 WHERE load_no=503;',
        '45000', v_state, 'Rejected', v_detail);

    UPDATE staff SET status='Suspended' WHERE staff_no=104;
    CALL fc_assert_business_rules();
    INSERT INTO business_test_results VALUES (26,'Past events survive later suspension',
        'Suspend staff 104 after their recorded events','00000','00000','Accepted','History remains valid');

    SELECT test_no,rule,expected_state,actual_state,result,detail FROM business_test_results ORDER BY test_no;
    SELECT test_no,operation FROM business_test_results ORDER BY test_no;
    DROP TEMPORARY TABLE business_test_results;
    ROLLBACK;
    SET SESSION sql_safe_updates = v_safe;
    DO RELEASE_LOCK(CONCAT(DATABASE(),'.writer'));
END$$
DELIMITER ;
CALL fc_check_business();
SELECT (SELECT status FROM firingcircle_wb3.firing_load WHERE load_no=503) AS load_503_status,
    (SELECT status FROM firingcircle_wb3.staff WHERE staff_no=104) AS staff_104_status,
    (SELECT COUNT(*) FROM firingcircle_wb3.firing_run WHERE run_no=603) AS trial_runs_retained;

DELIMITER $$
CREATE PROCEDURE fc_complete_recovery()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    START TRANSACTION WITH CONSISTENT SNAPSHOT;
    CREATE TEMPORARY TABLE source_facility AS SELECT * FROM facility;
    CREATE TEMPORARY TABLE source_staff AS SELECT * FROM staff;
    CREATE TEMPORARY TABLE source_artisan AS SELECT * FROM artisan;
    CREATE TEMPORARY TABLE source_kiln AS SELECT * FROM kiln;
    CREATE TEMPORARY TABLE source_firing_profile AS SELECT * FROM firing_profile;
    CREATE TEMPORARY TABLE source_pottery_batch AS SELECT * FROM pottery_batch;
    CREATE TEMPORARY TABLE source_firing_request AS SELECT * FROM firing_request;
    CREATE TEMPORARY TABLE source_firing_load AS SELECT * FROM firing_load;
    CREATE TEMPORARY TABLE source_load_allocation AS SELECT * FROM load_allocation;
    CREATE TEMPORARY TABLE source_firing_run AS SELECT * FROM firing_run;
    CREATE TEMPORARY TABLE source_outcome_record AS SELECT * FROM outcome_record;
    CREATE TEMPORARY TABLE source_collection_receipt AS SELECT * FROM collection_receipt;
    CREATE TEMPORARY TABLE source_facility_contact AS SELECT * FROM facility_contact;
    CREATE TEMPORARY TABLE source_staff_role AS SELECT * FROM staff_role;
    CREATE TEMPORARY TABLE source_artisan_contact AS SELECT * FROM artisan_contact;
    CREATE TEMPORARY TABLE source_batch_surface_material AS SELECT * FROM batch_surface_material;
    CREATE TEMPORARY TABLE source_outcome_photo AS SELECT * FROM outcome_photo;
    CREATE TEMPORARY TABLE complete_source (
        row_kind VARCHAR(32) CHARACTER SET ascii NOT NULL,
        key_part1 VARBINARY(160) NOT NULL,
        key_part2 VARBINARY(800) NOT NULL,
        key_part3 VARBINARY(96) NOT NULL,
        key_part4 VARBINARY(1920) NOT NULL,
        `facility__facility_code` VARCHAR(16),
        `facility__name` VARCHAR(120),
        `facility__address_line` VARCHAR(180),
        `facility__city` VARCHAR(60),
        `facility__state` VARCHAR(60),
        `facility__postal_code` VARCHAR(12),
        `facility__opening_date` DATE,
        `facility__status` VARCHAR(12),
        `staff__staff_no` BIGINT,
        `staff__facility_code` VARCHAR(16),
        `staff__given_name` VARCHAR(60),
        `staff__family_name` VARCHAR(60),
        `staff__phone` VARCHAR(20),
        `staff__employment_start_date` DATE,
        `staff__status` VARCHAR(12),
        `artisan__artisan_no` BIGINT,
        `artisan__given_name` VARCHAR(60),
        `artisan__family_name` VARCHAR(60),
        `artisan__address_line` VARCHAR(180),
        `artisan__city` VARCHAR(60),
        `artisan__state` VARCHAR(60),
        `artisan__postal_code` VARCHAR(12),
        `artisan__craft_speciality` VARCHAR(100),
        `artisan__joined_on` DATE,
        `artisan__status` VARCHAR(12),
        `kiln__kiln_no` BIGINT,
        `kiln__facility_code` VARCHAR(16),
        `kiln__label` VARCHAR(40),
        `kiln__kiln_type` VARCHAR(40),
        `kiln__energy_source` VARCHAR(30),
        `kiln__chamber_capacity_m3` DECIMAL(8,3),
        `kiln__usable_shelf_area_m2` DECIMAL(10,4),
        `kiln__max_safe_temperature_c` DECIMAL(6,1),
        `kiln__commissioned_on` DATE,
        `kiln__status` VARCHAR(12),
        `firing_profile__profile_code` VARCHAR(16),
        `firing_profile__facility_code` VARCHAR(16),
        `firing_profile__profile_name` VARCHAR(80),
        `firing_profile__firing_stage` VARCHAR(12),
        `firing_profile__atmosphere` VARCHAR(20),
        `firing_profile__target_peak_c` DECIMAL(6,1),
        `firing_profile__ramp_schedule` LONGTEXT,
        `firing_profile__soak_minutes` INTEGER,
        `firing_profile__cooling_requirement` LONGTEXT,
        `firing_profile__safety_notes` LONGTEXT,
        `firing_profile__status` VARCHAR(12),
        `pottery_batch__batch_no` BIGINT,
        `pottery_batch__artisan_no` BIGINT,
        `pottery_batch__prepared_on` DATE,
        `pottery_batch__product_type` VARCHAR(80),
        `pottery_batch__clay_body` VARCHAR(80),
        `pottery_batch__original_piece_count` INTEGER,
        `pottery_batch__max_length_cm` DECIMAL(7,2),
        `pottery_batch__max_width_cm` DECIMAL(7,2),
        `pottery_batch__max_height_cm` DECIMAL(7,2),
        `pottery_batch__estimated_shelf_area_m2` DECIMAL(10,4),
        `pottery_batch__handling_notes` LONGTEXT,
        `pottery_batch__status` VARCHAR(12),
        `firing_request__request_no` BIGINT,
        `firing_request__batch_no` BIGINT,
        `firing_request__profile_code` VARCHAR(16),
        `firing_request__submitted_at` DATETIME(6),
        `firing_request__required_by` DATETIME(6),
        `firing_request__requested_piece_count` INTEGER,
        `firing_request__estimated_shelf_area_m2` DECIMAL(10,4),
        `firing_request__priority` VARCHAR(8),
        `firing_request__special_instructions` LONGTEXT,
        `firing_request__validator_staff_no` BIGINT,
        `firing_request__validated_at` DATETIME(6),
        `firing_request__validation_notes` LONGTEXT,
        `firing_request__status` VARCHAR(18),
        `firing_load__load_no` BIGINT,
        `firing_load__kiln_no` BIGINT,
        `firing_load__profile_code` VARCHAR(16),
        `firing_load__coordinator_staff_no` BIGINT,
        `firing_load__planned_at` DATETIME(6),
        `firing_load__confirmed_at` DATETIME(6),
        `firing_load__estimated_run_charge` DECIMAL(12,2),
        `firing_load__final_run_charge` DECIMAL(12,2),
        `firing_load__rounding_adjustment` DECIMAL(4,2),
        `firing_load__status` VARCHAR(12),
        `load_allocation__request_no` BIGINT,
        `load_allocation__load_no` BIGINT,
        `load_allocation__accepted_piece_count` INTEGER,
        `load_allocation__actual_loaded_piece_count` INTEGER,
        `load_allocation__shelf_zone` VARCHAR(40),
        `load_allocation__occupied_shelf_area_m2` DECIMAL(10,4),
        `load_allocation__allocated_at` DATETIME(6),
        `load_allocation__quoted_charge_share` DECIMAL(12,2),
        `load_allocation__final_charge_share` DECIMAL(12,2),
        `load_allocation__status` VARCHAR(18),
        `firing_run__run_no` BIGINT,
        `firing_run__load_no` BIGINT,
        `firing_run__operator_staff_no` BIGINT,
        `firing_run__safety_approved_at` DATETIME(6),
        `firing_run__started_at` DATETIME(6),
        `firing_run__ended_at` DATETIME(6),
        `firing_run__peak_temperature_c` DECIMAL(6,1),
        `firing_run__actual_soak_minutes` INTEGER,
        `firing_run__actual_atmosphere` VARCHAR(20),
        `firing_run__energy_consumed_kwh` DECIMAL(12,3),
        `firing_run__variance_notes` LONGTEXT,
        `firing_run__status` VARCHAR(10),
        `outcome_record__request_no` BIGINT,
        `outcome_record__load_no` BIGINT,
        `outcome_record__outcome_category` VARCHAR(12),
        `outcome_record__piece_count` INTEGER,
        `outcome_record__severity` VARCHAR(8),
        `outcome_record__notes` LONGTEXT,
        `outcome_record__inspected_at` DATETIME(6),
        `outcome_record__inspector_staff_no` BIGINT,
        `collection_receipt__receipt_no` BIGINT,
        `collection_receipt__request_no` BIGINT,
        `collection_receipt__load_no` BIGINT,
        `collection_receipt__issued_by_staff_no` BIGINT,
        `collection_receipt__issued_at` DATETIME(6),
        `collection_receipt__returned_piece_count` INTEGER,
        `collection_receipt__amount_received` DECIMAL(12,2),
        `collection_receipt__payment_mode` VARCHAR(10),
        `collection_receipt__external_reference` VARCHAR(100),
        `collection_receipt__collector_name` VARCHAR(120),
        `collection_receipt__collector_phone` VARCHAR(20),
        `collection_receipt__collector_kind` VARCHAR(16),
        `collection_receipt__authorization_reference` VARCHAR(100),
        `collection_receipt__acknowledgement` LONGTEXT,
        `collection_receipt__status` VARCHAR(10),
        `facility_contact__facility_code` VARCHAR(16),
        `facility_contact__contact_number` VARCHAR(20),
        `staff_role__staff_no` BIGINT,
        `staff_role__role_name` VARCHAR(12),
        `artisan_contact__artisan_no` BIGINT,
        `artisan_contact__contact_number` VARCHAR(20),
        `batch_surface_material__batch_no` BIGINT,
        `batch_surface_material__material_name` VARCHAR(100),
        `outcome_photo__request_no` BIGINT,
        `outcome_photo__load_no` BIGINT,
        `outcome_photo__outcome_category` VARCHAR(12),
        `outcome_photo__photo_ref` VARCHAR(240),
        PRIMARY KEY (row_kind, key_part1, key_part2, key_part3, key_part4)
    );
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `facility__facility_code`, `facility__name`, `facility__address_line`, `facility__city`, `facility__state`, `facility__postal_code`, `facility__opening_date`, `facility__status`
    )
    SELECT
        'facility', HEX(CAST(`facility_code` AS BINARY)), '<NA>', '<NA>', '<NA>', `facility_code`, `name`, `address_line`, `city`, `state`, `postal_code`, `opening_date`, `status`
    FROM source_facility;
    CREATE TEMPORARY TABLE recovered_facility AS
    SELECT `facility__facility_code` AS `facility_code`, `facility__name` AS `name`, `facility__address_line` AS `address_line`, `facility__city` AS `city`, `facility__state` AS `state`, `facility__postal_code` AS `postal_code`, `facility__opening_date` AS `opening_date`, `facility__status` AS `status`
    FROM complete_source WHERE row_kind = 'facility';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `staff__staff_no`, `staff__facility_code`, `staff__given_name`, `staff__family_name`, `staff__phone`, `staff__employment_start_date`, `staff__status`
    )
    SELECT
        'staff', HEX(CAST(`staff_no` AS BINARY)), '<NA>', '<NA>', '<NA>', `staff_no`, `facility_code`, `given_name`, `family_name`, `phone`, `employment_start_date`, `status`
    FROM source_staff;
    CREATE TEMPORARY TABLE recovered_staff AS
    SELECT `staff__staff_no` AS `staff_no`, `staff__facility_code` AS `facility_code`, `staff__given_name` AS `given_name`, `staff__family_name` AS `family_name`, `staff__phone` AS `phone`, `staff__employment_start_date` AS `employment_start_date`, `staff__status` AS `status`
    FROM complete_source WHERE row_kind = 'staff';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `artisan__artisan_no`, `artisan__given_name`, `artisan__family_name`, `artisan__address_line`, `artisan__city`, `artisan__state`, `artisan__postal_code`, `artisan__craft_speciality`, `artisan__joined_on`, `artisan__status`
    )
    SELECT
        'artisan', HEX(CAST(`artisan_no` AS BINARY)), '<NA>', '<NA>', '<NA>', `artisan_no`, `given_name`, `family_name`, `address_line`, `city`, `state`, `postal_code`, `craft_speciality`, `joined_on`, `status`
    FROM source_artisan;
    CREATE TEMPORARY TABLE recovered_artisan AS
    SELECT `artisan__artisan_no` AS `artisan_no`, `artisan__given_name` AS `given_name`, `artisan__family_name` AS `family_name`, `artisan__address_line` AS `address_line`, `artisan__city` AS `city`, `artisan__state` AS `state`, `artisan__postal_code` AS `postal_code`, `artisan__craft_speciality` AS `craft_speciality`, `artisan__joined_on` AS `joined_on`, `artisan__status` AS `status`
    FROM complete_source WHERE row_kind = 'artisan';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `kiln__kiln_no`, `kiln__facility_code`, `kiln__label`, `kiln__kiln_type`, `kiln__energy_source`, `kiln__chamber_capacity_m3`, `kiln__usable_shelf_area_m2`, `kiln__max_safe_temperature_c`, `kiln__commissioned_on`, `kiln__status`
    )
    SELECT
        'kiln', HEX(CAST(`kiln_no` AS BINARY)), '<NA>', '<NA>', '<NA>', `kiln_no`, `facility_code`, `label`, `kiln_type`, `energy_source`, `chamber_capacity_m3`, `usable_shelf_area_m2`, `max_safe_temperature_c`, `commissioned_on`, `status`
    FROM source_kiln;
    CREATE TEMPORARY TABLE recovered_kiln AS
    SELECT `kiln__kiln_no` AS `kiln_no`, `kiln__facility_code` AS `facility_code`, `kiln__label` AS `label`, `kiln__kiln_type` AS `kiln_type`, `kiln__energy_source` AS `energy_source`, `kiln__chamber_capacity_m3` AS `chamber_capacity_m3`, `kiln__usable_shelf_area_m2` AS `usable_shelf_area_m2`, `kiln__max_safe_temperature_c` AS `max_safe_temperature_c`, `kiln__commissioned_on` AS `commissioned_on`, `kiln__status` AS `status`
    FROM complete_source WHERE row_kind = 'kiln';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `firing_profile__profile_code`, `firing_profile__facility_code`, `firing_profile__profile_name`, `firing_profile__firing_stage`, `firing_profile__atmosphere`, `firing_profile__target_peak_c`, `firing_profile__ramp_schedule`, `firing_profile__soak_minutes`, `firing_profile__cooling_requirement`, `firing_profile__safety_notes`, `firing_profile__status`
    )
    SELECT
        'firing_profile', HEX(CAST(`profile_code` AS BINARY)), '<NA>', '<NA>', '<NA>', `profile_code`, `facility_code`, `profile_name`, `firing_stage`, `atmosphere`, `target_peak_c`, `ramp_schedule`, `soak_minutes`, `cooling_requirement`, `safety_notes`, `status`
    FROM source_firing_profile;
    CREATE TEMPORARY TABLE recovered_firing_profile AS
    SELECT `firing_profile__profile_code` AS `profile_code`, `firing_profile__facility_code` AS `facility_code`, `firing_profile__profile_name` AS `profile_name`, `firing_profile__firing_stage` AS `firing_stage`, `firing_profile__atmosphere` AS `atmosphere`, `firing_profile__target_peak_c` AS `target_peak_c`, `firing_profile__ramp_schedule` AS `ramp_schedule`, `firing_profile__soak_minutes` AS `soak_minutes`, `firing_profile__cooling_requirement` AS `cooling_requirement`, `firing_profile__safety_notes` AS `safety_notes`, `firing_profile__status` AS `status`
    FROM complete_source WHERE row_kind = 'firing_profile';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `pottery_batch__batch_no`, `pottery_batch__artisan_no`, `pottery_batch__prepared_on`, `pottery_batch__product_type`, `pottery_batch__clay_body`, `pottery_batch__original_piece_count`, `pottery_batch__max_length_cm`, `pottery_batch__max_width_cm`, `pottery_batch__max_height_cm`, `pottery_batch__estimated_shelf_area_m2`, `pottery_batch__handling_notes`, `pottery_batch__status`
    )
    SELECT
        'pottery_batch', HEX(CAST(`batch_no` AS BINARY)), '<NA>', '<NA>', '<NA>', `batch_no`, `artisan_no`, `prepared_on`, `product_type`, `clay_body`, `original_piece_count`, `max_length_cm`, `max_width_cm`, `max_height_cm`, `estimated_shelf_area_m2`, `handling_notes`, `status`
    FROM source_pottery_batch;
    CREATE TEMPORARY TABLE recovered_pottery_batch AS
    SELECT `pottery_batch__batch_no` AS `batch_no`, `pottery_batch__artisan_no` AS `artisan_no`, `pottery_batch__prepared_on` AS `prepared_on`, `pottery_batch__product_type` AS `product_type`, `pottery_batch__clay_body` AS `clay_body`, `pottery_batch__original_piece_count` AS `original_piece_count`, `pottery_batch__max_length_cm` AS `max_length_cm`, `pottery_batch__max_width_cm` AS `max_width_cm`, `pottery_batch__max_height_cm` AS `max_height_cm`, `pottery_batch__estimated_shelf_area_m2` AS `estimated_shelf_area_m2`, `pottery_batch__handling_notes` AS `handling_notes`, `pottery_batch__status` AS `status`
    FROM complete_source WHERE row_kind = 'pottery_batch';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `firing_request__request_no`, `firing_request__batch_no`, `firing_request__profile_code`, `firing_request__submitted_at`, `firing_request__required_by`, `firing_request__requested_piece_count`, `firing_request__estimated_shelf_area_m2`, `firing_request__priority`, `firing_request__special_instructions`, `firing_request__validator_staff_no`, `firing_request__validated_at`, `firing_request__validation_notes`, `firing_request__status`
    )
    SELECT
        'firing_request', HEX(CAST(`request_no` AS BINARY)), '<NA>', '<NA>', '<NA>', `request_no`, `batch_no`, `profile_code`, `submitted_at`, `required_by`, `requested_piece_count`, `estimated_shelf_area_m2`, `priority`, `special_instructions`, `validator_staff_no`, `validated_at`, `validation_notes`, `status`
    FROM source_firing_request;
    CREATE TEMPORARY TABLE recovered_firing_request AS
    SELECT `firing_request__request_no` AS `request_no`, `firing_request__batch_no` AS `batch_no`, `firing_request__profile_code` AS `profile_code`, `firing_request__submitted_at` AS `submitted_at`, `firing_request__required_by` AS `required_by`, `firing_request__requested_piece_count` AS `requested_piece_count`, `firing_request__estimated_shelf_area_m2` AS `estimated_shelf_area_m2`, `firing_request__priority` AS `priority`, `firing_request__special_instructions` AS `special_instructions`, `firing_request__validator_staff_no` AS `validator_staff_no`, `firing_request__validated_at` AS `validated_at`, `firing_request__validation_notes` AS `validation_notes`, `firing_request__status` AS `status`
    FROM complete_source WHERE row_kind = 'firing_request';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `firing_load__load_no`, `firing_load__kiln_no`, `firing_load__profile_code`, `firing_load__coordinator_staff_no`, `firing_load__planned_at`, `firing_load__confirmed_at`, `firing_load__estimated_run_charge`, `firing_load__final_run_charge`, `firing_load__rounding_adjustment`, `firing_load__status`
    )
    SELECT
        'firing_load', HEX(CAST(`load_no` AS BINARY)), '<NA>', '<NA>', '<NA>', `load_no`, `kiln_no`, `profile_code`, `coordinator_staff_no`, `planned_at`, `confirmed_at`, `estimated_run_charge`, `final_run_charge`, `rounding_adjustment`, `status`
    FROM source_firing_load;
    CREATE TEMPORARY TABLE recovered_firing_load AS
    SELECT `firing_load__load_no` AS `load_no`, `firing_load__kiln_no` AS `kiln_no`, `firing_load__profile_code` AS `profile_code`, `firing_load__coordinator_staff_no` AS `coordinator_staff_no`, `firing_load__planned_at` AS `planned_at`, `firing_load__confirmed_at` AS `confirmed_at`, `firing_load__estimated_run_charge` AS `estimated_run_charge`, `firing_load__final_run_charge` AS `final_run_charge`, `firing_load__rounding_adjustment` AS `rounding_adjustment`, `firing_load__status` AS `status`
    FROM complete_source WHERE row_kind = 'firing_load';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `load_allocation__request_no`, `load_allocation__load_no`, `load_allocation__accepted_piece_count`, `load_allocation__actual_loaded_piece_count`, `load_allocation__shelf_zone`, `load_allocation__occupied_shelf_area_m2`, `load_allocation__allocated_at`, `load_allocation__quoted_charge_share`, `load_allocation__final_charge_share`, `load_allocation__status`
    )
    SELECT
        'load_allocation', HEX(CAST(`request_no` AS BINARY)), HEX(CAST(`load_no` AS BINARY)), '<NA>', '<NA>', `request_no`, `load_no`, `accepted_piece_count`, `actual_loaded_piece_count`, `shelf_zone`, `occupied_shelf_area_m2`, `allocated_at`, `quoted_charge_share`, `final_charge_share`, `status`
    FROM source_load_allocation;
    CREATE TEMPORARY TABLE recovered_load_allocation AS
    SELECT `load_allocation__request_no` AS `request_no`, `load_allocation__load_no` AS `load_no`, `load_allocation__accepted_piece_count` AS `accepted_piece_count`, `load_allocation__actual_loaded_piece_count` AS `actual_loaded_piece_count`, `load_allocation__shelf_zone` AS `shelf_zone`, `load_allocation__occupied_shelf_area_m2` AS `occupied_shelf_area_m2`, `load_allocation__allocated_at` AS `allocated_at`, `load_allocation__quoted_charge_share` AS `quoted_charge_share`, `load_allocation__final_charge_share` AS `final_charge_share`, `load_allocation__status` AS `status`
    FROM complete_source WHERE row_kind = 'load_allocation';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `firing_run__run_no`, `firing_run__load_no`, `firing_run__operator_staff_no`, `firing_run__safety_approved_at`, `firing_run__started_at`, `firing_run__ended_at`, `firing_run__peak_temperature_c`, `firing_run__actual_soak_minutes`, `firing_run__actual_atmosphere`, `firing_run__energy_consumed_kwh`, `firing_run__variance_notes`, `firing_run__status`
    )
    SELECT
        'firing_run', HEX(CAST(`run_no` AS BINARY)), '<NA>', '<NA>', '<NA>', `run_no`, `load_no`, `operator_staff_no`, `safety_approved_at`, `started_at`, `ended_at`, `peak_temperature_c`, `actual_soak_minutes`, `actual_atmosphere`, `energy_consumed_kwh`, `variance_notes`, `status`
    FROM source_firing_run;
    CREATE TEMPORARY TABLE recovered_firing_run AS
    SELECT `firing_run__run_no` AS `run_no`, `firing_run__load_no` AS `load_no`, `firing_run__operator_staff_no` AS `operator_staff_no`, `firing_run__safety_approved_at` AS `safety_approved_at`, `firing_run__started_at` AS `started_at`, `firing_run__ended_at` AS `ended_at`, `firing_run__peak_temperature_c` AS `peak_temperature_c`, `firing_run__actual_soak_minutes` AS `actual_soak_minutes`, `firing_run__actual_atmosphere` AS `actual_atmosphere`, `firing_run__energy_consumed_kwh` AS `energy_consumed_kwh`, `firing_run__variance_notes` AS `variance_notes`, `firing_run__status` AS `status`
    FROM complete_source WHERE row_kind = 'firing_run';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `outcome_record__request_no`, `outcome_record__load_no`, `outcome_record__outcome_category`, `outcome_record__piece_count`, `outcome_record__severity`, `outcome_record__notes`, `outcome_record__inspected_at`, `outcome_record__inspector_staff_no`
    )
    SELECT
        'outcome_record', HEX(CAST(`request_no` AS BINARY)), HEX(CAST(`load_no` AS BINARY)), HEX(CAST(`outcome_category` AS BINARY)), '<NA>', `request_no`, `load_no`, `outcome_category`, `piece_count`, `severity`, `notes`, `inspected_at`, `inspector_staff_no`
    FROM source_outcome_record;
    CREATE TEMPORARY TABLE recovered_outcome_record AS
    SELECT `outcome_record__request_no` AS `request_no`, `outcome_record__load_no` AS `load_no`, `outcome_record__outcome_category` AS `outcome_category`, `outcome_record__piece_count` AS `piece_count`, `outcome_record__severity` AS `severity`, `outcome_record__notes` AS `notes`, `outcome_record__inspected_at` AS `inspected_at`, `outcome_record__inspector_staff_no` AS `inspector_staff_no`
    FROM complete_source WHERE row_kind = 'outcome_record';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `collection_receipt__receipt_no`, `collection_receipt__request_no`, `collection_receipt__load_no`, `collection_receipt__issued_by_staff_no`, `collection_receipt__issued_at`, `collection_receipt__returned_piece_count`, `collection_receipt__amount_received`, `collection_receipt__payment_mode`, `collection_receipt__external_reference`, `collection_receipt__collector_name`, `collection_receipt__collector_phone`, `collection_receipt__collector_kind`, `collection_receipt__authorization_reference`, `collection_receipt__acknowledgement`, `collection_receipt__status`
    )
    SELECT
        'collection_receipt', HEX(CAST(`receipt_no` AS BINARY)), '<NA>', '<NA>', '<NA>', `receipt_no`, `request_no`, `load_no`, `issued_by_staff_no`, `issued_at`, `returned_piece_count`, `amount_received`, `payment_mode`, `external_reference`, `collector_name`, `collector_phone`, `collector_kind`, `authorization_reference`, `acknowledgement`, `status`
    FROM source_collection_receipt;
    CREATE TEMPORARY TABLE recovered_collection_receipt AS
    SELECT `collection_receipt__receipt_no` AS `receipt_no`, `collection_receipt__request_no` AS `request_no`, `collection_receipt__load_no` AS `load_no`, `collection_receipt__issued_by_staff_no` AS `issued_by_staff_no`, `collection_receipt__issued_at` AS `issued_at`, `collection_receipt__returned_piece_count` AS `returned_piece_count`, `collection_receipt__amount_received` AS `amount_received`, `collection_receipt__payment_mode` AS `payment_mode`, `collection_receipt__external_reference` AS `external_reference`, `collection_receipt__collector_name` AS `collector_name`, `collection_receipt__collector_phone` AS `collector_phone`, `collection_receipt__collector_kind` AS `collector_kind`, `collection_receipt__authorization_reference` AS `authorization_reference`, `collection_receipt__acknowledgement` AS `acknowledgement`, `collection_receipt__status` AS `status`
    FROM complete_source WHERE row_kind = 'collection_receipt';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `facility_contact__facility_code`, `facility_contact__contact_number`
    )
    SELECT
        'facility_contact', HEX(CAST(`facility_code` AS BINARY)), HEX(CAST(`contact_number` AS BINARY)), '<NA>', '<NA>', `facility_code`, `contact_number`
    FROM source_facility_contact;
    CREATE TEMPORARY TABLE recovered_facility_contact AS
    SELECT `facility_contact__facility_code` AS `facility_code`, `facility_contact__contact_number` AS `contact_number`
    FROM complete_source WHERE row_kind = 'facility_contact';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `staff_role__staff_no`, `staff_role__role_name`
    )
    SELECT
        'staff_role', HEX(CAST(`staff_no` AS BINARY)), HEX(CAST(`role_name` AS BINARY)), '<NA>', '<NA>', `staff_no`, `role_name`
    FROM source_staff_role;
    CREATE TEMPORARY TABLE recovered_staff_role AS
    SELECT `staff_role__staff_no` AS `staff_no`, `staff_role__role_name` AS `role_name`
    FROM complete_source WHERE row_kind = 'staff_role';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `artisan_contact__artisan_no`, `artisan_contact__contact_number`
    )
    SELECT
        'artisan_contact', HEX(CAST(`artisan_no` AS BINARY)), HEX(CAST(`contact_number` AS BINARY)), '<NA>', '<NA>', `artisan_no`, `contact_number`
    FROM source_artisan_contact;
    CREATE TEMPORARY TABLE recovered_artisan_contact AS
    SELECT `artisan_contact__artisan_no` AS `artisan_no`, `artisan_contact__contact_number` AS `contact_number`
    FROM complete_source WHERE row_kind = 'artisan_contact';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `batch_surface_material__batch_no`, `batch_surface_material__material_name`
    )
    SELECT
        'batch_surface_material', HEX(CAST(`batch_no` AS BINARY)), HEX(CAST(`material_name` AS BINARY)), '<NA>', '<NA>', `batch_no`, `material_name`
    FROM source_batch_surface_material;
    CREATE TEMPORARY TABLE recovered_batch_surface_material AS
    SELECT `batch_surface_material__batch_no` AS `batch_no`, `batch_surface_material__material_name` AS `material_name`
    FROM complete_source WHERE row_kind = 'batch_surface_material';
    INSERT INTO complete_source (
        row_kind, key_part1, key_part2, key_part3, key_part4, `outcome_photo__request_no`, `outcome_photo__load_no`, `outcome_photo__outcome_category`, `outcome_photo__photo_ref`
    )
    SELECT
        'outcome_photo', HEX(CAST(`request_no` AS BINARY)), HEX(CAST(`load_no` AS BINARY)), HEX(CAST(`outcome_category` AS BINARY)), HEX(CAST(`photo_ref` AS BINARY)), `request_no`, `load_no`, `outcome_category`, `photo_ref`
    FROM source_outcome_photo;
    CREATE TEMPORARY TABLE recovered_outcome_photo AS
    SELECT `outcome_photo__request_no` AS `request_no`, `outcome_photo__load_no` AS `load_no`, `outcome_photo__outcome_category` AS `outcome_category`, `outcome_photo__photo_ref` AS `photo_ref`
    FROM complete_source WHERE row_kind = 'outcome_photo';
    CREATE TEMPORARY TABLE recovery_results (table_name LONGTEXT, source_rows BIGINT, recovered_rows BIGINT, missing_rows BIGINT, extra_rows BIGINT);
    -- Count differences in both directions for every recovered table.
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_facility a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_facility b
        ) combined_rows
        GROUP BY
            `facility_code`, `name`, `address_line`, `city`, `state`, `postal_code`, `opening_date`,
            `status`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'facility',
        (SELECT COUNT(*) FROM source_facility), (SELECT COUNT(*) FROM recovered_facility),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_staff a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_staff b
        ) combined_rows
        GROUP BY
            `staff_no`, `facility_code`, `given_name`, `family_name`, `phone`, `employment_start_date`,
            `status`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'staff',
        (SELECT COUNT(*) FROM source_staff), (SELECT COUNT(*) FROM recovered_staff),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_artisan a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_artisan b
        ) combined_rows
        GROUP BY
            `artisan_no`, `given_name`, `family_name`, `address_line`, `city`, `state`, `postal_code`,
            `craft_speciality`, `joined_on`, `status`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'artisan',
        (SELECT COUNT(*) FROM source_artisan), (SELECT COUNT(*) FROM recovered_artisan),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_kiln a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_kiln b
        ) combined_rows
        GROUP BY
            `kiln_no`, `facility_code`, `label`, `kiln_type`, `energy_source`, `chamber_capacity_m3`,
            `usable_shelf_area_m2`, `max_safe_temperature_c`, `commissioned_on`, `status`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'kiln',
        (SELECT COUNT(*) FROM source_kiln), (SELECT COUNT(*) FROM recovered_kiln),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_firing_profile a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_firing_profile b
        ) combined_rows
        GROUP BY
            `profile_code`, `facility_code`, `profile_name`, `firing_stage`, `atmosphere`,
            `target_peak_c`, `ramp_schedule`, `soak_minutes`, `cooling_requirement`, `safety_notes`,
            `status`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'firing_profile',
        (SELECT COUNT(*) FROM source_firing_profile), (SELECT COUNT(*) FROM recovered_firing_profile),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_pottery_batch a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_pottery_batch b
        ) combined_rows
        GROUP BY
            `batch_no`, `artisan_no`, `prepared_on`, `product_type`, `clay_body`, `original_piece_count`,
            `max_length_cm`, `max_width_cm`, `max_height_cm`, `estimated_shelf_area_m2`, `handling_notes`,
            `status`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'pottery_batch',
        (SELECT COUNT(*) FROM source_pottery_batch), (SELECT COUNT(*) FROM recovered_pottery_batch),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_firing_request a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_firing_request b
        ) combined_rows
        GROUP BY
            `request_no`, `batch_no`, `profile_code`, `submitted_at`, `required_by`,
            `requested_piece_count`, `estimated_shelf_area_m2`, `priority`, `special_instructions`,
            `validator_staff_no`, `validated_at`, `validation_notes`, `status`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'firing_request',
        (SELECT COUNT(*) FROM source_firing_request), (SELECT COUNT(*) FROM recovered_firing_request),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_firing_load a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_firing_load b
        ) combined_rows
        GROUP BY
            `load_no`, `kiln_no`, `profile_code`, `coordinator_staff_no`, `planned_at`, `confirmed_at`,
            `estimated_run_charge`, `final_run_charge`, `rounding_adjustment`, `status`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'firing_load',
        (SELECT COUNT(*) FROM source_firing_load), (SELECT COUNT(*) FROM recovered_firing_load),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_load_allocation a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_load_allocation b
        ) combined_rows
        GROUP BY
            `request_no`, `load_no`, `accepted_piece_count`, `actual_loaded_piece_count`, `shelf_zone`,
            `occupied_shelf_area_m2`, `allocated_at`, `quoted_charge_share`, `final_charge_share`,
            `status`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'load_allocation',
        (SELECT COUNT(*) FROM source_load_allocation), (SELECT COUNT(*) FROM recovered_load_allocation),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_firing_run a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_firing_run b
        ) combined_rows
        GROUP BY
            `run_no`, `load_no`, `operator_staff_no`, `safety_approved_at`, `started_at`, `ended_at`,
            `peak_temperature_c`, `actual_soak_minutes`, `actual_atmosphere`, `energy_consumed_kwh`,
            `variance_notes`, `status`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'firing_run',
        (SELECT COUNT(*) FROM source_firing_run), (SELECT COUNT(*) FROM recovered_firing_run),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_outcome_record a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_outcome_record b
        ) combined_rows
        GROUP BY
            `request_no`, `load_no`, `outcome_category`, `piece_count`, `severity`, `notes`,
            `inspected_at`, `inspector_staff_no`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'outcome_record',
        (SELECT COUNT(*) FROM source_outcome_record), (SELECT COUNT(*) FROM recovered_outcome_record),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_collection_receipt a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_collection_receipt b
        ) combined_rows
        GROUP BY
            `receipt_no`, `request_no`, `load_no`, `issued_by_staff_no`, `issued_at`,
            `returned_piece_count`, `amount_received`, `payment_mode`, `external_reference`,
            `collector_name`, `collector_phone`, `collector_kind`, `authorization_reference`,
            `acknowledgement`, `status`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'collection_receipt',
        (SELECT COUNT(*) FROM source_collection_receipt), (SELECT COUNT(*) FROM recovered_collection_receipt),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_facility_contact a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_facility_contact b
        ) combined_rows
        GROUP BY
            `facility_code`, `contact_number`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'facility_contact',
        (SELECT COUNT(*) FROM source_facility_contact), (SELECT COUNT(*) FROM recovered_facility_contact),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_staff_role a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_staff_role b
        ) combined_rows
        GROUP BY
            `staff_no`, `role_name`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'staff_role',
        (SELECT COUNT(*) FROM source_staff_role), (SELECT COUNT(*) FROM recovered_staff_role),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_artisan_contact a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_artisan_contact b
        ) combined_rows
        GROUP BY
            `artisan_no`, `contact_number`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'artisan_contact',
        (SELECT COUNT(*) FROM source_artisan_contact), (SELECT COUNT(*) FROM recovered_artisan_contact),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_batch_surface_material a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_batch_surface_material b
        ) combined_rows
        GROUP BY
            `batch_no`, `material_name`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'batch_surface_material',
        (SELECT COUNT(*) FROM source_batch_surface_material), (SELECT COUNT(*) FROM recovered_batch_surface_material),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    CREATE TEMPORARY TABLE fc_delta AS
        SELECT SUM(fc_sign) AS delta
        FROM (
            SELECT a.*, 1 AS fc_sign FROM source_outcome_photo a
            UNION ALL
            SELECT b.*, -1 AS fc_sign FROM recovered_outcome_photo b
        ) combined_rows
        GROUP BY
            `request_no`, `load_no`, `outcome_category`, `photo_ref`
        HAVING SUM(fc_sign) <> 0;
    INSERT INTO recovery_results SELECT 'outcome_photo',
        (SELECT COUNT(*) FROM source_outcome_photo), (SELECT COUNT(*) FROM recovered_outcome_photo),
        COALESCE(SUM(GREATEST(delta,0)),0), COALESCE(SUM(GREATEST(-delta,0)),0)
    FROM fc_delta;
    DROP TEMPORARY TABLE fc_delta;
    IF EXISTS (SELECT 1 FROM recovery_results WHERE missing_rows <> 0 OR extra_rows <> 0) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Complete source recovery failed';
    END IF;
    SELECT * FROM recovery_results ORDER BY table_name;
    CREATE TEMPORARY TABLE fc_copy_73_0 AS SELECT * FROM recovered_pottery_batch;
    CREATE TEMPORARY TABLE fc_copy_73_1 AS SELECT * FROM source_pottery_batch;
    CREATE TEMPORARY TABLE fc_copy_73_2 AS SELECT * FROM recovered_firing_request;
    CREATE TEMPORARY TABLE fc_copy_73_3 AS SELECT * FROM source_firing_request;
    CREATE TEMPORARY TABLE fc_copy_73_4 AS SELECT * FROM recovered_load_allocation;
    CREATE TEMPORARY TABLE fc_copy_73_5 AS SELECT * FROM source_load_allocation;
    CREATE TEMPORARY TABLE fc_copy_73_6 AS SELECT * FROM recovered_load_allocation;
    CREATE TEMPORARY TABLE fc_copy_73_7 AS SELECT * FROM source_load_allocation;
    SELECT 'Artisan without batch' AS case_name, COUNT(*) AS source_rows,
        (SELECT COUNT(*) FROM recovered_artisan a WHERE NOT EXISTS
          (SELECT 1 FROM recovered_pottery_batch b WHERE b.artisan_no=a.artisan_no)) AS recovered_rows
    FROM source_artisan a WHERE NOT EXISTS (SELECT 1 FROM source_pottery_batch b WHERE b.artisan_no=a.artisan_no)
    UNION ALL
    SELECT 'Batch without request', COUNT(*), (SELECT COUNT(*) FROM fc_copy_73_0 b
        WHERE NOT EXISTS (SELECT 1 FROM recovered_firing_request q WHERE q.batch_no=b.batch_no))
    FROM fc_copy_73_1 b WHERE NOT EXISTS (SELECT 1 FROM source_firing_request q WHERE q.batch_no=b.batch_no)
    UNION ALL
    SELECT 'Request without allocation', COUNT(*), (SELECT COUNT(*) FROM fc_copy_73_2 q
        WHERE NOT EXISTS (SELECT 1 FROM recovered_load_allocation a WHERE a.request_no=q.request_no))
    FROM fc_copy_73_3 q WHERE NOT EXISTS (SELECT 1 FROM source_load_allocation a WHERE a.request_no=q.request_no)
    UNION ALL
    SELECT 'Load without run', COUNT(*), (SELECT COUNT(*) FROM recovered_firing_load l
        WHERE NOT EXISTS (SELECT 1 FROM recovered_firing_run r WHERE r.load_no=l.load_no))
    FROM source_firing_load l WHERE NOT EXISTS (SELECT 1 FROM source_firing_run r WHERE r.load_no=l.load_no)
    UNION ALL
    SELECT 'Allocation without outcome', COUNT(*), (SELECT COUNT(*) FROM fc_copy_73_4 a
        WHERE NOT EXISTS (SELECT 1 FROM recovered_outcome_record o
          WHERE (o.request_no,o.load_no)=(a.request_no,a.load_no)))
    FROM fc_copy_73_5 a WHERE NOT EXISTS (SELECT 1 FROM source_outcome_record o
        WHERE (o.request_no,o.load_no)=(a.request_no,a.load_no))
    UNION ALL
    SELECT 'Allocation without receipt', COUNT(*), (SELECT COUNT(*) FROM fc_copy_73_6 a
        WHERE NOT EXISTS (SELECT 1 FROM recovered_collection_receipt c
          WHERE (c.request_no,c.load_no)=(a.request_no,a.load_no)))
    FROM fc_copy_73_7 a WHERE NOT EXISTS (SELECT 1 FROM source_collection_receipt c
        WHERE (c.request_no,c.load_no)=(a.request_no,a.load_no))
    ORDER BY case_name;
    DROP TEMPORARY TABLE fc_copy_73_0;
    DROP TEMPORARY TABLE fc_copy_73_1;
    DROP TEMPORARY TABLE fc_copy_73_2;
    DROP TEMPORARY TABLE fc_copy_73_3;
    DROP TEMPORARY TABLE fc_copy_73_4;
    DROP TEMPORARY TABLE fc_copy_73_5;
    DROP TEMPORARY TABLE fc_copy_73_6;
    DROP TEMPORARY TABLE fc_copy_73_7;
    SELECT COUNT(*) AS relations_checked, SUM(source_rows) AS source_records,
        SUM(recovered_rows) AS recovered_records, SUM(missing_rows) AS missing_records,
        SUM(extra_rows) AS extra_records,
        (SELECT COUNT(*) FROM complete_source) AS encoded_records
    FROM recovery_results;
    DROP TEMPORARY TABLE complete_source;
    DROP TEMPORARY TABLE recovered_artisan;
    DROP TEMPORARY TABLE recovered_artisan_contact;
    DROP TEMPORARY TABLE recovered_batch_surface_material;
    DROP TEMPORARY TABLE recovered_collection_receipt;
    DROP TEMPORARY TABLE recovered_facility;
    DROP TEMPORARY TABLE recovered_facility_contact;
    DROP TEMPORARY TABLE recovered_firing_load;
    DROP TEMPORARY TABLE recovered_firing_profile;
    DROP TEMPORARY TABLE recovered_firing_request;
    DROP TEMPORARY TABLE recovered_firing_run;
    DROP TEMPORARY TABLE recovered_kiln;
    DROP TEMPORARY TABLE recovered_load_allocation;
    DROP TEMPORARY TABLE recovered_outcome_photo;
    DROP TEMPORARY TABLE recovered_outcome_record;
    DROP TEMPORARY TABLE recovered_pottery_batch;
    DROP TEMPORARY TABLE recovered_staff;
    DROP TEMPORARY TABLE recovered_staff_role;
    DROP TEMPORARY TABLE recovery_results;
    DROP TEMPORARY TABLE source_artisan;
    DROP TEMPORARY TABLE source_artisan_contact;
    DROP TEMPORARY TABLE source_batch_surface_material;
    DROP TEMPORARY TABLE source_collection_receipt;
    DROP TEMPORARY TABLE source_facility;
    DROP TEMPORARY TABLE source_facility_contact;
    DROP TEMPORARY TABLE source_firing_load;
    DROP TEMPORARY TABLE source_firing_profile;
    DROP TEMPORARY TABLE source_firing_request;
    DROP TEMPORARY TABLE source_firing_run;
    DROP TEMPORARY TABLE source_kiln;
    DROP TEMPORARY TABLE source_load_allocation;
    DROP TEMPORARY TABLE source_outcome_photo;
    DROP TEMPORARY TABLE source_outcome_record;
    DROP TEMPORARY TABLE source_pottery_batch;
    DROP TEMPORARY TABLE source_staff;
    DROP TEMPORARY TABLE source_staff_role;
    COMMIT;
END$$
DELIMITER ;
CALL fc_complete_recovery();

SET SESSION time_zone = @fc_old_zone, SESSION sql_mode = @fc_old_mode;

-- ================================================================
-- 4A   Tables and constraints
-- ================================================================

-- DATETIME stores the project's Asia/Kolkata wall-clock values.
CREATE DATABASE firingcircle_wb4
    CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_as_cs;
USE firingcircle_wb4;

CREATE TABLE facility (
    facility_code VARCHAR(16) NOT NULL,
    name VARCHAR(120) NOT NULL,
    address_line VARCHAR(180) NOT NULL,
    city VARCHAR(60) NOT NULL,
    state VARCHAR(60) NOT NULL,
    postal_code VARCHAR(12) NOT NULL,
    opening_date DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (facility_code),
    CHECK (status IN ('Active', 'Suspended', 'Closed'))
) ENGINE=InnoDB;

CREATE TABLE staff (
    staff_no BIGINT NOT NULL,
    facility_code VARCHAR(16) NOT NULL,
    given_name VARCHAR(60) NOT NULL,
    family_name VARCHAR(60),
    phone VARCHAR(20) NOT NULL,
    employment_start_date DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (staff_no),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code),
    CHECK (staff_no > 0),
    CHECK (status IN ('Active', 'Suspended', 'Left'))
) ENGINE=InnoDB;

CREATE TABLE artisan (
    artisan_no BIGINT NOT NULL,
    given_name VARCHAR(60) NOT NULL,
    family_name VARCHAR(60),
    address_line VARCHAR(180) NOT NULL,
    city VARCHAR(60) NOT NULL,
    state VARCHAR(60) NOT NULL,
    postal_code VARCHAR(12) NOT NULL,
    craft_speciality VARCHAR(100),
    joined_on DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (artisan_no),
    CHECK (artisan_no > 0),
    CHECK (status IN ('Active', 'Suspended', 'Inactive'))
) ENGINE=InnoDB;

CREATE TABLE kiln (
    kiln_no BIGINT NOT NULL,
    facility_code VARCHAR(16) NOT NULL,
    label VARCHAR(40) NOT NULL,
    kiln_type VARCHAR(40) NOT NULL,
    energy_source VARCHAR(30) NOT NULL,
    chamber_capacity_m3 DECIMAL(8,3) NOT NULL,
    usable_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    max_safe_temperature_c DECIMAL(6,1) NOT NULL,
    commissioned_on DATE NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (kiln_no),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code),
    UNIQUE (facility_code, label),
    CHECK (kiln_no > 0),
    CHECK (chamber_capacity_m3 > 0),
    CHECK (usable_shelf_area_m2 > 0),
    CHECK (max_safe_temperature_c > 0),
    CHECK (status IN ('Available', 'Reserved', 'Firing', 'Cooling', 'Maintenance', 'Retired'))
) ENGINE=InnoDB;

CREATE TABLE firing_profile (
    profile_code VARCHAR(16) NOT NULL,
    facility_code VARCHAR(16) NOT NULL,
    profile_name VARCHAR(80) NOT NULL,
    firing_stage VARCHAR(12) NOT NULL,
    atmosphere VARCHAR(20) NOT NULL,
    target_peak_c DECIMAL(6,1) NOT NULL,
    ramp_schedule TEXT NOT NULL,
    soak_minutes INTEGER NOT NULL,
    cooling_requirement TEXT NOT NULL,
    safety_notes TEXT,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (profile_code),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code),
    CHECK (firing_stage IN ('Bisque', 'Glaze', 'Other')),
    CHECK (atmosphere IN ('Oxidation', 'Reduction', 'Neutral', 'Other')),
    CHECK (target_peak_c > 0),
    CHECK (soak_minutes >= 0),
    CHECK (status IN ('Active', 'Inactive'))
) ENGINE=InnoDB;

CREATE TABLE pottery_batch (
    batch_no BIGINT NOT NULL,
    artisan_no BIGINT NOT NULL,
    prepared_on DATE NOT NULL,
    product_type VARCHAR(80) NOT NULL,
    clay_body VARCHAR(80) NOT NULL,
    original_piece_count INTEGER NOT NULL,
    max_length_cm DECIMAL(7,2) NOT NULL,
    max_width_cm DECIMAL(7,2) NOT NULL,
    max_height_cm DECIMAL(7,2) NOT NULL,
    estimated_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    handling_notes TEXT,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (batch_no),
    FOREIGN KEY (artisan_no) REFERENCES artisan (artisan_no),
    CHECK (batch_no > 0),
    CHECK (original_piece_count > 0),
    CHECK (max_length_cm > 0 AND max_width_cm > 0 AND max_height_cm > 0),
    CHECK (estimated_shelf_area_m2 > 0),
    CHECK (status IN ('Prepared', 'InProcess', 'Stored', 'Closed'))
) ENGINE=InnoDB;

CREATE TABLE firing_request (
    request_no BIGINT NOT NULL,
    batch_no BIGINT NOT NULL,
    profile_code VARCHAR(16) NOT NULL,
    submitted_at DATETIME(6) NOT NULL,
    required_by DATETIME(6),
    requested_piece_count INTEGER NOT NULL,
    estimated_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    priority VARCHAR(8) NOT NULL,
    special_instructions TEXT,
    validator_staff_no BIGINT,
    validated_at DATETIME(6),
    validation_notes TEXT,
    status VARCHAR(18) NOT NULL,
    PRIMARY KEY (request_no),
    FOREIGN KEY (batch_no) REFERENCES pottery_batch (batch_no),
    FOREIGN KEY (profile_code) REFERENCES firing_profile (profile_code),
    FOREIGN KEY (validator_staff_no) REFERENCES staff (staff_no),
    CHECK (request_no > 0),
    CHECK (requested_piece_count > 0),
    CHECK (estimated_shelf_area_m2 > 0),
    CHECK (priority IN ('Normal', 'Urgent')),
    CHECK (required_by IS NULL OR required_by >= submitted_at),
    CHECK (status IN ('Submitted', 'Queued', 'PartlyAllocated',
        'FullyAllocated', 'Completed', 'Cancelled')),
    CHECK ((validator_staff_no IS NULL AND validated_at IS NULL
            AND validation_notes IS NULL)
        OR (validator_staff_no IS NOT NULL AND validated_at IS NOT NULL
            AND validation_notes IS NOT NULL)),
    CHECK (status IN ('Submitted', 'Cancelled') OR validator_staff_no IS NOT NULL),
    CHECK (validated_at IS NULL OR validated_at >= submitted_at)
) ENGINE=InnoDB;

CREATE TABLE firing_load (
    load_no BIGINT NOT NULL,
    kiln_no BIGINT NOT NULL,
    profile_code VARCHAR(16) NOT NULL,
    coordinator_staff_no BIGINT NOT NULL,
    planned_at DATETIME(6) NOT NULL,
    confirmed_at DATETIME(6),
    estimated_run_charge DECIMAL(12,2) NOT NULL,
    final_run_charge DECIMAL(12,2),
    rounding_adjustment DECIMAL(4,2) DEFAULT 0 NOT NULL,
    status VARCHAR(12) NOT NULL,
    PRIMARY KEY (load_no),
    FOREIGN KEY (kiln_no) REFERENCES kiln (kiln_no),
    FOREIGN KEY (profile_code) REFERENCES firing_profile (profile_code),
    FOREIGN KEY (coordinator_staff_no) REFERENCES staff (staff_no),
    CHECK (load_no > 0),
    CHECK (estimated_run_charge >= 0),
    CHECK (final_run_charge IS NULL OR final_run_charge >= 0),
    CHECK (ABS(rounding_adjustment) <= 1.00),
    CHECK (status IN ('Forming', 'Confirmed', 'Firing', 'Cooling', 'Closed', 'Cancelled')),
    CHECK (status IN ('Forming', 'Cancelled') OR confirmed_at IS NOT NULL)
) ENGINE=InnoDB;

CREATE TABLE load_allocation (
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    accepted_piece_count INTEGER NOT NULL,
    actual_loaded_piece_count INTEGER,
    shelf_zone VARCHAR(40) NOT NULL,
    occupied_shelf_area_m2 DECIMAL(10,4) NOT NULL,
    allocated_at DATETIME(6) NOT NULL,
    quoted_charge_share DECIMAL(12,2) NOT NULL,
    final_charge_share DECIMAL(12,2),
    status VARCHAR(18) NOT NULL,
    PRIMARY KEY (request_no, load_no),
    FOREIGN KEY (request_no) REFERENCES firing_request (request_no),
    FOREIGN KEY (load_no) REFERENCES firing_load (load_no),
    CHECK (accepted_piece_count > 0),
    CHECK (actual_loaded_piece_count IS NULL OR
        (actual_loaded_piece_count > 0 AND actual_loaded_piece_count <= accepted_piece_count)),
    CHECK (occupied_shelf_area_m2 > 0),
    CHECK (quoted_charge_share >= 0),
    CHECK (final_charge_share IS NULL OR final_charge_share >= 0),
    CHECK (status IN ('Reserved', 'Loaded', 'Fired', 'Ready',
        'PartlyCollected', 'Collected', 'Cancelled')),
    CHECK (status IN ('Reserved', 'Cancelled') OR actual_loaded_piece_count IS NOT NULL),
    CHECK (status IN ('Reserved', 'Cancelled')
        OR accepted_piece_count = actual_loaded_piece_count)
) ENGINE=InnoDB;

CREATE TABLE firing_run (
    run_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    operator_staff_no BIGINT NOT NULL,
    safety_approved_at DATETIME(6) NOT NULL,
    started_at DATETIME(6) NOT NULL,
    ended_at DATETIME(6),
    peak_temperature_c DECIMAL(6,1),
    actual_soak_minutes INTEGER,
    actual_atmosphere VARCHAR(20),
    energy_consumed_kwh DECIMAL(12,3),
    variance_notes TEXT,
    status VARCHAR(10) NOT NULL,
    PRIMARY KEY (run_no),
    FOREIGN KEY (load_no) REFERENCES firing_load (load_no),
    FOREIGN KEY (operator_staff_no) REFERENCES staff (staff_no),
    UNIQUE (load_no),
    CHECK (run_no > 0),
    CHECK (safety_approved_at <= started_at),
    CHECK (ended_at IS NULL OR ended_at >= started_at),
    CHECK (peak_temperature_c IS NULL OR peak_temperature_c >= 0),
    CHECK (actual_soak_minutes IS NULL OR actual_soak_minutes >= 0),
    CHECK (energy_consumed_kwh IS NULL OR energy_consumed_kwh >= 0),
    CHECK (actual_atmosphere IS NULL
        OR actual_atmosphere IN ('Oxidation', 'Reduction', 'Neutral', 'Other')),
    CHECK (status IN ('Started', 'Completed', 'Aborted')),
    CHECK ((status = 'Started' AND ended_at IS NULL)
        OR (status IN ('Completed', 'Aborted') AND ended_at IS NOT NULL)),
    CHECK (status <> 'Completed' OR (peak_temperature_c IS NOT NULL
        AND actual_soak_minutes IS NOT NULL AND actual_atmosphere IS NOT NULL))
) ENGINE=InnoDB;

CREATE TABLE outcome_record (
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    outcome_category VARCHAR(12) NOT NULL,
    piece_count INTEGER NOT NULL,
    severity VARCHAR(8) NOT NULL,
    notes TEXT,
    inspected_at DATETIME(6) NOT NULL,
    inspector_staff_no BIGINT NOT NULL,
    PRIMARY KEY (request_no, load_no, outcome_category),
    FOREIGN KEY (request_no, load_no)
        REFERENCES load_allocation (request_no, load_no),
    FOREIGN KEY (inspector_staff_no) REFERENCES staff (staff_no),
    CHECK (outcome_category IN ('Acceptable', 'Cracked', 'Warped',
        'GlazeFault', 'Destroyed', 'Other')),
    CHECK (piece_count > 0),
    CHECK (severity IN ('None', 'Minor', 'Major', 'Total'))
) ENGINE=InnoDB;

CREATE TABLE collection_receipt (
    receipt_no BIGINT NOT NULL,
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    issued_by_staff_no BIGINT NOT NULL,
    issued_at DATETIME(6) NOT NULL,
    returned_piece_count INTEGER NOT NULL,
    amount_received DECIMAL(12,2) NOT NULL,
    payment_mode VARCHAR(10),
    external_reference VARCHAR(100),
    collector_name VARCHAR(120) NOT NULL,
    collector_phone VARCHAR(20) NOT NULL,
    collector_kind VARCHAR(16) NOT NULL,
    authorization_reference VARCHAR(100),
    acknowledgement TEXT NOT NULL,
    status VARCHAR(10) NOT NULL,
    PRIMARY KEY (receipt_no),
    FOREIGN KEY (request_no, load_no) REFERENCES load_allocation (request_no, load_no),
    FOREIGN KEY (issued_by_staff_no) REFERENCES staff (staff_no),
    CHECK (receipt_no > 0),
    CHECK (returned_piece_count >= 0),
    CHECK (amount_received >= 0),
    CHECK (returned_piece_count > 0 OR amount_received > 0),
    CHECK (payment_mode IS NULL OR payment_mode IN ('Cash', 'UPI', 'Card', 'Bank')),
    CHECK (amount_received = 0 OR payment_mode IS NOT NULL),
    CHECK (collector_kind IN ('Artisan', 'Family', 'Representative')),
    CHECK (collector_kind = 'Artisan' OR authorization_reference IS NOT NULL),
    CHECK (status IN ('Issued', 'Completed', 'Disputed', 'Void'))
) ENGINE=InnoDB;

CREATE TABLE facility_contact (
    facility_code VARCHAR(16) NOT NULL,
    contact_number VARCHAR(20) NOT NULL,
    PRIMARY KEY (facility_code, contact_number),
    FOREIGN KEY (facility_code) REFERENCES facility (facility_code)
) ENGINE=InnoDB;

CREATE TABLE staff_role (
    staff_no BIGINT NOT NULL,
    role_name VARCHAR(12) NOT NULL,
    PRIMARY KEY (staff_no, role_name),
    FOREIGN KEY (staff_no) REFERENCES staff (staff_no),
    CHECK (role_name IN ('Coordinator', 'Operator', 'Inspector', 'Cashier'))
) ENGINE=InnoDB;

CREATE TABLE artisan_contact (
    artisan_no BIGINT NOT NULL,
    contact_number VARCHAR(20) NOT NULL,
    PRIMARY KEY (artisan_no, contact_number),
    FOREIGN KEY (artisan_no) REFERENCES artisan (artisan_no)
) ENGINE=InnoDB;

CREATE TABLE batch_surface_material (
    batch_no BIGINT NOT NULL,
    material_name VARCHAR(100) NOT NULL,
    PRIMARY KEY (batch_no, material_name),
    FOREIGN KEY (batch_no) REFERENCES pottery_batch (batch_no)
) ENGINE=InnoDB;

CREATE TABLE outcome_photo (
    request_no BIGINT NOT NULL,
    load_no BIGINT NOT NULL,
    outcome_category VARCHAR(12) NOT NULL,
    photo_ref VARCHAR(240) NOT NULL,
    PRIMARY KEY (request_no, load_no, outcome_category, photo_ref),
    FOREIGN KEY (request_no, load_no, outcome_category)
        REFERENCES outcome_record (request_no, load_no, outcome_category)
) ENGINE=InnoDB;

-- Indexed NULLs allow multiple historical requests / cancelled zones.
PREPARE fc_create_index FROM 'CREATE UNIQUE INDEX uq_open_request_per_batch ON firing_request
    ((CASE WHEN status IN (''Submitted'',''Queued'',''PartlyAllocated'',''FullyAllocated'')
           THEN batch_no ELSE NULL END))';
EXECUTE fc_create_index;
DEALLOCATE PREPARE fc_create_index;

PREPARE fc_create_index FROM 'CREATE UNIQUE INDEX uq_live_shelf_zone ON load_allocation
    (load_no, (CASE WHEN status <> ''Cancelled'' THEN shelf_zone ELSE NULL END))';
EXECUTE fc_create_index;
DEALLOCATE PREPARE fc_create_index;

-- ================================================================
-- 4B   Sample data before installing event triggers
-- ================================================================

-- Historical rows are loaded before the Phase 4 event programs are installed.
USE firingcircle_wb4;
START TRANSACTION;

INSERT INTO facility
    (facility_code, name, address_line, city, state, postal_code, opening_date, status)
VALUES
    ('FC-KH', 'Khurja Shared Kiln Centre', 'Potters Lane', 'Khurja',
     'Uttar Pradesh', '203131', '2022-04-01', 'Active'),
    ('FC-PT', 'Patiala Pottery Facility', 'Craft Court', 'Patiala',
     'Punjab', '147001', '2023-05-15', 'Active');

INSERT INTO staff
    (staff_no, facility_code, given_name, family_name, phone, employment_start_date, status)
VALUES
    (101, 'FC-KH', 'Noor', 'Bedi', '+91-0000000101', '2022-04-05', 'Active'),
    (102, 'FC-KH', 'Rohit', 'Saini', '+91-0000000102', '2022-07-11', 'Active'),
    (103, 'FC-PT', 'Sana', 'Mir', '+91-0000000103', '2023-05-18', 'Active'),
    (104, 'FC-KH', 'Arjun', 'Singh', '+91-0000000104', '2023-02-02', 'Active');

INSERT INTO staff_role (staff_no, role_name) VALUES
    (101, 'Coordinator'), (101, 'Inspector'),
    (102, 'Operator'), (102, 'Cashier'),
    (103, 'Coordinator'), (103, 'Operator'), (103, 'Inspector'), (103, 'Cashier'),
    (104, 'Inspector'), (104, 'Cashier');

INSERT INTO artisan
    (artisan_no, given_name, family_name, address_line, city, state, postal_code,
     craft_speciality, joined_on, status)
VALUES
    (11, 'Meera', 'Pal', 'Ceramics Row', 'Khurja', 'Uttar Pradesh',
     '203131', 'Wheel-thrown cups', '2024-03-01', 'Active'),
    (12, 'Harjit', 'Kaur', 'Clay Market', 'Patiala', 'Punjab',
     '147001', 'Glazed bowls', '2024-09-10', 'Active'),
    (13, 'Isha', NULL, 'Craft Lane', 'Patiala', 'Punjab',
     '147001', NULL, '2026-10-27', 'Active'),
    (14, 'Kabir', 'Dutt', 'Studio Lane', 'Khurja', 'Uttar Pradesh',
     '203131', 'Planters', '2025-02-01', 'Active');

INSERT INTO kiln
    (kiln_no, facility_code, label, kiln_type, energy_source, chamber_capacity_m3,
     usable_shelf_area_m2, max_safe_temperature_c, commissioned_on, status)
VALUES
    (201, 'FC-KH', 'K-01', 'Electric top-loading', 'Electric',
     0.850, 1.6000, 1220.0, '2022-03-30', 'Available'),
    (202, 'FC-PT', 'K-01', 'Electric front-loading', 'Electric',
     1.200, 2.1000, 1250.0, '2023-05-12', 'Available');

INSERT INTO firing_profile
    (profile_code, facility_code, profile_name, firing_stage, atmosphere,
     target_peak_c, ramp_schedule, soak_minutes, cooling_requirement, safety_notes, status)
VALUES
    ('KH-B01', 'FC-KH', 'Earthenware bisque', 'Bisque', 'Oxidation',
     980.0, 'Approved bisque ramp', 20, 'Cool to room temperature',
     'Check that ware is dry', 'Active'),
    ('PT-G01', 'FC-PT', 'Stoneware glaze', 'Glaze', 'Oxidation',
     1140.0, 'Approved stoneware glaze ramp', 30, 'Cool to room temperature',
     'Check clearance between pieces', 'Active'),
    ('KH-G01', 'FC-KH', 'Earthenware glaze', 'Glaze', 'Oxidation',
     1060.0, 'Approved earthenware glaze ramp', 15, 'Cool to room temperature',
     NULL, 'Active');

INSERT INTO pottery_batch
    (batch_no, artisan_no, prepared_on, product_type, clay_body, original_piece_count,
     max_length_cm, max_width_cm, max_height_cm, estimated_shelf_area_m2,
     handling_notes, status)
VALUES
    (301, 11, '2026-10-17', 'Cups', 'Red earthenware', 12,
     9.00, 8.00, 10.00, 0.3200, 'Keep upright', 'InProcess'),
    (302, 12, '2026-10-18', 'Bowls', 'Stoneware', 8,
     16.00, 16.00, 7.00, 0.3800, 'No stacking', 'Closed'),
    (303, 14, '2026-10-19', 'Planters', 'Red earthenware', 6,
     18.00, 18.00, 12.00, 0.3600, NULL, 'InProcess'),
    (304, 11, '2026-11-06', 'Tiles', 'Red earthenware', 6,
     12.00, 12.00, 1.00, 0.1100, 'Keep flat', 'Prepared');

INSERT INTO batch_surface_material (batch_no, material_name) VALUES
    (301, 'Iron slip'), (301, 'Clear earthenware glaze'),
    (302, 'Blue stoneware glaze'), (303, 'Clear earthenware glaze'), (304, 'Unglazed');

INSERT INTO firing_request
    (request_no, batch_no, profile_code, submitted_at, required_by, requested_piece_count,
     estimated_shelf_area_m2, priority, special_instructions, validator_staff_no,
     validated_at, validation_notes, status)
VALUES
    (401, 301, 'KH-B01', '2026-10-18 09:00', '2026-10-23 18:00', 12,
     0.3200, 'Normal', NULL, 101, '2026-10-18 10:00', 'Dry ware declared', 'Completed'),
    (402, 302, 'PT-G01', '2026-10-23 09:30', '2026-10-28 18:00', 8,
     0.3800, 'Normal', 'Keep glaze surfaces clear', 103,
     '2026-10-23 11:00', 'Profile and finish checked', 'Completed'),
    (403, 303, 'KH-G01', '2026-11-05 09:00', '2026-11-09 18:00', 6,
     0.3600, 'Urgent', NULL, 101, '2026-11-05 10:00', 'Glaze checked', 'FullyAllocated'),
    (404, 301, 'KH-G01', '2026-11-06 09:00', NULL, 10,
     0.2800, 'Normal', 'Acceptable bisque pieces only', NULL, NULL, NULL, 'Submitted'),
    (405, 302, 'PT-G01', '2026-10-19 09:00', NULL, 8,
     0.3800, 'Normal', 'Withdrawn before validation', NULL, NULL, NULL, 'Cancelled'),
    (406, 303, 'KH-B01', '2026-10-19 11:00', '2026-10-23 18:00', 6,
     0.3600, 'Normal', NULL, 101, '2026-10-19 12:00', 'Dry ware declared', 'Completed');

-- Rounding adjustment is intentionally omitted to exercise DEFAULT 0.
INSERT INTO firing_load
    (load_no, kiln_no, profile_code, coordinator_staff_no, planned_at, confirmed_at,
     estimated_run_charge, final_run_charge, status)
VALUES
    (501, 201, 'KH-B01', 101, '2026-10-20 09:00', NULL,
     600.00, 600.00, 'Forming'),
    (502, 202, 'PT-G01', 103, '2026-10-25 09:00', NULL,
     550.00, 560.00, 'Forming'),
    (503, 201, 'KH-G01', 101, '2026-11-08 14:00', NULL, 250.00, NULL, 'Forming');

INSERT INTO load_allocation
    (request_no, load_no, accepted_piece_count, actual_loaded_piece_count,
     shelf_zone, occupied_shelf_area_m2, allocated_at, quoted_charge_share,
     final_charge_share, status)
VALUES
    (401, 501, 12, 12, 'Upper-A', 0.3200, '2026-10-19 14:00', 400.00, 400.00, 'Loaded'),
    (406, 501, 6, 6, 'Lower-A', 0.3600, '2026-10-19 14:30', 200.00, 200.00, 'Loaded'),
    (402, 502, 8, 8, 'Centre-A', 0.3800, '2026-10-24 14:00', 550.00, 560.00, 'Loaded'),
    (403, 503, 6, NULL, 'Upper-A', 0.3600, '2026-11-05 15:00', 250.00, NULL, 'Reserved');

-- Confirm the two historical loads after their reservations exist.
UPDATE firing_load SET status = 'Confirmed', confirmed_at = '2026-10-19 16:00' WHERE load_no = 501;
UPDATE firing_load SET status = 'Confirmed', confirmed_at = '2026-10-24 17:00' WHERE load_no = 502;

INSERT INTO firing_run
    (run_no, load_no, operator_staff_no, safety_approved_at, started_at, ended_at,
     peak_temperature_c, actual_soak_minutes, actual_atmosphere, energy_consumed_kwh,
     variance_notes, status)
VALUES
    (601, 501, 102, '2026-10-20 08:40', '2026-10-20 09:00', '2026-10-20 17:00',
     980.0, 20, 'Oxidation', 24.600, NULL, 'Completed'),
    (602, 502, 103, '2026-10-25 08:40', '2026-10-25 09:00', '2026-10-25 18:00',
     1138.0, 30, 'Oxidation', 31.200, 'Peak 2 C below target', 'Completed');

-- Cooling clearance is an operator decision recorded by this state transition.
UPDATE firing_load SET status = 'Cooling' WHERE load_no IN (501,502);
UPDATE load_allocation SET status = 'Ready' WHERE load_no IN (501,502);

INSERT INTO outcome_record
    (request_no, load_no, outcome_category, piece_count, severity, notes,
     inspected_at, inspector_staff_no)
VALUES
    (401, 501, 'Acceptable', 10, 'None', NULL, '2026-10-21 10:00', 104),
    (401, 501, 'Cracked', 1, 'Minor', 'Surface crack', '2026-10-21 10:03', 104),
    (401, 501, 'Destroyed', 1, 'Total', 'Collapsed during firing', '2026-10-21 10:06', 104),
    (406, 501, 'Acceptable', 6, 'None', NULL, '2026-10-21 10:20', 101),
    (402, 502, 'Acceptable', 7, 'None', NULL, '2026-10-26 11:00', 103),
    (402, 502, 'GlazeFault', 1, 'Minor', 'Pinholes', '2026-10-26 11:03', 103);

INSERT INTO collection_receipt
    (receipt_no, request_no, load_no, issued_by_staff_no, issued_at, returned_piece_count,
     amount_received, payment_mode, external_reference, collector_name, collector_phone,
     collector_kind, authorization_reference, acknowledgement, status)
VALUES
    (701, 401, 501, 104, '2026-10-21 14:00', 6, 250.00, 'UPI', 'DEMO-701',
     'Meera Pal', '+91-0000000011', 'Artisan', NULL, 'Received six cups', 'Completed'),
    (702, 401, 501, 104, '2026-10-22 12:00', 5, 150.00, 'Cash', NULL,
     'Dev Pal', '+91-0000000092', 'Family', 'AUTH-702',
     'Received remaining five cups', 'Completed'),
    (703, 402, 502, 103, '2026-10-26 16:00', 8, 560.00, 'Card', 'DEMO-703',
     'Harjit Kaur', '+91-0000000012', 'Artisan', NULL, 'Received eight bowls', 'Completed'),
    (704, 406, 501, 102, '2026-10-21 15:00', 6, 200.00, 'UPI', 'DEMO-704',
     'Kabir Dutt', '+91-0000000014', 'Artisan', NULL, 'Received six planters', 'Completed');

INSERT INTO facility_contact (facility_code, contact_number) VALUES
    ('FC-KH', '+91-0000000201'), ('FC-KH', '+91-0000000203'), ('FC-PT', '+91-0000000202');

INSERT INTO artisan_contact (artisan_no, contact_number) VALUES
    (11, '+91-0000000011'), (11, '+91-0000000092'),
    (12, '+91-0000000012'), (13, '+91-0000000013'), (14, '+91-0000000014');

-- These are fictional photo reference strings, not attached image files.
INSERT INTO outcome_photo (request_no, load_no, outcome_category, photo_ref) VALUES
    (401, 501, 'Cracked', 'sample/401-501-cracked-detail.jpg'),
    (401, 501, 'Cracked', 'sample/401-501-cracked-overview.jpg'),
    (402, 502, 'GlazeFault', 'sample/402-502-glaze-fault.jpg');

UPDATE load_allocation SET status = 'Collected' WHERE load_no IN (501,502);
UPDATE firing_load SET status = 'Closed' WHERE load_no IN (501,502);

INSERT INTO pottery_batch
    (batch_no, artisan_no, prepared_on, product_type, clay_body, original_piece_count,
     max_length_cm, max_width_cm, max_height_cm, estimated_shelf_area_m2, handling_notes, status)
VALUES
    (305, 11, '2026-12-05', 'Mugs', 'Red earthenware', 8, 10, 9, 10, 0.3200, NULL, 'Prepared'),
    (306, 14, '2026-12-05', 'Lanterns', 'Red earthenware', 6, 12, 12, 14, 0.2400, NULL, 'Prepared'),
    (307, 11, '2026-12-06', 'Saucers', 'Red earthenware', 4, 12, 12, 3, 0.1400, NULL, 'InProcess'),
    (308, 14, '2026-12-04', 'Cups', 'Red earthenware', 5, 9, 8, 9, 0.1600, NULL, 'Stored'),
    (309, 14, '2026-12-04', 'Vases', 'Red earthenware', 3, 10, 10, 15, 0.1400, NULL, 'Stored');

INSERT INTO batch_surface_material (batch_no, material_name) VALUES
    (305,'Clear earthenware glaze'), (306,'Clear earthenware glaze'),
    (307,'Clear earthenware glaze'), (308,'Unglazed'), (309,'Unglazed');

INSERT INTO firing_request
    (request_no, batch_no, profile_code, submitted_at, required_by, requested_piece_count,
     estimated_shelf_area_m2, priority, special_instructions,
     validator_staff_no, validated_at, validation_notes, status)
VALUES
    (407,305,'KH-G01','2026-12-07 09:00','2026-12-10 18:00',8,
     0.3200,'Normal',NULL,NULL,NULL,NULL,'Submitted'),
    (408,306,'KH-G01','2026-12-06 09:00','2026-12-07 18:00',6,
     0.2400,'Urgent',NULL,101,'2026-12-06 10:00','Glaze checked','Queued'),
    (409,307,'KH-G01','2026-12-07 10:00','2026-12-09 09:30',4,
     0.1400,'Normal',NULL,101,'2026-12-07 11:00','Glaze checked','PartlyAllocated'),
    (410,308,'KH-B01','2026-12-05 09:00',NULL,5,
     0.1600,'Normal',NULL,101,'2026-12-05 10:00','Dry ware checked','FullyAllocated'),
    (411,309,'KH-B01','2026-12-05 11:00',NULL,3,
     0.1400,'Normal',NULL,101,'2026-12-05 12:00','Dry ware checked','FullyAllocated');

INSERT INTO firing_load
    (load_no, kiln_no, profile_code, coordinator_staff_no, planned_at, confirmed_at,
     estimated_run_charge, final_run_charge, status)
VALUES
    (504,201,'KH-B01',101,'2026-12-07 08:00','2026-12-06 16:00',200,NULL,'Cooling'),
    (505,201,'KH-G01',101,'2026-12-09 09:00',NULL,300,NULL,'Forming');

INSERT INTO load_allocation
    (request_no, load_no, accepted_piece_count, actual_loaded_piece_count,
     shelf_zone, occupied_shelf_area_m2, allocated_at, quoted_charge_share,
     final_charge_share, status)
VALUES
    (410,504,5,5,'Upper-A',0.1600,'2026-12-06 10:00',125,125,'Ready'),
    (411,504,3,3,'Lower-A',0.1400,'2026-12-06 11:00',75,75,'Ready'),
    (409,505,1,NULL,'Lower-B',0.0350,'2026-12-07 12:00',25,NULL,'Reserved');

INSERT INTO firing_run
    (run_no, load_no, operator_staff_no, safety_approved_at, started_at, ended_at,
     peak_temperature_c, actual_soak_minutes, actual_atmosphere,
     energy_consumed_kwh, variance_notes, status)
VALUES
    (603,504,102,'2026-12-07 07:45','2026-12-07 08:00','2026-12-07 16:00',
     980,20,'Oxidation',22.900,NULL,'Completed');

INSERT INTO outcome_record
    (request_no, load_no, outcome_category, piece_count, severity, notes,
     inspected_at, inspector_staff_no)
VALUES
    (410,504,'Acceptable',4,'None',NULL,'2026-12-08 09:00',104),
    (410,504,'Destroyed',1,'Total','Collapsed','2026-12-08 09:02',104),
    (411,504,'Acceptable',2,'None',NULL,'2026-12-08 09:04',104),
    (411,504,'Cracked',1,'Minor','Surface crack','2026-12-08 09:06',104);

COMMIT;

-- ================================================================
-- 4C   Two functions, two cursor procedures, two other procedures and two triggers
-- ================================================================

USE firingcircle_wb4;

DELIMITER $$

-- [C1] Unallocated pieces for a firing request.
CREATE FUNCTION fn_unallocated_pieces(p_request_no BIGINT)
RETURNS INT NOT DETERMINISTIC READS SQL DATA
BEGIN
    DECLARE v_requested INT;
    DECLARE v_reserved BIGINT;
    DECLARE EXIT HANDLER FOR NOT FOUND
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Firing request does not exist';

    IF p_request_no IS NULL OR p_request_no <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Supply a positive request number';
    END IF;
    SELECT requested_piece_count INTO v_requested
    FROM firing_request WHERE request_no = p_request_no;

    SELECT COALESCE(SUM(accepted_piece_count), 0) INTO v_reserved
    FROM load_allocation WHERE request_no = p_request_no AND status <> 'Cancelled';
    IF v_reserved > v_requested THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reserved count exceeds request quantity';
    END IF;
    RETURN v_requested - v_reserved;
END$$

-- [C2] Returnable pieces after complete inspection.
CREATE FUNCTION fn_returnable_pieces(p_request_no BIGINT, p_load_no BIGINT)
RETURNS INT NOT DETERMINISTIC READS SQL DATA
BEGIN
    DECLARE v_loaded INT;
    DECLARE v_state VARCHAR(18);
    DECLARE v_ended DATETIME(6);
    DECLARE v_inspected BIGINT;
    DECLARE v_destroyed BIGINT;
    DECLARE v_first_inspection DATETIME(6);
    DECLARE v_returnable INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR NOT FOUND
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Request and load do not form an allocation';

    IF p_request_no IS NULL OR p_request_no <= 0 OR p_load_no IS NULL OR p_load_no <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Supply positive request and load numbers';
    END IF;
    SELECT a.actual_loaded_piece_count, a.status, r.ended_at INTO v_loaded, v_state, v_ended
    FROM load_allocation a LEFT JOIN firing_run r
      ON r.load_no = a.load_no AND r.status IN ('Completed','Aborted')
    WHERE a.request_no = p_request_no AND a.load_no = p_load_no;

    IF v_loaded IS NOT NULL AND v_state NOT IN ('Reserved','Cancelled') AND v_ended IS NOT NULL THEN
        SELECT COALESCE(SUM(piece_count), 0),
               COALESCE(SUM(CASE WHEN outcome_category = 'Destroyed' THEN piece_count END), 0),
               MIN(inspected_at)
        INTO v_inspected, v_destroyed, v_first_inspection
        FROM outcome_record WHERE request_no = p_request_no AND load_no = p_load_no;
        IF v_first_inspection < v_ended THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Inspection time precedes run end';
        END IF;
        IF v_inspected > v_loaded THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Inspected count exceeds loaded quantity';
        END IF;
        IF v_inspected = v_loaded THEN SET v_returnable = v_loaded - v_destroyed; END IF;
    END IF;
    RETURN v_returnable;
END$$

-- [A1] Walk a facility's open allocation queue in priority order.
CREATE PROCEDURE cur_dispatch_queue(IN p_facility VARCHAR(16), IN p_reference_at DATETIME(6))
MODIFIES SQL DATA
BEGIN
    DECLARE v_done BOOLEAN DEFAULT FALSE;
    DECLARE v_table_created BOOLEAN DEFAULT FALSE;
    DECLARE v_request BIGINT;
    DECLARE v_priority VARCHAR(8);
    DECLARE v_due DATETIME(6);
    DECLARE v_remaining INT;
    DECLARE v_position INT DEFAULT 0;
    DECLARE v_flag VARCHAR(16);

    DECLARE request_cursor CURSOR FOR
        SELECT q.request_no, q.priority, q.required_by, fn_unallocated_pieces(q.request_no)
        FROM firing_request q JOIN firing_profile p USING (profile_code)
        WHERE p.facility_code = p_facility AND q.status IN ('Queued','PartlyAllocated')
        ORDER BY (q.priority = 'Urgent') DESC, q.required_by IS NULL,
                 q.required_by, q.submitted_at, q.request_no;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_table_created THEN DROP TEMPORARY TABLE tmp_fc_dispatch; END IF;
        RESIGNAL;
    END;

    IF p_reference_at IS NULL OR NOT EXISTS (
        SELECT 1 FROM facility WHERE facility_code = p_facility
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Supply a known facility and reference time';
    END IF;

    CREATE TEMPORARY TABLE tmp_fc_dispatch (
        queue_position INT PRIMARY KEY, request_no BIGINT, priority VARCHAR(8),
        pieces_to_place INT, due_flag VARCHAR(16)
    ) ENGINE=InnoDB;
    SET v_table_created = TRUE;
    OPEN request_cursor;
    queue_loop: LOOP
        FETCH request_cursor INTO v_request, v_priority, v_due, v_remaining;
        IF v_done THEN LEAVE queue_loop; END IF;
        IF v_remaining > 0 THEN
            SET v_position = v_position + 1;
            SET v_flag = CASE
                WHEN v_due IS NULL THEN 'No deadline'
                WHEN v_due < p_reference_at THEN 'Overdue'
                WHEN TIMESTAMPDIFF(MICROSECOND,p_reference_at,v_due) <= 86400000000
                    THEN 'Due within 24h'
                ELSE 'On track'
            END;
            INSERT INTO tmp_fc_dispatch VALUES
                (v_position, v_request, v_priority, v_remaining, v_flag);
        END IF;
    END LOOP;
    CLOSE request_cursor;
    SELECT * FROM tmp_fc_dispatch ORDER BY queue_position;
    DROP TEMPORARY TABLE tmp_fc_dispatch;
END$$

-- [A2] Reconcile the inspection totals for each allocation in a load.
CREATE PROCEDURE cur_check_load_outcomes(IN p_load_no BIGINT)
MODIFIES SQL DATA
BEGIN
    DECLARE v_done BOOLEAN DEFAULT FALSE;
    DECLARE v_table_created BOOLEAN DEFAULT FALSE;
    DECLARE v_request BIGINT;
    DECLARE v_loaded INT;
    DECLARE v_state VARCHAR(18);
    DECLARE v_ended DATETIME(6);
    DECLARE v_counted BIGINT;
    DECLARE v_destroyed BIGINT;
    DECLARE v_first_inspection DATETIME(6);
    DECLARE v_returnable INT;
    DECLARE v_flag VARCHAR(16);

    DECLARE allocation_cursor CURSOR FOR
        SELECT a.request_no, a.actual_loaded_piece_count, a.status, r.ended_at,
               COALESCE(o.inspected,0), COALESCE(o.destroyed,0), o.first_inspection
        FROM load_allocation a
        LEFT JOIN firing_run r ON r.load_no = a.load_no AND r.status IN ('Completed','Aborted')
        LEFT JOIN (
            SELECT request_no, load_no, SUM(piece_count) AS inspected,
                   SUM(CASE WHEN outcome_category='Destroyed'
                            THEN piece_count ELSE 0 END) AS destroyed,
                   MIN(inspected_at) AS first_inspection
            FROM outcome_record WHERE load_no = p_load_no GROUP BY request_no, load_no
        ) o ON o.request_no = a.request_no AND o.load_no = a.load_no
        WHERE a.load_no = p_load_no AND a.status <> 'Cancelled' ORDER BY a.request_no;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_table_created THEN DROP TEMPORARY TABLE tmp_fc_inspection; END IF;
        RESIGNAL;
    END;

    IF NOT EXISTS (SELECT 1 FROM firing_load WHERE load_no = p_load_no) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Firing load does not exist';
    END IF;

    CREATE TEMPORARY TABLE tmp_fc_inspection (
        request_no BIGINT PRIMARY KEY, loaded INT, inspected BIGINT,
        destroyed BIGINT, returnable INT, result VARCHAR(16)
    ) ENGINE=InnoDB;
    SET v_table_created = TRUE;
    OPEN allocation_cursor;
    inspection_loop: LOOP
        FETCH allocation_cursor INTO v_request, v_loaded, v_state, v_ended,
                                     v_counted, v_destroyed, v_first_inspection;
        IF v_done THEN LEAVE inspection_loop; END IF;
        SET v_flag = CASE
            WHEN v_loaded IS NULL OR v_state = 'Reserved' THEN 'Not loaded'
            WHEN v_ended IS NULL THEN 'Run not ended'
            WHEN v_first_inspection < v_ended THEN 'Timing error'
            WHEN v_counted < v_loaded THEN 'Incomplete'
            WHEN v_counted > v_loaded THEN 'Overcount'
            ELSE 'Reconciled'
        END;
        SET v_returnable = IF(v_flag = 'Reconciled', v_loaded - v_destroyed, NULL);
        INSERT INTO tmp_fc_inspection VALUES
            (v_request, v_loaded, v_counted, v_destroyed, v_returnable, v_flag);
    END LOOP;
    CLOSE allocation_cursor;
    SELECT * FROM tmp_fc_inspection ORDER BY request_no;
    DROP TEMPORARY TABLE tmp_fc_inspection;
END$$

-- [B1] Validate a submitted request and queue it in a single transaction.
CREATE PROCEDURE sp_queue_request(
    IN p_request_no BIGINT, IN p_validator BIGINT, IN p_validated_at DATETIME(6),
    IN p_notes VARCHAR(500), OUT p_new_status VARCHAR(18)
)
MODIFIES SQL DATA
BEGIN
    DECLARE v_state VARCHAR(18);
    DECLARE v_profile VARCHAR(16);
    DECLARE v_batch BIGINT;
    DECLARE v_submitted DATETIME(6);
    DECLARE v_requested INT;
    DECLARE v_batch_pieces INT;
    DECLARE v_authorized INT;
    DECLARE v_materials INT;
    DECLARE EXIT HANDLER FOR NOT FOUND
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Firing request does not exist';
    END;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

    START TRANSACTION;
    IF p_validated_at IS NULL OR NULLIF(TRIM(p_notes),'') IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Validation time and notes are required';
    END IF;

    SELECT status, profile_code, batch_no, submitted_at, requested_piece_count
    INTO v_state, v_profile, v_batch, v_submitted, v_requested
    FROM firing_request WHERE request_no = p_request_no FOR UPDATE;
    SELECT original_piece_count INTO v_batch_pieces
    FROM pottery_batch WHERE batch_no = v_batch LOCK IN SHARE MODE;
    IF v_state <> 'Submitted' OR p_validated_at < v_submitted OR v_requested > v_batch_pieces THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Request is not eligible for validation';
    END IF;

    SELECT COUNT(*) INTO v_authorized
    FROM firing_profile p JOIN staff s USING (facility_code) JOIN staff_role r USING (staff_no)
    WHERE p.profile_code = v_profile AND p.status = 'Active' AND s.staff_no = p_validator
      AND s.status = 'Active' AND r.role_name = 'Coordinator'
      AND s.employment_start_date <= DATE(p_validated_at) LOCK IN SHARE MODE;
    IF v_authorized = 0 THEN
        SIGNAL SQLSTATE '45000' SET
            MESSAGE_TEXT = 'Validation requires an active same-site coordinator and profile';
    END IF;

    SELECT COUNT(*) INTO v_materials FROM batch_surface_material WHERE batch_no = v_batch LOCK IN SHARE MODE;
    IF v_materials = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The batch needs a material declaration';
    END IF;

    UPDATE firing_request SET validator_staff_no = p_validator, validated_at = p_validated_at,
           validation_notes = TRIM(p_notes), status = 'Queued' WHERE request_no = p_request_no;
    SET p_new_status = 'Queued';
    COMMIT;
END$$

-- [B2] Reserve a shelf zone and return the request's remaining quantity.
CREATE PROCEDURE sp_reserve_shelf(
    IN p_request_no BIGINT, IN p_load_no BIGINT, IN p_pieces INT, IN p_zone VARCHAR(40),
    IN p_area DECIMAL(10,4), IN p_quote DECIMAL(12,2), IN p_allocated_at DATETIME(6),
    OUT p_remaining INT
)
MODIFIES SQL DATA
BEGIN
    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Allocation pair or live shelf zone already exists';
    END;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

    START TRANSACTION;
    INSERT INTO load_allocation
        (request_no,load_no,accepted_piece_count,shelf_zone,occupied_shelf_area_m2,
         allocated_at,quoted_charge_share,status)
    VALUES (p_request_no,p_load_no,p_pieces,TRIM(p_zone),p_area,p_allocated_at,p_quote,'Reserved');
    SET p_remaining = fn_unallocated_pieces(p_request_no);
    COMMIT;
END$$

-- [D1] Validate each new reservation and advance the request automatically.
CREATE TRIGGER trg_allocation_before_insert
BEFORE INSERT ON load_allocation FOR EACH ROW
BEGIN
    DECLARE v_request_state VARCHAR(18);
    DECLARE v_request_profile VARCHAR(16);
    DECLARE v_requested INT;
    DECLARE v_validated DATETIME(6);
    DECLARE v_load_state VARCHAR(12);
    DECLARE v_load_profile VARCHAR(16);
    DECLARE v_kiln_no BIGINT;
    DECLARE v_coordinator BIGINT;
    DECLARE v_kiln_state VARCHAR(12);
    DECLARE v_capacity DECIMAL(10,4);
    DECLARE v_compatible BOOLEAN;
    DECLARE v_reserved BIGINT;
    DECLARE v_area DECIMAL(18,4);
    DECLARE EXIT HANDLER FOR NOT FOUND
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reservation requires an existing request and load';

    IF NOT (NEW.status <=> 'Reserved') OR NEW.actual_loaded_piece_count IS NOT NULL
       OR NEW.final_charge_share IS NOT NULL OR NEW.accepted_piece_count IS NULL
       OR NEW.accepted_piece_count <= 0 OR NEW.occupied_shelf_area_m2 IS NULL
       OR NEW.occupied_shelf_area_m2 <= 0 OR NULLIF(TRIM(NEW.shelf_zone),'') IS NULL
       OR NEW.quoted_charge_share IS NULL OR NEW.quoted_charge_share < 0
       OR NEW.allocated_at IS NULL THEN
        SIGNAL SQLSTATE '45000' SET
            MESSAGE_TEXT = 'Supply a new reservation with pieces, zone, area, quote and time';
    END IF;
    SET NEW.shelf_zone = TRIM(NEW.shelf_zone);

    SELECT status, profile_code, requested_piece_count, validated_at
    INTO v_request_state, v_request_profile, v_requested, v_validated
    FROM firing_request WHERE request_no = NEW.request_no FOR UPDATE;
    SELECT status, profile_code, kiln_no, coordinator_staff_no
    INTO v_load_state, v_load_profile, v_kiln_no, v_coordinator
    FROM firing_load WHERE load_no = NEW.load_no FOR UPDATE;
    SELECT k.status, k.usable_shelf_area_m2,
           p.status = 'Active' AND p.facility_code = k.facility_code
           AND s.facility_code = k.facility_code AND p.target_peak_c <= k.max_safe_temperature_c
    INTO v_kiln_state, v_capacity, v_compatible
    FROM kiln k JOIN firing_profile p ON p.profile_code = v_load_profile
    JOIN staff s ON s.staff_no = v_coordinator
    WHERE k.kiln_no = v_kiln_no LOCK IN SHARE MODE;
    IF v_request_state NOT IN ('Queued','PartlyAllocated') OR v_validated IS NULL
       OR NEW.allocated_at < v_validated OR v_load_state <> 'Forming' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reserve only a validated request in a forming load';
    END IF;
    IF v_request_profile <> v_load_profile OR NOT v_compatible THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Request, load and kiln profile are incompatible';
    END IF;
    IF v_kiln_state IN ('Maintenance','Retired') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Kiln is in maintenance or retired';
    END IF;

    SELECT COALESCE(SUM(accepted_piece_count),0) INTO v_reserved
    FROM load_allocation WHERE request_no = NEW.request_no AND status <> 'Cancelled' LOCK IN SHARE MODE;
    SELECT COALESCE(SUM(occupied_shelf_area_m2),0) INTO v_area
    FROM load_allocation WHERE load_no = NEW.load_no AND status <> 'Cancelled' LOCK IN SHARE MODE;
    IF v_reserved + NEW.accepted_piece_count > v_requested THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reservation exceeds requested pieces';
    END IF;
    IF v_area + NEW.occupied_shelf_area_m2 > v_capacity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reservation exceeds kiln shelf capacity';
    END IF;

    UPDATE firing_request SET status = IF(
        v_reserved + NEW.accepted_piece_count = v_requested, 'FullyAllocated', 'PartlyAllocated'
    ) WHERE request_no = NEW.request_no;
END$$

-- [D2] Reject closure until the run, inspections and charges agree.
CREATE TRIGGER trg_load_before_close
BEFORE UPDATE ON firing_load FOR EACH ROW
BEGIN
    DECLARE v_ended DATETIME(6);
    DECLARE v_allocations BIGINT;
    DECLARE v_incomplete BIGINT;
    DECLARE v_shares DECIMAL(22,2);

    IF OLD.status = 'Closed' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Closed load cannot be edited';
    END IF;
    IF NEW.status = 'Closed' THEN
        IF OLD.status <> 'Cooling' OR NEW.load_no <> OLD.load_no OR NEW.kiln_no <> OLD.kiln_no
           OR NEW.profile_code <> OLD.profile_code
           OR NEW.coordinator_staff_no <> OLD.coordinator_staff_no THEN
            SIGNAL SQLSTATE '45000' SET
                MESSAGE_TEXT = 'Close a cooling load with its original references';
        END IF;
        SELECT MAX(ended_at) INTO v_ended FROM firing_run
        WHERE load_no = OLD.load_no AND status IN ('Completed','Aborted') LOCK IN SHARE MODE;
        IF v_ended IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Load cannot close before its run ends';
        END IF;
        IF EXISTS (
            SELECT 1 FROM outcome_record o JOIN load_allocation a USING (request_no,load_no)
            WHERE a.load_no = OLD.load_no AND a.status <> 'Cancelled' AND o.inspected_at < v_ended
            LOCK IN SHARE MODE
        ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Inspection time precedes run end';
        END IF;

        SELECT COUNT(*), COALESCE(SUM(final_charge_share),0) INTO v_allocations, v_shares
        FROM load_allocation WHERE load_no = OLD.load_no AND status <> 'Cancelled' LOCK IN SHARE MODE;
        SELECT COUNT(*) INTO v_incomplete
        FROM load_allocation a WHERE a.load_no = OLD.load_no AND a.status <> 'Cancelled'
          AND (a.status = 'Reserved' OR a.actual_loaded_piece_count IS NULL
            OR a.final_charge_share IS NULL OR a.actual_loaded_piece_count <> (
                SELECT COALESCE(SUM(o.piece_count),0) FROM outcome_record o
                WHERE o.request_no = a.request_no AND o.load_no = a.load_no
                LOCK IN SHARE MODE
            )) LOCK IN SHARE MODE;

        IF v_allocations = 0 OR v_incomplete > 0 THEN
            SIGNAL SQLSTATE '45000' SET
                MESSAGE_TEXT = 'Complete the inspection counts and allocation shares first';
        END IF;
        IF NEW.final_run_charge IS NULL
           OR NEW.final_run_charge <> v_shares + NEW.rounding_adjustment THEN
            SIGNAL SQLSTATE '45000' SET
                MESSAGE_TEXT = 'Final charge must equal allocation shares plus rounding';
        END IF;
    END IF;
END$$

DELIMITER ;

-- ================================================================
-- 4D   Run the eight demonstrations in order
-- ================================================================

USE firingcircle_wb4;

-- [A1] Queue with two decisions and an empty queue in a known facility.
CALL cur_dispatch_queue('FC-KH', '2026-12-08 10:00:00');
CALL cur_dispatch_queue('FC-PT', '2026-12-08 10:00:00');

-- [A2] Two inspected allocations plus an allocation that is not loaded yet.
CALL cur_check_load_outcomes(504);
CALL cur_check_load_outcomes(505);

-- [B1] Queue request 407 and verify the stored validation.
CALL sp_queue_request(407, 101, '2026-12-08 10:15:00',
    'Glaze and piece count checked', @new_status);
SELECT request_no, @new_status AS returned_status, status AS stored_status,
       validator_staff_no FROM firing_request WHERE request_no = 407;

-- [B2] Reserve five out of eight pieces for the same request.
CALL sp_reserve_shelf(407, 505, 5, 'Top-B', 0.2000, 100.00,
    '2026-12-08 11:00:00', @remaining);
SELECT a.request_no, a.load_no, a.accepted_piece_count AS reserved,
       @remaining AS remaining, q.status AS request_status
FROM load_allocation a JOIN firing_request q USING (request_no)
WHERE a.request_no = 407 AND a.load_no = 505;

-- [C1] Check a partial allocation and a fully allocated request.
SELECT request_no, requested_piece_count AS requested,
       fn_unallocated_pieces(request_no) AS unallocated
FROM firing_request WHERE request_no IN (403, 407, 408, 409) ORDER BY request_no;

-- [C2] Exclude destroyed ware, keep cracked ware and show a pending count.
SELECT request_no, load_no, actual_loaded_piece_count AS loaded,
       fn_returnable_pieces(request_no,load_no) AS returnable
FROM load_allocation WHERE (request_no,load_no) IN ((409,505),(410,504),(411,504))
ORDER BY request_no;

-- [D1] A direct INSERT fires the trigger without a CALL.
START TRANSACTION;
INSERT INTO load_allocation
    (request_no,load_no,accepted_piece_count,shelf_zone,occupied_shelf_area_m2,
     allocated_at,quoted_charge_share,status)
VALUES (408,505,6,'  Upper-C  ',0.2400,'2026-12-08 11:30:00',150.00,'Reserved');
SELECT a.request_no, a.shelf_zone, a.accepted_piece_count AS reserved,
       q.status AS request_status
FROM load_allocation a JOIN firing_request q USING (request_no)
WHERE a.request_no = 408 AND a.load_no = 505;
ROLLBACK;

-- [D2] A direct UPDATE fires the closing check without a CALL.
START TRANSACTION;
UPDATE firing_load SET final_run_charge = 200.00, status = 'Closed' WHERE load_no = 504;
SELECT load_no, status, final_run_charge FROM firing_load WHERE load_no = 504;
ROLLBACK;

-- ================================================================
-- 5    Read-only demonstration queries
-- ================================================================

USE firingcircle_wb4;

-- Trace Meera's five reserved mugs. The request still has three unallocated.
SELECT ar.given_name, ar.family_name, b.product_type, q.request_no,
       q.requested_piece_count AS requested, a.load_no, a.shelf_zone,
       a.accepted_piece_count AS reserved,
       fn_unallocated_pieces(q.request_no) AS remaining, q.status
FROM artisan ar
JOIN pottery_batch b ON b.artisan_no = ar.artisan_no
JOIN firing_request q ON q.batch_no = b.batch_no
JOIN load_allocation a ON a.request_no = q.request_no
WHERE q.request_no = 407 AND a.load_no = 505;

-- The queue now includes the partially allocated request 407.
CALL cur_dispatch_queue('FC-KH','2026-12-08 11:00:00');
CALL cur_check_load_outcomes(504);

SELECT request_no, load_no, actual_loaded_piece_count AS loaded,
       fn_returnable_pieces(request_no,load_no) AS returnable
FROM load_allocation WHERE (request_no,load_no) IN ((409,505),(410,504),(411,504))
ORDER BY request_no;

SELECT routine_name AS program, routine_type AS object_type
FROM information_schema.routines WHERE routine_schema = DATABASE()
UNION ALL
SELECT trigger_name, 'TRIGGER' FROM information_schema.triggers
WHERE trigger_schema = DATABASE() ORDER BY object_type, program;

SELECT DATABASE() AS active_schema,
       (SELECT COUNT(*) FROM information_schema.tables
         WHERE table_schema = DATABASE() AND table_type = 'BASE TABLE') AS tables_created,
       (SELECT COUNT(*) FROM information_schema.referential_constraints
         WHERE constraint_schema = DATABASE()) AS foreign_keys,
       (SELECT COUNT(*) FROM information_schema.routines
         WHERE routine_schema = DATABASE()) AS routines,
       (SELECT COUNT(*) FROM information_schema.triggers
         WHERE trigger_schema = DATABASE()) AS triggers,
       fn_unallocated_pieces(407) AS remaining_407,
       fn_returnable_pieces(410,504) AS returnable_410;
