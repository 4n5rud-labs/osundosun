-- 저장소(S3 호환)에 올린 파일 하나. 앱이 presigned URL로 직접 올리고, 쓰이는 곳에 붙을 때 READY가 된다.
-- 하루가 지나도 PENDING인 줄은 정리 작업이 파일과 함께 지운다.
CREATE TABLE media_object
(
    id           UUID PRIMARY KEY,
    family_id    UUID         NOT NULL REFERENCES family (id),
    owner_id     UUID         NOT NULL REFERENCES app_user (id),
    object_key   VARCHAR(200) NOT NULL,
    content_type VARCHAR(40)  NOT NULL,
    size_bytes   BIGINT       NOT NULL,
    status       VARCHAR(10)  NOT NULL,
    created_at   TIMESTAMPTZ  NOT NULL,
    attached_at  TIMESTAMPTZ,
    CONSTRAINT ck_media_object_status CHECK (status IN ('PENDING', 'READY')),
    CONSTRAINT uk_media_object_key UNIQUE (object_key)
);

CREATE INDEX idx_media_object_pending ON media_object (created_at) WHERE status = 'PENDING';

-- 앨범 폴더. BUCKET 폴더는 가족마다 하나이고, 버킷 해냈어요 사진이 들어간다.
CREATE TABLE album_folder
(
    id         UUID PRIMARY KEY,
    family_id  UUID        NOT NULL REFERENCES family (id),
    name       VARCHAR(20) NOT NULL,
    kind       VARCHAR(10) NOT NULL,
    created_by UUID        NOT NULL REFERENCES app_user (id),
    created_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT ck_album_folder_kind CHECK (kind IN ('NORMAL', 'BUCKET'))
);

CREATE INDEX idx_album_folder_family ON album_folder (family_id, created_at);
CREATE UNIQUE INDEX uk_album_folder_bucket ON album_folder (family_id) WHERE kind = 'BUCKET';

-- 사진 한 장. 폴더는 하나까지 들어간다.
CREATE TABLE photo
(
    id          UUID PRIMARY KEY,
    family_id   UUID         NOT NULL REFERENCES family (id),
    uploader_id UUID         NOT NULL REFERENCES app_user (id),
    media_id    UUID         NOT NULL REFERENCES media_object (id),
    folder_id   UUID REFERENCES album_folder (id) ON DELETE SET NULL,
    taken_at    TIMESTAMPTZ  NOT NULL,
    caption     VARCHAR(200),
    place       VARCHAR(60),
    created_at  TIMESTAMPTZ  NOT NULL,
    CONSTRAINT uk_photo_media UNIQUE (media_id)
);

CREATE INDEX idx_photo_family_taken ON photo (family_id, taken_at DESC);
CREATE INDEX idx_photo_folder ON photo (folder_id, taken_at DESC);

-- 오늘의 한 장. 구성원마다 하루 한 장이고, 다시 고르면 바뀐다.
CREATE TABLE daily_photo
(
    id        UUID PRIMARY KEY,
    family_id UUID NOT NULL REFERENCES family (id),
    user_id   UUID NOT NULL REFERENCES app_user (id),
    day       DATE NOT NULL,
    photo_id  UUID NOT NULL REFERENCES photo (id) ON DELETE CASCADE,
    CONSTRAINT uk_daily_photo UNIQUE (family_id, user_id, day)
);

CREATE TABLE photo_heart
(
    id         UUID PRIMARY KEY,
    photo_id   UUID        NOT NULL REFERENCES photo (id) ON DELETE CASCADE,
    user_id    UUID        NOT NULL REFERENCES app_user (id),
    created_at TIMESTAMPTZ NOT NULL,
    CONSTRAINT uk_photo_heart UNIQUE (photo_id, user_id)
);

CREATE TABLE photo_comment
(
    id         UUID PRIMARY KEY,
    photo_id   UUID         NOT NULL REFERENCES photo (id) ON DELETE CASCADE,
    author_id  UUID         NOT NULL REFERENCES app_user (id),
    body       VARCHAR(300) NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL
);

CREATE INDEX idx_photo_comment_photo ON photo_comment (photo_id, created_at);

-- 버킷 해냈어요 사진. 사진은 photo에 들어가 앨범에도 보이고, 이 테이블은 잇기만 한다.
CREATE TABLE bucket_photo
(
    id             UUID PRIMARY KEY,
    bucket_item_id UUID     NOT NULL REFERENCES bucket_item (id) ON DELETE CASCADE,
    photo_id       UUID     NOT NULL REFERENCES photo (id) ON DELETE CASCADE,
    sort_order     SMALLINT NOT NULL,
    CONSTRAINT uk_bucket_photo UNIQUE (bucket_item_id, photo_id)
);

-- 위시리스트 사진
ALTER TABLE wish_item ADD COLUMN media_id UUID REFERENCES media_object (id) ON DELETE SET NULL;
