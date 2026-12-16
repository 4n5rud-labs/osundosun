CREATE TABLE app_user
(
    id         UUID PRIMARY KEY,
    name       VARCHAR(50),
    status     VARCHAR(20) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_app_user_status CHECK (status IN ('ONBOARDING', 'ACTIVE', 'DISABLED'))
);

-- 소셜 계정(provider + subject) 하나가 사용자 하나에 연결된다. 이메일로 계정을 합치지 않는다.
CREATE TABLE user_identity
(
    id            UUID PRIMARY KEY,
    user_id       UUID         NOT NULL REFERENCES app_user (id),
    provider      VARCHAR(20)  NOT NULL,
    subject       VARCHAR(255) NOT NULL,
    email         VARCHAR(320),
    created_at    TIMESTAMPTZ  NOT NULL,
    last_login_at TIMESTAMPTZ  NOT NULL,
    CONSTRAINT ck_user_identity_provider CHECK (provider IN ('GOOGLE', 'KAKAO', 'APPLE')),
    CONSTRAINT uk_user_identity_provider_subject UNIQUE (provider, subject)
);

CREATE INDEX idx_user_identity_user_id ON user_identity (user_id);

CREATE TABLE auth_session
(
    id            UUID PRIMARY KEY,
    user_id       UUID         NOT NULL REFERENCES app_user (id),
    device_id     VARCHAR(100) NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL,
    last_used_at  TIMESTAMPTZ  NOT NULL,
    revoked_at    TIMESTAMPTZ,
    revoke_reason VARCHAR(30)
);

-- 사용자 + 기기마다 살아 있는 세션은 하나뿐이다.
CREATE UNIQUE INDEX uk_auth_session_active_device
    ON auth_session (user_id, device_id)
    WHERE revoked_at IS NULL;

-- token_hash: 리프레시 토큰 원문의 SHA-256. 원문은 저장하지 않는다.
CREATE TABLE refresh_token
(
    id          UUID PRIMARY KEY,
    session_id  UUID        NOT NULL REFERENCES auth_session (id),
    token_hash  BYTEA       NOT NULL,
    issued_at   TIMESTAMPTZ NOT NULL,
    expires_at  TIMESTAMPTZ NOT NULL,
    rotated_at  TIMESTAMPTZ,
    replaced_by UUID REFERENCES refresh_token (id) ON DELETE SET NULL,
    CONSTRAINT uk_refresh_token_token_hash UNIQUE (token_hash)
);

CREATE INDEX idx_refresh_token_session_id ON refresh_token (session_id);
CREATE INDEX idx_refresh_token_expires_at ON refresh_token (expires_at);
