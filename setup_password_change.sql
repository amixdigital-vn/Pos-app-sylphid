-- 1. Thêm cột last_password_change nếu chưa có
ALTER TABLE public.user_profiles 
ADD COLUMN IF NOT EXISTS last_password_change TIMESTAMP WITH TIME ZONE;

-- 2. Tạo hàm lấy ngày đổi mật khẩu (Bypass RLS)
CREATE OR REPLACE FUNCTION get_last_password_change(user_email text)
RETURNS timestamp with time zone
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    last_change timestamp with time zone;
BEGIN
    SELECT last_password_change INTO last_change
    FROM public.user_profiles
    WHERE email = user_email;
    
    RETURN last_change;
END;
$$;
