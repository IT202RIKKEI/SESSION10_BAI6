-- Xóa bảng cũ nếu đã tồn tại (để tránh lỗi khi chạy lại code nhiều lần)
DROP TABLE IF EXISTS Vitals_Logs;
DROP TABLE IF EXISTS Patients;

-- 1. Tạo bảng Patients (Bệnh nhân)
CREATE TABLE Patients (
    Patient_ID VARCHAR(5) PRIMARY KEY, -- Chuỗi 5 ký tự (VD: BN001), Khóa chính
    Full_Name VARCHAR(100) NOT NULL,   -- Không được để trống
    Admission_Time DATETIME DEFAULT CURRENT_TIMESTAMP -- Mặc định là giờ hiện tại
);

-- 2. Tạo bảng Vitals_Logs (Nhật ký sinh hiệu)
CREATE TABLE Vitals_Logs (
    Log_ID INT AUTO_INCREMENT PRIMARY KEY, -- Số nguyên tự tăng, Khóa chính
    Patient_ID VARCHAR(5),                 -- Khóa ngoại
    Heart_Rate INT,                        -- Nhịp tim
    Blood_Pressure VARCHAR(20),            -- Huyết áp (VD: "120/80")
    Record_Time DATETIME DEFAULT CURRENT_TIMESTAMP, -- Mặc định là giờ hiện tại
    
    -- Ràng buộc Khóa ngoại (Liên kết với bảng Patients)
    CONSTRAINT FK_Patient_Log FOREIGN KEY (Patient_ID) REFERENCES Patients(Patient_ID),
    
    -- Ràng buộc CHECK (Nhịp tim phải lớn hơn 0)
    CONSTRAINT CK_Heart_Rate CHECK (Heart_Rate > 0)
);

-- ==========================================
-- CHÈN DỮ LIỆU MẪU ĐỂ TEST 
-- ==========================================

-- Chèn 3 bệnh nhân (Bệnh nhân số 3 không truyền ngày giờ để test tính năng tự động lấy giờ hiện tại)
INSERT INTO Patients (Patient_ID, Full_Name, Admission_Time) VALUES 
('BN001', 'Nguyen Van A', '2026-05-12 08:00:00'),
('BN002', 'Le Thi B', '2026-05-12 09:30:00'),
('BN003', 'Tran Van C', DEFAULT); 

-- Chèn các bản ghi sinh hiệu (Log)
INSERT INTO Vitals_Logs (Patient_ID, Heart_Rate, Blood_Pressure, Record_Time) VALUES 
('BN001', 80, '120/80', '2026-05-12 08:30:00'),
('BN001', 85, '125/82', '2026-05-12 12:00:00'),
('BN002', 90, '130/85', '2026-05-12 10:00:00'),
('BN003', 75, '110/70', DEFAULT),
('BN003', NULL, '110/70', '2026-05-12 10:00:00');


-- INSERT INTO Vitals_Logs (Patient_ID, Heart_Rate, Blood_Pressure) VALUES ('BN001', -10, '120/80');

-- Thao tác 2: Tối ưu hóa truy vấn 
CREATE INDEX IDX_Patient_ID_Record_Time ON Vitals_Logs(Patient_ID,Record_Time);

CREATE OR REPLACE VIEW ER_Dashboard_View AS
SELECT p.Patient_ID,
p.Full_Name, 
p.Admission_Time, 
vl.Blood_Pressure, 
vl.Record_Time,
-- NẾU TIM NULL THÌ 'Pending', CAST ĐỂ ÉP KIỂU
IFNULL(CAST(vl.Heart_Rate AS CHAR), 'Pending') AS Heart_Rate,
CASE
	WHEN vl.Heart_Rate BETWEEN 50 AND 120 THEN 'CRITICAL'
    ELSE 'STABLE'
END Urgency_Level
FROM Patients p
LEFT JOIN Vitals_Logs vl ON p.Patient_ID = vl.Patient_ID
ORDER BY Record_Time DESC;

SELECT * FROM ER_Dashboard_View;


-- Thao tác 4: Kiểm tra tính bảo mật 
-- Hãy thử viết một lệnh UPDATE hoặc INSERT trực tiếp vào ER_Dashboard_View để xem hệ thống có ngăn chặn hành vi thay đổi dữ liệu trên màn hình Dashboard hay không.
UPDATE ER_Dashboard_View
SET Heart_Rate = 10
WHERE Patient_ID = 'BN003' AND Blood_Pressure = '110/70';


--  Error Code: 1288. The target table ER_Dashboard_View of the UPDATE is not updatable	0.000 sec
-- GIẢI THÍCH BẢNG VIEW ĐƯỢC TẠO RA TỪ DỮ LIỆU GỐC, NẾU CÓ NHỮNG ĐẶC ĐIỂM SAU ĐÂY THÌ CHỈ ĐỂ ĐỌC VÀ KO THỂ SỬA: SELECT *, CÁC HÀM TỔNG HỢP, IFNULL, CONCAT, + - NGÀY THÁNG VÀ JOIN TABLE