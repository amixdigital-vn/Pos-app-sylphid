-- 3. Tạo hàm cập nhật ngày đổi mật khẩu (Bypass RLS)
CREATE OR REPLACE FUNCTION update_last_password_change(user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    UPDATE public.user_profiles
    SET last_password_change = now()
    WHERE id = user_id;
END;
$$;
