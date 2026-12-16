-- 위시리스트 한 줄. 각자 올린 목록을 보기만 하고, 누가 준비하는지나 대화는 저장하지 않는다.
-- 올린 사람은 그 가족 구성원이어야 해서 family_member에 복합 FK를 건다.
CREATE TABLE wish_item
(
    id         UUID PRIMARY KEY,
    family_id  UUID         NOT NULL,
    owner_id   UUID         NOT NULL,
    title      VARCHAR(40)  NOT NULL,
    price_krw  INTEGER,
    url        VARCHAR(500),
    note       VARCHAR(200),
    created_at TIMESTAMPTZ  NOT NULL,
    updated_at TIMESTAMPTZ  NOT NULL,
    CONSTRAINT fk_wish_item_owner FOREIGN KEY (family_id, owner_id)
        REFERENCES family_member (family_id, user_id),
    CONSTRAINT ck_wish_item_price CHECK (price_krw IS NULL OR price_krw >= 0)
);

CREATE INDEX idx_wish_item_owner ON wish_item (family_id, owner_id, created_at DESC);

-- 가족 버킷리스트 한 줄. 함께할 사람이 없으면 다 같이다.
CREATE TABLE bucket_item
(
    id          UUID PRIMARY KEY,
    family_id   UUID        NOT NULL REFERENCES family (id),
    proposer_id UUID        NOT NULL REFERENCES app_user (id),
    title       VARCHAR(40) NOT NULL,
    when_kind   VARCHAR(12) NOT NULL,
    when_note   VARCHAR(20),
    done_on     DATE,
    done_note   VARCHAR(300),
    done_by     UUID REFERENCES app_user (id),
    created_at  TIMESTAMPTZ NOT NULL,
    updated_at  TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_bucket_item_when CHECK (when_kind IN ('THIS_YEAR', 'NEXT_SPRING', 'HOLIDAY', 'SOMEDAY')),
    CONSTRAINT ck_bucket_item_done CHECK ((done_on IS NULL) = (done_by IS NULL))
);

CREATE INDEX idx_bucket_item_family ON bucket_item (family_id, created_at DESC);

-- 함께할 사람
CREATE TABLE bucket_participant
(
    id             UUID PRIMARY KEY,
    bucket_item_id UUID NOT NULL REFERENCES bucket_item (id) ON DELETE CASCADE,
    user_id        UUID NOT NULL REFERENCES app_user (id),
    CONSTRAINT uk_bucket_participant UNIQUE (bucket_item_id, user_id)
);

-- 하트로 누른 "나도"
CREATE TABLE bucket_me_too
(
    id             UUID PRIMARY KEY,
    bucket_item_id UUID        NOT NULL REFERENCES bucket_item (id) ON DELETE CASCADE,
    user_id        UUID        NOT NULL REFERENCES app_user (id),
    created_at     TIMESTAMPTZ NOT NULL,
    CONSTRAINT uk_bucket_me_too UNIQUE (bucket_item_id, user_id)
);

-- 버킷 상세의 한마디
CREATE TABLE bucket_comment
(
    id             UUID PRIMARY KEY,
    bucket_item_id UUID         NOT NULL REFERENCES bucket_item (id) ON DELETE CASCADE,
    author_id      UUID         NOT NULL REFERENCES app_user (id),
    body           VARCHAR(300) NOT NULL,
    created_at     TIMESTAMPTZ  NOT NULL
);

CREATE INDEX idx_bucket_comment_item ON bucket_comment (bucket_item_id, created_at);

-- 가족 투표. closes_at이 비어 있으면 만든 사람이 끝낼 때까지 받는다.
CREATE TABLE poll
(
    id              UUID PRIMARY KEY,
    family_id       UUID        NOT NULL REFERENCES family (id),
    created_by      UUID        NOT NULL REFERENCES app_user (id),
    question        VARCHAR(60) NOT NULL,
    multi_select    BOOLEAN     NOT NULL,
    members_can_add BOOLEAN     NOT NULL,
    closes_at       TIMESTAMPTZ,
    closed_at       TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_poll_family ON poll (family_id, created_at DESC);

CREATE TABLE poll_option
(
    id         UUID PRIMARY KEY,
    poll_id    UUID        NOT NULL REFERENCES poll (id) ON DELETE CASCADE,
    label      VARCHAR(40) NOT NULL,
    added_by   UUID        NOT NULL REFERENCES app_user (id),
    sort_order SMALLINT    NOT NULL,
    CONSTRAINT uk_poll_option_label UNIQUE (poll_id, label),
    -- 아래 poll_vote 복합 FK의 대상
    CONSTRAINT uk_poll_option_poll_id UNIQUE (poll_id, id)
);

-- 표. 여러 개 고르기면 사람당 여러 줄이다. 복합 FK라 다른 투표의 선택지를 가리킬 수 없다.
CREATE TABLE poll_vote
(
    id         UUID PRIMARY KEY,
    poll_id    UUID        NOT NULL,
    option_id  UUID        NOT NULL,
    user_id    UUID        NOT NULL REFERENCES app_user (id),
    created_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT fk_poll_vote_option FOREIGN KEY (poll_id, option_id)
        REFERENCES poll_option (poll_id, id) ON DELETE CASCADE,
    CONSTRAINT uk_poll_vote UNIQUE (option_id, user_id)
);

CREATE INDEX idx_poll_vote_poll_user ON poll_vote (poll_id, user_id);

-- "아직 안 한 가족에게 알리기" 기록. 같은 사람에게 6시간에 한 번만 보내는 데 쓴다.
CREATE TABLE poll_nudge
(
    id           UUID PRIMARY KEY,
    poll_id      UUID        NOT NULL REFERENCES poll (id) ON DELETE CASCADE,
    from_user_id UUID        NOT NULL REFERENCES app_user (id),
    to_user_id   UUID        NOT NULL REFERENCES app_user (id),
    created_at   TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_poll_nudge_target ON poll_nudge (poll_id, to_user_id, created_at DESC);
