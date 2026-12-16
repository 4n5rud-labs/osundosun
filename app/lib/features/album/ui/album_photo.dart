import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/widgets.dart';
import '../album_providers.dart';
import '../data/album_models.dart';

/// 사진 모델에서 그릴 이미지를 고른다: 서버 주소, 방금 올린 파일, 없으면 null(색 칸).
/// [full]이 false(목록 칸)면 작은 사진 주소를 먼저 쓴다. 목록마다 원본을 받으면 데이터가 금방 바닥나서다.
///
/// 디스크 캐시와 캐시 키: 서버 주소는 presigned라 목록을 받을 때마다 서명이 바뀐다. 주소를 키로 쓰면(NetworkImage)
/// 앨범을 열거나 새로 고칠 때마다, 앱을 다시 켤 때마다 같은 사진을 또 받았다. 그래서 [CachedNetworkImageProvider]에
/// 사진 id를 키로 준다. 한 번 받은 사진은 폰 디스크에 남고, 서명이 바뀌어도 다시 받지 않는다.
/// 키에 작은 사진인지 원본인지를 붙여 둘이 섞이지 않게 한다.
///
/// [onError]는 받기에 실패했을 때 불린다. 서명이 1시간 뒤 만료되므로, 캐시에 없는 사진을 오래 열어 둔 목록에서 받으면 403이 난다.
/// AlbumPhoto는 이때 앨범 목록을 다시 읽어 새 주소를 받는다([refreshAlbumUrls]).
///
/// 풀어 두는 크기: 목록 칸은 [_listDecodeWidth]px, 원본(상세)은 [_fullDecodeWidth]px까지만 메모리에 올린다.
/// 원본(최대 20MB, 4000px 이상)을 제 크기로 풀면 사진을 넘길 때마다 수십 MB씩 써서 오래된 폰이 버벅인다.
ImageProvider? photoImage(
  Photo photo, {
  bool full = false,
  VoidCallback? onError,
}) {
  final url = full ? photo.url : photo.thumbUrl ?? photo.url;
  final ImageProvider? image;
  if (url != null) {
    final kind = full || photo.thumbUrl == null ? 'full' : 'thumb';
    image = CachedNetworkImageProvider(
      url,
      cacheKey: 'photo_${photo.id}_$kind',
      errorListener: onError == null ? null : (_) => onError(),
    );
  } else if (photo.localPath != null) {
    image = FileImage(File(photo.localPath!));
  } else {
    image = null;
  }
  if (image == null) {
    return null;
  }
  return ResizeImage(
    image,
    width: full ? _fullDecodeWidth : _listDecodeWidth,
    policy: ResizeImagePolicy.fit,
    allowUpscaling: false,
  );
}

const _listDecodeWidth = 480;
const _fullDecodeWidth = 2048;

/// 사진 받기가 실패하면 앨범 목록을 다시 읽어 새 서명 주소를 받는다. 30초에 한 번까지만.
/// 한 화면의 사진 수십 장이 한꺼번에 실패해도 다시 읽기는 한 번만 일어나게 하려는 것이다.
DateTime _lastRefresh = DateTime.fromMillisecondsSinceEpoch(0);

void refreshAlbumUrls(WidgetRef ref) {
  final now = DateTime.now();
  if (now.difference(_lastRefresh) < const Duration(seconds: 30)) {
    return;
  }
  _lastRefresh = now;
  try {
    invalidateAlbum(ref);
  } on StateError {
    // 실패 알림이 올 때 이미 화면을 떠났으면(ref가 풀림) 할 일이 없다.
  }
}

class AlbumPhoto extends ConsumerWidget {
  const AlbumPhoto({
    super.key,
    required this.photo,
    this.radius = 4,
    this.onTap,
    this.selected,
    this.aspectRatio = 1,
    this.full = false,
  });

  final Photo photo;
  final double radius;
  final VoidCallback? onTap;
  final bool? selected;
  final double? aspectRatio;

  /// 사진 상세처럼 크게 그릴 때 true. 원본 주소를 쓴다.
  final bool full;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PhotoTile(
      colorSeed: photo.colorSeed,
      image: photoImage(
        photo,
        full: full,
        onError: () => refreshAlbumUrls(ref),
      ),
      radius: radius,
      onTap: onTap,
      selected: selected,
      aspectRatio: aspectRatio,
      semanticLabel: photo.caption ?? '사진',
    );
  }
}
