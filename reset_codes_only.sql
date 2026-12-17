-- Chạy câu lệnh này để Reset toàn bộ mã hóa đơn về HD0001 theo thứ tự thời gian tạo
UPDATE public.orders
SET code = 'HD' || LPAD(t.rn::text, 4, '0')
FROM (
  SELECT id, ROW_NUMBER() OVER (ORDER BY created_at ASC) as rn
  FROM public.orders
) t
WHERE public.orders.id = t.id;
