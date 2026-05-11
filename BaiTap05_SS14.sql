USE session14_bt;
DELIMITER $$
CREATE PROCEDURE FindAvailableBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN
    SELECT bed_id
    INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id
      AND patient_id IS NULL
    LIMIT 1;
END $$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE AdmitPatient(
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_appointment_date DATETIME,
    IN p_dept_id INT
)
BEGIN
    DECLARE v_bed_id INT;
    DECLARE v_check INT;

    START TRANSACTION;

    -- Kiểm tra bệnh nhân đang nội trú
    SELECT COUNT(*)
    INTO v_check
    FROM Beds
    WHERE patient_id = p_patient_id;

    IF v_check > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Tu choi: Benh nhan dang luu tru';
    END IF;

    -- Kiểm tra khoa tồn tại
    SELECT COUNT(*)
    INTO v_check
    FROM Departments
    WHERE dept_id = p_dept_id;

    IF v_check = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Tu choi: Khoa khong ton tai';
    END IF;

    -- Gọi procedure phụ tìm giường
    CALL FindAvailableBed(p_dept_id, v_bed_id);

    IF v_bed_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Tu choi: Khoa hien da het giuong';
    END IF;

    -- Tạo lịch khám
    INSERT INTO Appointments(
        appointment_id,
        patient_id,
        doctor_id,
        appointment_date,
        status
    )
    VALUES(
        (SELECT IFNULL(MAX(appointment_id),100)+1 FROM Appointments),
        p_patient_id,
        p_doctor_id,
        p_appointment_date,
        'Pending'
    );

    -- Gán giường
    UPDATE Beds
    SET patient_id = p_patient_id
    WHERE bed_id = v_bed_id;

    COMMIT;

END $$

DELIMITER ;

-- thành công
CALL AdmitPatient(3, 101, '2026-06-15 09:00:00', 2);
-- het giường
CALL AdmitPatient(3, 102, '2026-06-15 10:00:00', 3);
-- dang nội trú
CALL AdmitPatient(1, 101, '2026-06-15 11:00:00', 2);
-- không có khoa
CALL AdmitPatient(3, 101, '2026-06-15 12:00:00', 99);


SELECT * FROM Beds;
SELECT * FROM Appointments;