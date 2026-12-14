-- Voice notes in the chat.
--
-- The note is a short recording, stored the way this app already stores a
-- product photo: base64 in the row itself, as a data URI. That keeps one read
-- for a conversation (the messages are already streamed to both apps) and
-- needs no bucket, no storage policy and no signed URL, which a bucket would
-- have needed for every play.
--
-- A message is a voice note when this column is not null; msg stays empty.
-- Ten seconds of speech is about 15 KB of base64, so a conversation stays
-- small.
alter table public.messages
  add column if not exists audio text;

comment on column public.messages.audio is
  'A voice note as a base64 data URI (data:audio/...;base64,...). Null on a text message.';
