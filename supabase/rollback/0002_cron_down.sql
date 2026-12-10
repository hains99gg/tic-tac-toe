select cron.unschedule('ttt-cleanup-stale-rooms');
select cron.unschedule('ttt-purge-cron-history');
drop function if exists public.cleanup_stale_rooms();
