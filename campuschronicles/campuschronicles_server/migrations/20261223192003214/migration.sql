BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "place" (
    "id" bigserial PRIMARY KEY,
    "title" text NOT NULL,
    "story" text NOT NULL,
    "source" text NOT NULL,
    "latitude" double precision NOT NULL,
    "longitude" double precision NOT NULL,
    "radiusMeters" bigint NOT NULL,
    "photoPath" text,
    "audioPath" text,
    "createdAt" timestamp without time zone NOT NULL
);


--
-- MIGRATION VERSION FOR campuschronicles
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('campuschronicles', '20261223192003214', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261223192003214', "timestamp" = now();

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
