-- Update the handle_new_user function to use the role from user metadata
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public 
AS $$
DECLARE
  user_role public.app_role;
BEGIN
  -- Get the role from user metadata, default to 'player' if not provided
  user_role := COALESCE(
    (new.raw_user_meta_data->>'role')::public.app_role,
    'player'::public.app_role
  );

  -- Insert into profiles
  INSERT INTO public.profiles (id, full_name, username)
  VALUES (
    new.id,
    new.raw_user_meta_data->>'full_name',
    new.raw_user_meta_data->>'username'
  );
  
  -- Insert into user_roles with the selected role
  INSERT INTO public.user_roles (user_id, role)
  VALUES (new.id, user_role);
  
  RETURN new;
END;
$$;