-- Owner request: a community has its own picture and banner, shown in the right half of the header
-- of its groups. Private "community-photos" bucket: <community id>/photo.jpg and banner.jpg.
-- Members of the community read, its admins write.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('community-photos', 'community-photos', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "community-photos: members read"
  on storage.objects for select to authenticated
  using (bucket_id = 'community-photos'
         and private.me_in_community(private.uuid_or_null((storage.foldername(name))[1])));

create policy "community-photos: admin uploads"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'community-photos'
              and private.me_community_admin(private.uuid_or_null((storage.foldername(name))[1])));

create policy "community-photos: admin replaces"
  on storage.objects for update to authenticated
  using (bucket_id = 'community-photos'
         and private.me_community_admin(private.uuid_or_null((storage.foldername(name))[1])))
  with check (bucket_id = 'community-photos'
              and private.me_community_admin(private.uuid_or_null((storage.foldername(name))[1])));

create policy "community-photos: admin deletes"
  on storage.objects for delete to authenticated
  using (bucket_id = 'community-photos'
         and private.me_community_admin(private.uuid_or_null((storage.foldername(name))[1])));
