package com.osondoson.server.global.entity;

import jakarta.persistence.Id;
import jakarta.persistence.MappedSuperclass;
import jakarta.persistence.PostLoad;
import jakarta.persistence.PostPersist;
import jakarta.persistence.Transient;
import java.util.UUID;
import org.springframework.data.domain.Persistable;

/**
 * id를 애플리케이션에서 미리 만든다. 저장 전에도 id를 쓸 수 있고(리프레시 토큰 교체 체인 연결),
 * Persistable 덕분에 save()가 merge용 SELECT 없이 바로 INSERT 한다.
 */
@MappedSuperclass
public abstract class UuidEntity implements Persistable<UUID> {

  @Id
  private UUID id = UUID.randomUUID();

  @Transient
  private boolean isNew = true;

  @Override
  public UUID getId() {
    return id;
  }

  @Override
  public boolean isNew() {
    return isNew;
  }

  /** 저장(PostPersist)하거나 DB에서 읽은(PostLoad) 뒤에는 새 엔티티가 아니다. 이후 save()는 merge로 동작한다. */
  @PostPersist
  @PostLoad
  void markNotNew() {
    this.isNew = false;
  }
}
