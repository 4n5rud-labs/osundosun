-- 가족 하나. 한 사용자가 여러 가족(본가, 처가)에 속할 수 있다.
CREATE TABLE family
(
    id         UUID PRIMARY KEY,
    name       VARCHAR(20) NOT NULL,
    timezone   VARCHAR(40) NOT NULL,
    created_by UUID        NOT NULL REFERENCES app_user (id),
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    deleted_at TIMESTAMPTZ
);

-- 사용자와 가족의 연결. 나갔다가 다시 들어오면 같은 줄을 되살린다.
CREATE TABLE family_member
(
    id         UUID PRIMARY KEY,
    family_id  UUID        NOT NULL REFERENCES family (id),
    user_id    UUID        NOT NULL REFERENCES app_user (id),
    role       VARCHAR(10) NOT NULL,
    joined_at  TIMESTAMPTZ NOT NULL,
    left_at    TIMESTAMPTZ,
    removed_by UUID REFERENCES app_user (id),
    CONSTRAINT ck_family_member_role CHECK (role IN ('OWNER', 'MEMBER')),
    CONSTRAINT uk_family_member_family_user UNIQUE (family_id, user_id)
);

-- 내 가족 목록
CREATE INDEX idx_family_member_active_user ON family_member (user_id) WHERE left_at IS NULL;
-- 가족마다 지금 OWNER는 한 명뿐이다.
CREATE UNIQUE INDEX uk_family_member_active_owner
    ON family_member (family_id)
    WHERE role = 'OWNER' AND left_at IS NULL;

-- 보는 사람마다 다른 호칭. 두 사람 모두 그 가족 구성원이어야 해서 family_member에 복합 FK를 건다.
CREATE TABLE member_nickname
(
    id         UUID PRIMARY KEY,
    family_id  UUID        NOT NULL,
    viewer_id  UUID        NOT NULL,
    target_id  UUID        NOT NULL,
    nickname   VARCHAR(10) NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT fk_member_nickname_viewer FOREIGN KEY (family_id, viewer_id)
        REFERENCES family_member (family_id, user_id),
    CONSTRAINT fk_member_nickname_target FOREIGN KEY (family_id, target_id)
        REFERENCES family_member (family_id, user_id),
    CONSTRAINT ck_member_nickname_not_self CHECK (viewer_id <> target_id),
    CONSTRAINT uk_member_nickname UNIQUE (family_id, viewer_id, target_id)
);

-- 초대 숫자. 유효시간 안에는 여러 사람이 쓸 수 있고, 새 숫자를 받으면 이전 숫자는 revoked_at이 찬다.
CREATE TABLE family_invite
(
    id         UUID PRIMARY KEY,
    family_id  UUID        NOT NULL REFERENCES family (id),
    created_by UUID        NOT NULL REFERENCES app_user (id),
    code       VARCHAR(6)  NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    revoked_at TIMESTAMPTZ,
    CONSTRAINT ck_family_invite_code CHECK (code ~ '^[0-9]{6}$')
);

-- 살아 있는 숫자는 서로 겹치지 않는다. 만료된 숫자는 새로 발급할 때 revoke해서 자리를 비운다.
CREATE UNIQUE INDEX uk_family_invite_active_code ON family_invite (code) WHERE revoked_at IS NULL;
CREATE INDEX idx_family_invite_family ON family_invite (family_id) WHERE revoked_at IS NULL;
