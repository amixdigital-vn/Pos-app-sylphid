-- Thêm cột points vào bảng customers (nếu chưa có)
ALTER TABLE public.customers ADD COLUMN IF NOT EXISTS points INTEGER DEFAULT 0;

-- Bắt buộc Supabase tải lại bộ nhớ đệm (schema cache) để nhận diện cột vừa thêm
NOTIFY pgrst, 'reload schema';
