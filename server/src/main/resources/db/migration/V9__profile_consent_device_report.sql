-- 먼지 캐릭터 색. 앱이 몸 채움 색 하나만 바꿔 그리고, DB에는 키 이름만 둔다.
ALTER TABLE app_user ADD COLUMN color VARCHAR(10) NOT NULL DEFAULT 'MINT';
ALTER TABLE app_user ADD CONSTRAINT ck_app_user_color CHECK (color IN ('CORAL', 'SKY', 'MINT', 'YELLOW', 'LAVENDER'));

-- 탈퇴. 줄은 남겨서(가족에게 남는 사진과 메모가 가리킨다) 이름과 개인 기록만 지운다.
ALTER TABLE app_user ADD COLUMN withdrawn_at TIMESTAMPTZ;
ALTER TABLE app_user DROP CONSTRAINT ck_app_user_status;
ALTER TABLE app_user ADD CONSTRAINT ck_app_user_status CHECK (status IN ('ONBOARDING', 'ACTIVE', 'DISABLED', 'WITHDRAWN'));

-- 약관 동의 기록. 약관이 바뀌면 새 버전으로 다시 받는다.
CREATE TABLE user_consent
(
    id              UUID PRIMARY KEY,
    user_id         UUID        NOT NULL REFERENCES app_user (id),
    terms_version   VARCHAR(20) NOT NULL,
    privacy_version VARCHAR(20) NOT NULL,
    age_confirmed   BOOLEAN     NOT NULL,
    agreed_at       TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_user_consent_user ON user_consent (user_id, agreed_at DESC);

-- 어떤 초대 숫자로 들어왔는지. 초대 화면에 "이 숫자로 들어온 사람"을 보여 준다.
ALTER TABLE family_member ADD COLUMN invite_id UUID REFERENCES family_invite (id);

-- 가족 폰 상태. 앱이 켜질 때마다 기기마다 한 줄을 덮어쓴다.
CREATE TABLE device_report
(
    user_id               UUID         NOT NULL REFERENCES app_user (id),
    device_id             VARCHAR(100) NOT NULL,
    platform              VARCHAR(10)  NOT NULL,
    app_version           VARCHAR(20)  NOT NULL,
    notifications_allowed BOOLEAN      NOT NULL,
    steps_allowed         BOOLEAN      NOT NULL,
    reported_at           TIMESTAMPTZ  NOT NULL,
    PRIMARY KEY (user_id, device_id),
    CONSTRAINT ck_device_report_platform CHECK (platform IN ('ANDROID', 'IOS'))
);

-- 투표 결과로 정한 선택지(마감 뒤 만든 사람이 정한다).
ALTER TABLE poll ADD COLUMN decided_option_id UUID REFERENCES poll_option (id) ON DELETE SET NULL;

-- 앱이 만든 작은 사진(목록용). 없으면 원본을 쓴다.
ALTER TABLE media_object ADD COLUMN thumb_key VARCHAR(200);
