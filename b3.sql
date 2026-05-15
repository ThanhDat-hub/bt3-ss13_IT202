-- Phần A: Phân tích & Giải pháp

-- 1. Tạo bảng lưu lịch sử thay đổi giá thuốc
CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT,
    old_price DECIMAL(18,2),
    new_price DECIMAL(18,2),
    change_type VARCHAR(20),
    difference_amount DECIMAL(18,2),
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 2. Giải thích
-- OLD.price là giá cũ trước khi cập nhật.
-- NEW.price là giá mới sau khi cập nhật.
-- Nếu NEW.price > OLD.price thì lưu trạng thái 'TANG GIA'.
-- Nếu NEW.price < OLD.price thì lưu trạng thái 'GIAM GIA'.
-- Nếu giá không thay đổi thì không tạo log.
-- Nếu NEW.price <= 0 thì chặn cập nhật và báo lỗi.

-- Phần B: Triển khai

-- 1. Xóa Trigger cũ nếu tồn tại
DROP TRIGGER IF EXISTS trg_log_medicine_price_changes;

-- 2. Tạo Trigger mới
DELIMITER //

CREATE TRIGGER trg_log_medicine_price_changes
BEFORE UPDATE
ON Medicines
FOR EACH ROW
BEGIN

    IF NEW.price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Gia thuoc moi khong hop le';
    END IF;

    IF NEW.price > OLD.price THEN

        INSERT INTO Price_Changes_Log(
            medicine_id,
            old_price,
            new_price,
            change_type,
            difference_amount
        )
        VALUES(
            OLD.medicine_id,
            OLD.price,
            NEW.price,
            'TANG GIA',
            NEW.price - OLD.price
        );

    ELSEIF NEW.price < OLD.price THEN

        INSERT INTO Price_Changes_Log(
            medicine_id,
            old_price,
            new_price,
            change_type,
            difference_amount
        )
        VALUES(
            OLD.medicine_id,
            OLD.price,
            NEW.price,
            'GIAM GIA',
            OLD.price - NEW.price
        );

    END IF;

END //

DELIMITER ;

-- Phần C: Kiểm thử

-- 1. Tăng giá hợp lệ
UPDATE Medicines
SET price = 20000
WHERE medicine_id = 1;

-- 2. Giảm giá hợp lệ
UPDATE Medicines
SET price = 12000
WHERE medicine_id = 1;

-- 3. Cập nhật tồn kho (không sinh log)
UPDATE Medicines
SET stock = 150
WHERE medicine_id = 1;

-- 4. Giá âm -> bị chặn
UPDATE Medicines
SET price = -5000
WHERE medicine_id = 1;

-- Xem lịch sử thay đổi giá
SELECT * FROM Price_Changes_Log;