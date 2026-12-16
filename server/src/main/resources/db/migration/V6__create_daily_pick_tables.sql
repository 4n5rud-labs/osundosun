-- 오늘의 한 명 질문. 운영자가 넣고, 앱에서 만들지 않는다. 더 넣을 때는 이 테이블에 INSERT만 하면 된다.
CREATE TABLE pick_question
(
    id         UUID PRIMARY KEY,
    body       VARCHAR(60) NOT NULL,
    active     BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uk_pick_question_body UNIQUE (body)
);

-- 가족마다 그날의 질문. 그날 처음 연 사람이 만든다(가족 시간대 기준 하루).
CREATE TABLE daily_pick
(
    id          UUID PRIMARY KEY,
    family_id   UUID        NOT NULL REFERENCES family (id),
    day         DATE        NOT NULL,
    question_id UUID        NOT NULL REFERENCES pick_question (id),
    created_at  TIMESTAMPTZ NOT NULL,
    CONSTRAINT uk_daily_pick UNIQUE (family_id, day)
);

CREATE INDEX idx_daily_pick_question ON daily_pick (family_id, question_id);

-- 한 사람이 그날 고른 한 명과 이유. 자정 전까지는 바꿀 수 있다.
CREATE TABLE pick_vote
(
    id            UUID PRIMARY KEY,
    daily_pick_id UUID         NOT NULL REFERENCES daily_pick (id) ON DELETE CASCADE,
    voter_id      UUID         NOT NULL REFERENCES app_user (id),
    target_id     UUID         NOT NULL REFERENCES app_user (id),
    reason        VARCHAR(100),
    created_at    TIMESTAMPTZ  NOT NULL,
    CONSTRAINT uk_pick_vote UNIQUE (daily_pick_id, voter_id)
);

INSERT INTO pick_question (id, body)
SELECT gen_random_uuid(), body
FROM (VALUES
    ('우리 가족 중 제일 감성적인 사람은?'),
    ('라면을 제일 맛있게 끓이는 사람은?'),
    ('여행 가면 제일 먼저 지치는 사람은?'),
    ('몰래 간식을 제일 많이 먹는 사람은?'),
    ('노래방에서 마이크를 제일 오래 잡는 사람은?'),
    ('제일 일찍 일어나는 사람은?'),
    ('제일 늦게 자는 사람은?'),
    ('길을 제일 잘 찾는 사람은?'),
    ('사진을 제일 잘 찍는 사람은?'),
    ('제일 잘 웃는 사람은?'),
    ('화가 나도 제일 빨리 풀리는 사람은?'),
    ('리모컨을 제일 오래 쥐고 있는 사람은?'),
    ('제일 꼼꼼한 사람은?'),
    ('물건을 제일 자주 잃어버리는 사람은?'),
    ('제일 먼저 연락하는 사람은?'),
    ('비밀을 제일 잘 지키는 사람은?'),
    ('운동을 제일 꾸준히 하는 사람은?'),
    ('제일 맛집을 많이 아는 사람은?'),
    ('기념일을 제일 잘 챙기는 사람은?'),
    ('잔소리를 제일 많이 하는 사람은?'),
    ('제일 겁이 많은 사람은?'),
    ('제일 용감한 사람은?'),
    ('쇼핑을 제일 오래 하는 사람은?'),
    ('제일 빨리 씻는 사람은?'),
    ('제일 오래 씻는 사람은?'),
    ('동물을 제일 좋아하는 사람은?'),
    ('드라마를 보다가 제일 먼저 우는 사람은?'),
    ('제일 계획적인 사람은?'),
    ('제일 즉흥적인 사람은?'),
    ('어릴 때 제일 개구쟁이였을 것 같은 사람은?'),
    ('오늘 제일 수고한 사람은?'),
    ('요즘 제일 바빠 보이는 사람은?'),
    ('요즘 제일 행복해 보이는 사람은?'),
    ('오늘 제일 보고 싶은 사람은?'),
    ('같이 여행 가고 싶은 사람은?'),
    ('고민을 제일 잘 들어 주는 사람은?'),
    ('제일 패션 감각이 좋은 사람은?'),
    ('제일 노래를 잘하는 사람은?'),
    ('제일 춤을 잘 출 것 같은 사람은?'),
    ('기계를 제일 잘 다루는 사람은?'),
    ('제일 절약하는 사람은?'),
    ('선물을 제일 잘 고르는 사람은?'),
    ('제일 말이 많은 사람은?'),
    ('제일 조용한 사람은?'),
    ('집안일을 제일 많이 하는 사람은?'),
    ('제일 잠이 많은 사람은?'),
    ('매운 음식을 제일 잘 먹는 사람은?'),
    ('단 음식을 제일 좋아하는 사람은?'),
    ('제일 건강을 잘 챙기는 사람은?'),
    ('다음 가족 여행지를 정할 사람은?'),
    ('오늘 저녁 메뉴를 정할 사람은?'),
    ('제일 칭찬을 많이 하는 사람은?'),
    ('제일 기억력이 좋은 사람은?'),
    ('제일 걱정이 많은 사람은?'),
    ('어디서든 제일 빨리 잠드는 사람은?'),
    ('제일 고집이 센 사람은?'),
    ('제일 다정한 사람은?'),
    ('옛날이야기를 제일 많이 아는 사람은?'),
    ('제일 사진에 잘 나오는 사람은?'),
    ('오늘 고맙다고 말하고 싶은 사람은?')
) AS seed (body);
