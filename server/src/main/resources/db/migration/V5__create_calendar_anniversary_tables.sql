-- 가족 일정. 반복 일정은 한 줄만 두고, 조회할 때 가족 시간대로 펼친다.
CREATE TABLE calendar_event
(
    id          UUID PRIMARY KEY,
    family_id   UUID        NOT NULL REFERENCES family (id),
    title       VARCHAR(40) NOT NULL,
    start_at    TIMESTAMPTZ NOT NULL,
    end_at      TIMESTAMPTZ,
    all_day     BOOLEAN     NOT NULL,
    location    VARCHAR(60),
    repeat_rule VARCHAR(10) NOT NULL,
    created_by  UUID        NOT NULL REFERENCES app_user (id),
    updated_by  UUID        NOT NULL REFERENCES app_user (id),
    created_at  TIMESTAMPTZ NOT NULL,
    updated_at  TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_calendar_event_repeat CHECK (repeat_rule IN ('NONE', 'WEEKLY', 'MONTHLY', 'YEARLY')),
    CONSTRAINT ck_calendar_event_range CHECK (end_at IS NULL OR end_at >= start_at)
);

CREATE INDEX idx_calendar_event_family ON calendar_event (family_id, start_at);

-- 일정에 부른 사람과 그 사람의 답. 부르면 UNKNOWN으로 시작한다.
CREATE TABLE event_attendee
(
    id       UUID PRIMARY KEY,
    event_id UUID        NOT NULL REFERENCES calendar_event (id) ON DELETE CASCADE,
    user_id  UUID        NOT NULL REFERENCES app_user (id),
    state    VARCHAR(10) NOT NULL,
    CONSTRAINT ck_event_attendee_state CHECK (state IN ('GOING', 'LATE', 'NOT_GOING', 'UNKNOWN')),
    CONSTRAINT uk_event_attendee UNIQUE (event_id, user_id)
);

-- 일정 알림 시점. 실제 발송은 알림 도메인이 이 줄을 보고 예약한다.
CREATE TABLE event_reminder
(
    id       UUID PRIMARY KEY,
    event_id UUID        NOT NULL REFERENCES calendar_event (id) ON DELETE CASCADE,
    reminder VARCHAR(12) NOT NULL,
    CONSTRAINT ck_event_reminder CHECK (reminder IN ('AT_TIME', 'THREE_HOURS', 'DAY_BEFORE', 'WEEK_BEFORE')),
    CONSTRAINT uk_event_reminder UNIQUE (event_id, reminder)
);

CREATE TABLE event_comment
(
    id         UUID PRIMARY KEY,
    event_id   UUID         NOT NULL REFERENCES calendar_event (id) ON DELETE CASCADE,
    author_id  UUID         NOT NULL REFERENCES app_user (id),
    body       VARCHAR(300) NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL
);

CREATE INDEX idx_event_comment_event ON event_comment (event_id, created_at);

-- 내 일정 공유: 제목까지 보일지, 바쁜 시간만 보일지. 줄이 없으면 TITLES다.
CREATE TABLE calendar_share_setting
(
    user_id    UUID PRIMARY KEY REFERENCES app_user (id),
    visibility VARCHAR(10) NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_calendar_share_visibility CHECK (visibility IN ('TITLES', 'BUSY_ONLY'))
);

-- 폰에 있는 캘린더(구글, 삼성 등) 하나. 앱이 목록을 올리고 사람이 나눌지 고른다.
CREATE TABLE linked_calendar
(
    id                 UUID PRIMARY KEY,
    user_id            UUID         NOT NULL REFERENCES app_user (id),
    device_calendar_id VARCHAR(200) NOT NULL,
    name               VARCHAR(60)  NOT NULL,
    source             VARCHAR(30)  NOT NULL,
    shared             BOOLEAN      NOT NULL,
    CONSTRAINT uk_linked_calendar UNIQUE (user_id, device_calendar_id)
);

-- 나누기로 한 캘린더에서 앱이 올린 개인 일정. 내가 속한 모든 가족에게 보인다.
CREATE TABLE shared_event
(
    id                 UUID PRIMARY KEY,
    linked_calendar_id UUID         NOT NULL REFERENCES linked_calendar (id) ON DELETE CASCADE,
    user_id            UUID         NOT NULL REFERENCES app_user (id),
    external_id        VARCHAR(200) NOT NULL,
    title              VARCHAR(100) NOT NULL,
    start_at           TIMESTAMPTZ  NOT NULL,
    end_at             TIMESTAMPTZ,
    all_day            BOOLEAN      NOT NULL,
    CONSTRAINT uk_shared_event UNIQUE (linked_calendar_id, external_id)
);

CREATE INDEX idx_shared_event_user ON shared_event (user_id, start_at);

-- 기념일. 음력이면 month, day가 음력 날짜이고, 해마다 양력 날짜는 조회할 때 계산한다.
CREATE TABLE anniversary
(
    id         UUID PRIMARY KEY,
    family_id  UUID        NOT NULL REFERENCES family (id),
    title      VARCHAR(30) NOT NULL,
    kind       VARCHAR(10) NOT NULL,
    month      SMALLINT    NOT NULL,
    day        SMALLINT    NOT NULL,
    lunar      BOOLEAN     NOT NULL,
    start_year INTEGER,
    created_by UUID        NOT NULL REFERENCES app_user (id),
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_anniversary_kind CHECK (kind IN ('BIRTHDAY', 'WEDDING', 'MEMORIAL', 'OTHER')),
    CONSTRAINT ck_anniversary_month CHECK (month BETWEEN 1 AND 12),
    CONSTRAINT ck_anniversary_day CHECK (day BETWEEN 1 AND 31)
);

CREATE INDEX idx_anniversary_family ON anniversary (family_id);

-- 누구의 기념일인지. 기일처럼 구성원이 아닌 사람의 날이면 줄이 없다.
CREATE TABLE anniversary_member
(
    id             UUID PRIMARY KEY,
    anniversary_id UUID NOT NULL REFERENCES anniversary (id) ON DELETE CASCADE,
    user_id        UUID NOT NULL REFERENCES app_user (id),
    CONSTRAINT uk_anniversary_member UNIQUE (anniversary_id, user_id)
);

-- 가족마다 내 기념일 알림 설정. 줄이 없으면 일주일 전 알림 켬이다.
CREATE TABLE anniversary_preference
(
    id                 UUID PRIMARY KEY,
    family_id          UUID    NOT NULL,
    user_id            UUID    NOT NULL,
    remind_week_before BOOLEAN NOT NULL,
    CONSTRAINT fk_anniversary_preference_member FOREIGN KEY (family_id, user_id)
        REFERENCES family_member (family_id, user_id),
    CONSTRAINT uk_anniversary_preference UNIQUE (family_id, user_id)
);
