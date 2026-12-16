-- 받은 알림 한 줄. 받는 사람마다 한 줄이고, 호칭이 사람마다 달라서 글도 받는 사람에 맞춰 만든다.
-- 푸시 보내기 큐도 겸한다(push_status). 알림을 만든 트랜잭션이 커밋돼야 푸시가 나간다.
CREATE TABLE notification
(
    id              UUID PRIMARY KEY,
    recipient_id    UUID         NOT NULL REFERENCES app_user (id),
    family_id       UUID         NOT NULL REFERENCES family (id),
    kind            VARCHAR(20)  NOT NULL,
    title           VARCHAR(120) NOT NULL,
    detail          VARCHAR(200),
    actor_id        UUID REFERENCES app_user (id),
    target_id       VARCHAR(64),
    created_at      TIMESTAMPTZ  NOT NULL,
    read_at         TIMESTAMPTZ,
    push_status     VARCHAR(10)  NOT NULL,
    push_attempts   SMALLINT     NOT NULL DEFAULT 0,
    push_claimed_at TIMESTAMPTZ,
    CONSTRAINT ck_notification_push_status
        CHECK (push_status IN ('PENDING', 'SENDING', 'SENT', 'SKIPPED', 'FAILED'))
);

CREATE INDEX idx_notification_inbox ON notification (recipient_id, created_at DESC, id DESC);
CREATE INDEX idx_notification_unread ON notification (recipient_id) WHERE read_at IS NULL;
CREATE INDEX idx_notification_push ON notification (created_at) WHERE push_status IN ('PENDING', 'SENDING');
CREATE INDEX idx_notification_created ON notification (created_at);

-- 알림 설정. 줄이 없으면 모두 켜짐, 조용한 시간 22시부터 7시.
CREATE TABLE notification_setting
(
    user_id       UUID PRIMARY KEY REFERENCES app_user (id),
    daily_pick    BOOLEAN     NOT NULL,
    family_status BOOLEAN     NOT NULL,
    reactions     BOOLEAN     NOT NULL,
    events        BOOLEAN     NOT NULL,
    album         BOOLEAN     NOT NULL,
    quiet_enabled BOOLEAN     NOT NULL,
    quiet_start   SMALLINT    NOT NULL,
    quiet_end     SMALLINT    NOT NULL,
    updated_at    TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_notification_setting_quiet
        CHECK (quiet_start BETWEEN 0 AND 23 AND quiet_end BETWEEN 0 AND 23)
);

-- 푸시 토큰(FCM). 기기마다 하나. 같은 토큰이 다른 계정으로 오면 옛 줄은 지운다.
CREATE TABLE device_token
(
    id         UUID PRIMARY KEY,
    user_id    UUID         NOT NULL REFERENCES app_user (id),
    device_id  VARCHAR(100) NOT NULL,
    token      VARCHAR(512) NOT NULL,
    platform   VARCHAR(10)  NOT NULL,
    updated_at TIMESTAMPTZ  NOT NULL,
    CONSTRAINT uk_device_token_device UNIQUE (user_id, device_id),
    CONSTRAINT uk_device_token_token UNIQUE (token),
    CONSTRAINT ck_device_token_platform CHECK (platform IN ('ANDROID', 'IOS'))
);

-- 하루 한 번 보내는 알림(오늘의 질문, 기념일)을 서버를 다시 켜도 두 번 보내지 않게 적어 둔다.
CREATE TABLE notification_daily_run
(
    family_id UUID        NOT NULL REFERENCES family (id),
    kind      VARCHAR(20) NOT NULL,
    day       DATE        NOT NULL,
    PRIMARY KEY (family_id, kind, day)
);

-- 일정 미리 알림을 보낸 기록. 반복 일정은 회차(occurrence_start)마다 따로 적는다.
CREATE TABLE event_reminder_sent
(
    event_id         UUID        NOT NULL REFERENCES calendar_event (id) ON DELETE CASCADE,
    occurrence_start TIMESTAMPTZ NOT NULL,
    reminder         VARCHAR(12) NOT NULL,
    PRIMARY KEY (event_id, occurrence_start, reminder)
);
