-- Update trigger to handle more GitHub metadata fields for full_name
CREATE OR REPLACE FUNCTION public.handle_new_user() 
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, avatar_url, location)
  VALUES (
    new.id, 
    COALESCE(
      new.raw_user_meta_data->>'full_name', 
      new.raw_user_meta_data->>'name', 
      new.raw_user_meta_data->>'user_name', 
      new.raw_user_meta_data->>'preferred_username',
      'User'
    ), 
    new.raw_user_meta_data->>'avatar_url',
    COALESCE(new.raw_user_meta_data->>'location', 'San Francisco, CA')
  )
  ON CONFLICT (id) DO UPDATE SET
    full_name = EXCLUDED.full_name,
    avatar_url = EXCLUDED.avatar_url,
    location = COALESCE(EXCLUDED.location, profiles.location);
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Update existing profiles that might have 'User' or NULL full_name
UPDATE public.profiles p
SET 
  full_name = COALESCE(
    u.raw_user_meta_data->>'full_name', 
    u.raw_user_meta_data->>'name', 
    u.raw_user_meta_data->>'user_name', 
    u.raw_user_meta_data->>'preferred_username',
    'User'
  )
FROM auth.users u
WHERE p.id = u.id 
AND (p.full_name IS NULL OR p.full_name = 'User');
