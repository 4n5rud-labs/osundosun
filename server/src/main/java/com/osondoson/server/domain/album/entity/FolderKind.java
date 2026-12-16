package com.osondoson.server.domain.album.entity;

/** 폴더 종류. NORMAL은 가족이 만든 폴더. */
public enum FolderKind {
  NORMAL,
  /** 버킷 해냈어요 사진이 들어가는 폴더. 가족마다 하나이고, 처음 해냈어요 사진이 올라갈 때 생긴다. */
  BUCKET
}
