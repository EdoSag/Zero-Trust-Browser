-- Hands a file of site names (one a line, on standard input) to the
-- database's backup of the safety list. Run by tool/safety_list_db.sh:
--
--   psql ... -v seed=false -v kind=phishing -v source=phishing.database \
--            -v force=false -f tool/safety_list_db.sql < NAMES
--
-- One transaction, so it also works through a pooler that hands the
-- connection back after each transaction.
\set ON_ERROR_STOP 1
begin;
create temp table zt_safety_stage (host text) on commit drop;
\copy zt_safety_stage from pstdin
\if :seed
select public.zt_safety_seed(:'kind', :'source', array(select host from zt_safety_stage));
\else
select public.zt_safety_record(:'kind', :'source',
                               array(select host from zt_safety_stage), :'force'::boolean);
\endif
commit;
