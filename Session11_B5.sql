DELIMITER //

CREATE PROCEDURE sp_FindAvailableBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN
    SET p_bed_id = (
        SELECT bed_id 
        FROM beds 
        WHERE dept_id = p_dept_id AND status = 'Available' 
        LIMIT 1 
        FOR UPDATE
    );
END //

CREATE PROCEDURE sp_TransferPatient(
    IN p_patient_id INT,
    IN p_dest_dept_id INT,
    OUT p_new_bed_id INT,
    OUT p_status_message VARCHAR(255)
)
BEGIN
    DECLARE v_current_bed_id INT;
    DECLARE v_patient_status VARCHAR(50);
    DECLARE v_dept_name VARCHAR(100);
    DECLARE v_target_bed_id INT;

    START TRANSACTION;

    SELECT name INTO v_dept_name FROM departments WHERE dept_id = p_dest_dept_id;
    
    IF v_dept_name IS NULL THEN
        SET p_status_message = 'Error: Target Department does not exist.';
        ROLLBACK;
    ELSE
        SELECT current_bed_id, status INTO v_current_bed_id, v_patient_status 
        FROM patients WHERE patient_id = p_patient_id;

        IF v_patient_status = 'Completed' THEN
            SET p_status_message = 'Error: Patient already discharged.';
            ROLLBACK;
        ELSE
            CALL sp_FindAvailableBed(p_dest_dept_id, v_target_bed_id);

            IF v_target_bed_id IS NULL THEN
                SET p_status_message = CONCAT('Refused: Department ', v_dept_name, ' is full.');
                ROLLBACK;
            ELSE
                UPDATE beds SET status = 'Occupied' WHERE bed_id = v_target_bed_id;
                UPDATE patients SET current_bed_id = v_target_bed_id WHERE patient_id = p_patient_id;
                UPDATE beds SET status = 'Available' WHERE bed_id = v_current_bed_id;

                SET p_new_bed_id = v_target_bed_id;
                SET p_status_message = 'Success: Patient transferred successfully.';
                COMMIT;
            END IF;
        END IF;
    END IF;
END //

DELIMITER ;