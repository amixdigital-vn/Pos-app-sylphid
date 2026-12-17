-- 1. Xóa bỏ Trigger và Sequence cũ
DROP TRIGGER IF EXISTS trigger_set_order_code ON public.orders;
DROP TRIGGER IF EXISTS trigger_smart_order_code ON public.orders;
DROP FUNCTION IF EXISTS set_order_code();
DROP FUNCTION IF EXISTS trigger_smart_order_code();
DROP FUNCTION IF EXISTS get_next_available_order_code();
DROP SEQUENCE IF EXISTS order_code_seq;

-- 2. Đảm bảo cột code tồn tại
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS code TEXT UNIQUE;

-- 3. RESET và Đánh số lại toàn bộ các đơn hàng hiện có từ HD0001 theo thứ tự thời gian tạo
DO $$
DECLARE
  rec RECORD;
  counter INTEGER := 1;
BEGIN
  -- Tạm thời set null để xóa các mã cũ lộn xộn (Postgres cho phép nhiều giá trị NULL trong cột UNIQUE)
  UPDATE public.orders SET code = NULL;
  
  FOR rec IN SELECT id FROM public.orders ORDER BY created_at ASC
  LOOP
    UPDATE public.orders
    SET code = 'HD' || LPAD(counter::text, 4, '0')
    WHERE id = rec.id;
    counter := counter + 1;
  END LOOP;
END;
$$;

-- 4. Tạo hàm tìm mã nhỏ nhất bị trống (Gap-filling)
CREATE OR REPLACE FUNCTION get_next_available_order_code()
RETURNS TEXT AS $$
DECLARE
  next_num INTEGER;
BEGIN
  WITH numbers AS (
    SELECT 0 AS num
    UNION ALL
    SELECT CAST(SUBSTRING(code FROM 3) AS INTEGER) AS num
    FROM public.orders
    WHERE code LIKE 'HD%' AND code ~ '^HD[0-9]+$'
  )
  SELECT MIN(n1.num + 1) INTO next_num
  FROM numbers n1
  LEFT JOIN numbers n2 ON n1.num + 1 = n2.num
  WHERE n2.num IS NULL;

  RETURN 'HD' || LPAD(next_num::text, 4, '0');
END;
$$ LANGUAGE plpgsql;

-- 5. Tạo Trigger để tự động gán mã thông minh khi tạo đơn mới
CREATE OR REPLACE FUNCTION trigger_smart_order_code()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.code IS NULL THEN
    -- Lấy khóa (lock) để đảm bảo không bị trùng mã nếu có 2 người tạo đơn cùng 1 phần nghìn giây
    PERFORM pg_advisory_xact_lock(hashtext('order_code_generation'));
    NEW.code := get_next_available_order_code();
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 6. Gắn Trigger vào bảng orders
CREATE TRIGGER trigger_smart_order_code
BEFORE INSERT ON public.orders
FOR EACH ROW
EXECUTE FUNCTION trigger_smart_order_code();

-- 7. Reload schema
NOTIFY pgrst, 'reload schema';
