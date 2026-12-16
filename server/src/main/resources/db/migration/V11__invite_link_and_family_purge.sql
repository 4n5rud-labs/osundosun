-- 1. 초대를 6자리 숫자에서 링크로 바꾼다(JMK 결정 2026-11-04).
--    링크에는 추측할 수 없는 토큰(16바이트 난수, base64url 22자)이 들어가므로 시도 횟수 제한이 필요 없다.
--    아직 살아 있는 숫자는 모두 무효로 한다(앱도 숫자 입력 화면을 없앤다).
UPDATE family_invite SET revoked_at = now() WHERE revoked_at IS NULL;
ALTER TABLE family_invite DROP CONSTRAINT ck_family_invite_code;
DROP INDEX uk_family_invite_active_code;
ALTER TABLE family_invite RENAME COLUMN code TO token;
ALTER TABLE family_invite ALTER COLUMN token TYPE VARCHAR(43);
-- 예전 숫자 줄(모두 무효)은 그대로 두고, 살아 있는 줄은 토큰 모양만 받는다.
ALTER TABLE family_invite
    ADD CONSTRAINT ck_family_invite_token CHECK (revoked_at IS NOT NULL OR token ~ '^[A-Za-z0-9_-]{22}$');
CREATE UNIQUE INDEX uk_family_invite_active_token ON family_invite (token) WHERE revoked_at IS NULL;

-- 2. 빈 가족(마지막 사람이 나간 가족)은 30일 뒤 완전히 지운다(JMK 결정 2026-11-04).
--    family 줄 하나를 지우면 가족에 딸린 줄이 같이 지워지도록, family와 family_member를 가리키는 외래 키만 ON DELETE CASCADE로 바꾼다.
--    그 아래 표(사진의 하트, 투표의 선택지 등)는 이미 부모 쪽으로 CASCADE다.
--    일부러 바꾸지 않는 키: photo.media_id(파일), family_member.invite_id(초대). 이 둘을 CASCADE로 하면 파일이나 초대 줄 하나를
--    지울 때 사진이나 구성원이 몰래 같이 지워진다. NO ACTION은 문장이 끝날 때 확인하므로 family를 지우는 한 문장 안에서는 함께 지워져 문제없다.
DO $$
DECLARE
    fk RECORD;
BEGIN
    FOR fk IN
        SELECT c.conname, c.conrelid::regclass AS child, pg_get_constraintdef(c.oid) AS def
          FROM pg_constraint c
         WHERE c.contype = 'f'
           AND c.confrelid IN ('family'::regclass, 'family_member'::regclass)
           AND c.confdeltype = 'a'
    LOOP
        EXECUTE format('ALTER TABLE %s DROP CONSTRAINT %I', fk.child, fk.conname);
        EXECUTE format('ALTER TABLE %s ADD CONSTRAINT %I %s ON DELETE CASCADE', fk.child, fk.conname, fk.def);
    END LOOP;
END
$$;

-- 지운 지 30일 지난 가족을 찾는 정리 작업용.
CREATE INDEX idx_family_deleted_at ON family (deleted_at) WHERE deleted_at IS NOT NULL;
