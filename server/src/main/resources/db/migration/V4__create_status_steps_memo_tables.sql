-- 지금 내 상태. 사람마다 한 줄이고, 내가 속한 모든 가족에게 같이 보인다.
-- 묶음(지금 하는 일, 기분, 연락)마다 하나씩만 고를 수 있어서 열을 셋으로 나눴다.
CREATE TABLE current_status
(
    user_id    UUID PRIMARY KEY REFERENCES app_user (id),
    activity   VARCHAR(20),
    mood       VARCHAR(20),
    contact    VARCHAR(20),
    note       VARCHAR(40),
    duration   VARCHAR(15) NOT NULL,
    expires_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_current_status_duration CHECK (duration IN ('ONE_HOUR', 'TODAY', 'UNTIL_CHANGED'))
);

-- 상태에 보낸 하트와 빠른 답장. 알림 도메인이 이 줄을 보고 받는 사람에게 알린다.
CREATE TABLE status_reaction
(
    id           UUID PRIMARY KEY,
    family_id    UUID        NOT NULL REFERENCES family (id),
    from_user_id UUID        NOT NULL REFERENCES app_user (id),
    to_user_id   UUID        NOT NULL REFERENCES app_user (id),
    kind         VARCHAR(10) NOT NULL,
    body         VARCHAR(40),
    created_at   TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_status_reaction_kind CHECK (kind IN ('HEART', 'REPLY')),
    CONSTRAINT ck_status_reaction_body CHECK ((kind = 'REPLY') = (body IS NOT NULL))
);

CREATE INDEX idx_status_reaction_to ON status_reaction (to_user_id, created_at DESC);

-- 한 사람의 하루 걸음 수. 가족이 아니라 사람에 붙는다. 날짜는 앱이 보낸 그 사람의 날짜다.
CREATE TABLE step_daily
(
    id         UUID PRIMARY KEY,
    user_id    UUID        NOT NULL REFERENCES app_user (id),
    day        DATE        NOT NULL,
    steps      INTEGER     NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_step_daily_steps CHECK (steps BETWEEN 0 AND 200000),
    CONSTRAINT uk_step_daily UNIQUE (user_id, day)
);

-- 가족 하루 목표. 줄이 없으면 기본값(40,000)을 쓴다.
CREATE TABLE family_step_goal
(
    family_id  UUID PRIMARY KEY REFERENCES family (id),
    goal       INTEGER     NOT NULL,
    updated_by UUID        NOT NULL REFERENCES app_user (id),
    updated_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_family_step_goal CHECK (goal BETWEEN 1000 AND 1000000)
);

-- 가족마다 내 걸음을 나눌지와 걸음 알림. 줄이 없으면 나누기 켬, 목표 알림 켬, 저녁 요약 끔이다.
CREATE TABLE step_preference
(
    id              UUID PRIMARY KEY,
    family_id       UUID    NOT NULL,
    user_id         UUID    NOT NULL,
    share_steps     BOOLEAN NOT NULL,
    notify_goal     BOOLEAN NOT NULL,
    evening_summary BOOLEAN NOT NULL,
    CONSTRAINT fk_step_preference_member FOREIGN KEY (family_id, user_id)
        REFERENCES family_member (family_id, user_id),
    CONSTRAINT uk_step_preference UNIQUE (family_id, user_id)
);

-- 가족 메모. 본문은 AES-GCM으로 암호화해서 넣는다. 자물쇠(locked)는 앱이 지문을 묻게 하는 표시일 뿐이다.
CREATE TABLE memo
(
    id             UUID PRIMARY KEY,
    family_id      UUID        NOT NULL REFERENCES family (id),
    category       VARCHAR(10) NOT NULL,
    title          VARCHAR(30) NOT NULL,
    content_cipher BYTEA       NOT NULL,
    locked         BOOLEAN     NOT NULL,
    created_by     UUID        NOT NULL REFERENCES app_user (id),
    updated_by     UUID        NOT NULL REFERENCES app_user (id),
    created_at     TIMESTAMPTZ NOT NULL,
    updated_at     TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_memo_category CHECK (category IN ('HOME', 'HEALTH', 'MONEY', 'CONTACT'))
);

CREATE INDEX idx_memo_family ON memo (family_id, updated_at DESC);

-- 볼 사람. 한 줄도 없으면 가족 모두가 본다.
CREATE TABLE memo_audience
(
    id      UUID PRIMARY KEY,
    memo_id UUID NOT NULL REFERENCES memo (id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES app_user (id),
    CONSTRAINT uk_memo_audience UNIQUE (memo_id, user_id)
);
