ALTER TABLE public.site_settings
ADD COLUMN IF NOT EXISTS support_payment_url text NOT NULL DEFAULT '';
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'site_settings_support_payment_url_check'
      AND conrelid = 'public.site_settings'::regclass
  ) THEN
    ALTER TABLE public.site_settings
    ADD CONSTRAINT site_settings_support_payment_url_check
    CHECK (char_length(support_payment_url) <= 500 AND (support_payment_url = '' OR support_payment_url ~ '^https://[^[:space:]]+$'));
  END IF;
END;
$$;
