DELIMITER $$

CREATE PROCEDURE ProcessAdmission(
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_appointment_date DATETIME,
    IN p_department_id INT,
    OUT p_message VARCHAR(255)
)

BEGIN

    -- =================================================
    -- KHAI BÁO BIẾN
    -- =================================================

    DECLARE v_bed_id INT;
    DECLARE v_department_exists INT;
    DECLARE v_patient_in_bed INT;
    DECLARE v_new_appointment_id INT;

    -- =================================================
    -- HANDLER BẮT LỖI
    -- =================================================

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN

        ROLLBACK;

        SET p_message =
        'Lỗi hệ thống - Đã rollback dữ liệu';

    END;

    -- =================================================
    -- KIỂM TRA KHOA TỒN TẠI
    -- =================================================

    SELECT COUNT(*)
    INTO v_department_exists
    FROM Departments
    WHERE dept_id = p_department_id;

    IF v_department_exists = 0 THEN

        ROLLBACK;

        SET p_message =
        'Từ chối: Khoa không tồn tại';

    ELSE

        -- =============================================
        -- KIỂM TRA BỆNH NHÂN ĐANG NỘI TRÚ
        -- =============================================

        SELECT COUNT(*)
        INTO v_patient_in_bed
        FROM Beds
        WHERE patient_id = p_patient_id;

        IF v_patient_in_bed > 0 THEN

            ROLLBACK;

            SET p_message =
            'Từ chối: Bệnh nhân đang lưu trú';

        ELSE

            -- =========================================
            -- BẮT ĐẦU TRANSACTION
            -- =========================================

            START TRANSACTION;

            -- =========================================
            -- GỌI PROCEDURE PHỤ
            -- TÌM GIƯỜNG TRỐNG
            -- =========================================

            CALL FindAvailableBed(
                p_department_id,
                v_bed_id
            );

            -- =========================================
            -- KIỂM TRA HẾT GIƯỜNG
            -- =========================================

            IF v_bed_id IS NULL THEN

                ROLLBACK;

                SET p_message =
                'Từ chối: Khoa hiện đã hết giường';

            ELSE

                -- =====================================
                -- TẠO APPOINTMENT
                -- =====================================

                SELECT IFNULL(MAX(appointment_id), 0) + 1
                INTO v_new_appointment_id
                FROM Appointments;

                INSERT INTO Appointments(
                    appointment_id,
                    patient_id,
                    doctor_id,
                    appointment_date,
                    status
                )
                VALUES(
                    v_new_appointment_id,
                    p_patient_id,
                    p_doctor_id,
                    p_appointment_date,
                    'Pending'
                );

                -- =====================================
                -- GÁN GIƯỜNG
                -- =====================================

                UPDATE Beds
                SET patient_id = p_patient_id
                WHERE bed_id = v_bed_id;

                -- =====================================
                -- COMMIT
                -- =====================================

                COMMIT;

                SET p_message =
                'Nhập viện thành công';

            END IF;

        END IF;

    END IF;

END $$

DELIMITER ;
