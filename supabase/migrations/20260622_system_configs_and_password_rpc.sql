-- ============================================================
-- Migration: system_configs table + password change RPC functions
-- Created: 2026-06-22
-- ============================================================

-- ─── 1. SYSTEM CONFIGS TABLE ─────────────────────────────────
-- Lưu cấu hình hệ thống toàn cục (settings của app)
-- Row duy nhất: id = 'global'

CREATE TABLE IF NOT EXISTS public.system_configs (
    id TEXT PRIMARY KEY DEFAULT 'global',
    -- Business info
    business JSONB DEFAULT '{
        "name": "SYLPHID",
        "logo": "",
        "hotline": "0889.719.222",
        "email": "contact@sylphidvietnam.com",
        "website": "sylphidvietnam.com",
        "address": "127 Louis II, KĐT Louis, Đại Mỗ, Hà Nội",
        "taxId": ""
    }'::jsonb,
    -- Invoice settings
    invoice JSONB DEFAULT '{
        "paperSize": "A4",
        "showLogo": true,
        "footerText": "Cảm ơn quý khách đã mua hàng!",
        "returnPolicy": "Đổi trả miễn phí trong 7 ngày"
    }'::jsonb,
    -- Payment settings
    payment JSONB DEFAULT '{
        "allowCash": true,
        "allowTransfer": true,
        "bankName": "VIB - Ngân hàng Quốc Tế",
        "bankAccountName": "Le Ngoc Khanh",
        "bankAccountNumber": "943771531",
        "defaultTransferContent": "Thanh toan don hang"
    }'::jsonb,
    -- Inventory settings
    inventory JSONB DEFAULT '{
        "lowStockThreshold": 10,
        "autoDeductOnPaid": true,
        "autoRestockOnCancel": true
    }'::jsonb,
    -- UI settings
    ui JSONB DEFAULT '{
        "theme": "light",
        "primaryColor": "blue",
        "autoThemeTimes": { "lightStart": "06:00", "darkStart": "18:00" },
        "sidebar": {
            "backgroundColor": "#ffffff",
            "parentMenuColor": "#1e293b",
            "childMenuColor": "#64748b"
        },
        "navigation": []
    }'::jsonb,
    -- Trash settings
    trash JSONB DEFAULT '{"autoDeleteDays": 30}'::jsonb,
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Insert default row nếu chưa có
INSERT INTO public.system_configs (id) VALUES ('global')
ON CONFLICT (id) DO NOTHING;

-- RLS cho system_configs
ALTER TABLE public.system_configs ENABLE ROW LEVEL SECURITY;

-- Mọi người đọc được (SELECT)
DROP POLICY IF EXISTS "system_configs_read" ON public.system_configs;
CREATE POLICY "system_configs_read" ON public.system_configs
    FOR SELECT USING (true);

-- Authenticated users có thể sửa (security xử lý ở app level)
DROP POLICY IF EXISTS "system_configs_write" ON public.system_configs;
CREATE POLICY "system_configs_write" ON public.system_configs
    FOR ALL USING (auth.role() = 'authenticated');


-- ─── 2. RPC: get_last_password_change ─────────────────────────
-- Trả về thời điểm đổi mật khẩu gần nhất của user theo email
-- Dùng trong Login.tsx khi đăng nhập sai — thông báo "mật khẩu đổi X ngày trước"

CREATE OR REPLACE FUNCTION public.get_last_password_change(user_email TEXT)
RETURNS TIMESTAMP WITH TIME ZONE
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_last_change TIMESTAMP WITH TIME ZONE;
BEGIN
    SELECT last_password_change
    INTO v_last_change
    FROM public.user_profiles
    WHERE email = user_email
    LIMIT 1;

    RETURN v_last_change;
END;
$$;

-- Grant quyền execute cho anon (cần thiết vì login chưa có session)
GRANT EXECUTE ON FUNCTION public.get_last_password_change(TEXT) TO anon;
GRANT EXECUTE ON FUNCTION public.get_last_password_change(TEXT) TO authenticated;


-- ─── 3. RPC: update_last_password_change ─────────────────────
-- Cập nhật thời điểm đổi mật khẩu gần nhất của user
-- Gọi trong Login.tsx sau khi đổi mật khẩu thành công

CREATE OR REPLACE FUNCTION public.update_last_password_change(user_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    UPDATE public.user_profiles
    SET
        last_password_change = NOW(),
        updated_at = NOW()
    WHERE id = user_id;
END;
$$;

-- Grant quyền execute cho authenticated users
GRANT EXECUTE ON FUNCTION public.update_last_password_change(UUID) TO authenticated;


-- ─── 4. Reload schema cache ───────────────────────────────────
-- Buộc PostgREST reload schema để nhận diện table và functions mới
NOTIFY pgrst, 'reload schema';
