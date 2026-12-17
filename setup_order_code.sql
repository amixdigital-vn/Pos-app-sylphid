-- 1. Thêm cột 'code' vào bảng orders
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS code TEXT UNIQUE;

-- 2. Tạo Sequence nếu chưa có
CREATE SEQUENCE IF NOT EXISTS order_code_seq START 1;

-- 3. Cập nhật các đơn hàng hiện tại chưa có code
DO $$
DECLARE
  rec RECORD;
BEGIN
  FOR rec IN SELECT id FROM public.orders WHERE code IS NULL ORDER BY created_at ASC
  LOOP
    UPDATE public.orders
    SET code = 'HD' || LPAD(nextval('order_code_seq')::text, 3, '0')
    WHERE id = rec.id;
  END LOOP;
END;
$$;

-- 4. Tạo Hàm Trigger để tự động gán HD001, HD002... khi tạo đơn mới
CREATE OR REPLACE FUNCTION set_order_code()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.code IS NULL THEN
    NEW.code := 'HD' || LPAD(nextval('order_code_seq')::text, 3, '0');
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 5. Gắn Trigger vào bảng orders
DROP TRIGGER IF EXISTS trigger_set_order_code ON public.orders;
CREATE TRIGGER trigger_set_order_code
BEFORE INSERT ON public.orders
FOR EACH ROW
EXECUTE FUNCTION set_order_code();

-- 6. Reload schema
NOTIFY pgrst, 'reload schema';
