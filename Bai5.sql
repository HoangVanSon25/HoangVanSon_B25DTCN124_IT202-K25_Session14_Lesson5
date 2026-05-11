CREATE TABLE Beds (
    bed_id INT PRIMARY KEY,
    dept_id INT NOT NULL,
    patient_id INT DEFAULT NULL, -- NULL nghĩa là giường trống
    FOREIGN KEY (dept_id) REFERENCES Departments(dept_id),
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);
CREATE TABLE Patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) UNIQUE NOT NULL,
    date_of_birth DATE
);
CREATE TABLE Employees (
    employee_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    position VARCHAR(50) NOT NULL,
    salary DECIMAL(18,2) NOT NULL
);
CREATE TABLE Departments (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL
);

CREATE TABLE Appointments (
    appointment_id INT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    appointment_date DATETIME NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending', -- 'Pending', 'Completed', 'Cancelled'
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES Employees(employee_id)
);
drop procedure sp_search_bed
delimiter //
create procedure sp_search_bed(
    in p_dept_id int,
    out p_bed_id int
)
begin
    set p_bed_id = null;
    select bed_id into p_bed_id 
    from beds 
    where dept_id = p_dept_id and patient_id is null 
    limit 1 for update;
end //

create procedure Master(
    in p_patient_id int,
    in p_doctor_id int,
    in p_app_date datetime,
    in p_dept_id int,
    out p_message varchar(255)
)
begin
    declare v_found_bed_id int default null;
    declare v_is_staying int default 0;

    start transaction;

    select count(*) into v_is_staying from beds where patient_id = p_patient_id;

    if v_is_staying > 0 then
        set p_message = 'từ chối: bệnh nhân đang lưu trú';
        rollback;
    else
        call sp_search_bed(p_dept_id, v_found_bed_id);

        if v_found_bed_id is null then
            set p_message = 'từ chối: khoa hiện đã hết giường';
            rollback;
        else
            insert into appointments (patient_id, doctor_id, appointment_date, status)
            values (p_patient_id, p_doctor_id, p_app_date, 'completed');

            update beds set patient_id = p_patient_id where bed_id = v_found_bed_id;

            commit;
            set p_message = concat('thành công: nhập viện tại giường ', v_found_bed_id);
        end if;
    end if;
end //
delimiter ;


-- nhập viện thành công
set @msg1 = '';
call Master(1, 1, now(), 10, @msg1);
select @msg1 as result_1;

-- hết giường trống
set @msg2 = '';
call Master(2, 1, now(), 20, @msg2);
select @msg2 as result_2;

-- bệnh nhân đang nội trú 
set @msg3 = '';
call Master(1, 1, now(), 10, @msg3);
select @msg3 as result_3;

-- chuyển vào khoa không tồn tại 
set @msg4 = '';
call Master(3, 1, now(), 999, @msg4);
select @msg4 as result_4;