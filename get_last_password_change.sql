-- Hàm này cho phép người dùng chưa đăng nhập (anon) kiểm tra thời gian thay đổi mật khẩu cuối cùng của một email
-- SECURITY DEFINER giúp hàm chạy với quyền của người tạo (bypass RLS)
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
