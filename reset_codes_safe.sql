-- 1. Tạm thời xóa toàn bộ mã cũ để tránh lỗi trùng lặp (Duplicate Key)
UPDATE public.orders SET code = NULL;

-- 2. Đánh số lại toàn bộ mã hóa đơn theo thứ tự thời gian tạo
UPDATE public.orders
SET code = 'HD' || LPAD(t.rn::text, 4, '0')
FROM (
  SELECT id, ROW_NUMBER() OVER (ORDER BY created_at ASC) as rn
  FROM public.orders
) t
WHERE public.orders.id = t.id;
