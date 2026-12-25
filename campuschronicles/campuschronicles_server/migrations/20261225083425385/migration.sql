BEGIN;

--
-- Preserve existing places and mark them approved.
--
ALTER TABLE "place"
    ADD COLUMN "status" text NOT NULL DEFAULT 'approved';
UPDATE "place" SET "status" = 'approved';
ALTER TABLE "place" ALTER COLUMN "status" DROP DEFAULT;


--
-- MIGRATION VERSION FOR campuschronicles
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('campuschronicles', '20261225083425385', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261225083425385', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_idp
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_idp', '20261125164232178', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261125164232178', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod_auth_core
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod_auth_core', '20261016112140362', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112140362', "timestamp" = now();


COMMIT;
