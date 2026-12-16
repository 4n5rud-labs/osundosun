# 배포 안내 (GCP e2-micro)

처음 몇 달은 GCP 무료 e2-micro(메모리 1GB) 한 대에 서버와 PostgreSQL을 같이 올린다. 빌드는 PC에서 하고 VM에는 jar 파일 하나만 올린다.

| 파일 | 하는 일 |
| --- | --- |
| `osondoson.service` | systemd 서비스. JVM 메모리 옵션이 여기 있다. |
| `env.example` | VM의 `/opt/osondoson/.env` 모양. 진짜 값은 VM에서만 채운다. |
| `Caddyfile` | HTTPS 인증서를 받아 서버(127.0.0.1:8080)로 넘기는 앞단. |
| `postgresql-small.conf` | 1GB VM에 맞춘 PostgreSQL 설정. |
| `backup-db.sh` | 매일 DB를 덤프해 GCS 백업 버킷에 올린다. |
| `../src/main/resources/application-prod.properties` | 배포 프로필(요청 스레드, DB 커넥션 수 등). |

## 1. VM 처음 만들기

1. Compute Engine에서 VM을 만든다. 머신은 e2-micro, 리전은 us-west1(오레곤), 디스크는 표준 영구 디스크 30GB, OS는 Ubuntu 24.04 LTS로 한다. 무료 사용량은 이 조건에서만 적용되니 다른 값을 고르기 전에 GCP 무료 등급 안내를 한 번 확인한다.
2. 방화벽은 HTTP(80)와 HTTPS(443)만 연다. 8080과 5432는 열지 않는다. 서버와 DB는 VM 안에서만 듣는다.
3. Cloudflare DNS(togetherbros.uk)에 `osondoson` A 레코드를 VM 외부 IP로 만든다. 프록시는 끄고(회색 구름, DNS만) 두어야 Caddy가 인증서를 바로 받는다. IP가 바뀌지 않게 외부 IP를 고정으로 바꿔 둔다.

## 2. 스왑 2GB 만들기

메모리 1GB에서 서버와 DB가 같이 돌면 잠깐 몰릴 때 리눅스가 프로세스를 강제로 끈다(OOM killer). 스왑은 그 순간을 버티게 해 주는 안전망이다. 평소에 스왑을 쓰고 있다면 느려지므로, 그때는 아래 3장의 값을 줄이거나 VM을 키울 때다.

```sh
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
# 메모리가 남아 있으면 스왑을 덜 쓰게 한다(기본 60).
echo 'vm.swappiness=10' | sudo tee /etc/sysctl.d/99-swap.conf
sudo sysctl --system
free -h
```

## 3. JVM 메모리 옵션과 그 이유

`osondoson.service`의 `JAVA_OPTS`에 들어 있다. 목표는 서버 프로세스 전체(RSS)를 500MB 안쪽으로 묶는 것이다.

| 옵션 | 뜻 | 이유 |
| --- | --- | --- |
| `-Xms128m -Xmx256m` | 힙 최소 128MB, 최대 256MB | 가족 몇 명의 요청이면 힙은 100MB 안팎에서 돈다. 최대를 정하지 않으면 JVM이 메모리의 4분의 1을 잡으려 하고, 같이 도는 DB와 다툰다. |
| `-XX:+UseSerialGC` | 한 스레드로 도는 가장 단순한 GC | 기본 G1은 큰 힙과 여러 코어용이라 자기 관리용 메모리를 더 쓴다. 힙이 256MB면 Serial의 멈춤도 수십 밀리초로 짧다. |
| `-Xss512k` | 스레드 하나의 스택 512KB | 기본 1MB의 절반이다. 요청 스레드 20개와 스케줄러, 커넥션 풀 스레드를 합치면 수십 MB를 아낀다. |
| `-XX:MaxMetaspaceSize=192m` | 클래스 정보 공간 상한 | Spring, Hibernate, AWS SDK 클래스가 130MB 정도 쓴다. 상한이 없으면 문제가 생겨도 끝없이 커진다. |
| `-XX:ReservedCodeCacheSize=64m` | JIT가 만든 기계어 공간 | 기본 240MB를 잡아 두는데 이 앱은 그만큼 쓰지 않는다. |
| `-XX:TieredStopAtLevel=1` | 빠른 1단계 JIT만 쓴다 | 최고 성능 컴파일(C2)은 CPU와 메모리를 많이 쓴다. e2-micro의 CPU는 작고, 가족 앱은 최고 처리량이 필요 없다. |
| `-XX:+ExitOnOutOfMemoryError` | 힙이 모자라면 바로 끈다 | 반쯤 고장 난 채로 계속 떠 있지 않고 꺼진 뒤 systemd가 10초 뒤 다시 켠다. |

전체 지연 초기화(`spring.main.lazy-initialization`)는 켜지 않았다. 켜면 `@Scheduled`가 붙은 빈이 만들어지지 않아 푸시와 아침 알림이 돌지 않고, 키가 빠졌을 때 켜지면서 멈추는 대신 첫 요청에서 터진다. 얻는 것은 켜지는 시간 몇 초다. 자세한 것은 `application-prod.properties` 끝의 주석에 있다.

## 4. 처음 한 번 설치

```sh
# JDK 25(실행만 하므로 JRE면 된다). Ubuntu 기본 저장소에 없으면 Eclipse Temurin 저장소를 더한다.
sudo apt install -y wget apt-transport-https gpg
wget -qO - https://packages.adoptium.net/artifactory/api/gpg/key/public | sudo gpg --dearmor -o /usr/share/keyrings/adoptium.gpg
echo "deb [signed-by=/usr/share/keyrings/adoptium.gpg] https://packages.adoptium.net/artifactory/deb noble main" | sudo tee /etc/apt/sources.list.d/adoptium.list
sudo apt update && sudo apt install -y temurin-25-jre

# PostgreSQL 18(PostgreSQL 공식 저장소)
sudo apt install -y postgresql-common
sudo /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh -y
sudo apt install -y postgresql-18
sudo cp postgresql-small.conf /etc/postgresql/18/main/conf.d/small.conf
sudo systemctl restart postgresql
sudo -u postgres createuser --pwprompt osondoson
sudo -u postgres createdb --owner=osondoson osondoson

# Caddy(HTTPS)
sudo apt install -y caddy
sudo cp Caddyfile /etc/caddy/Caddyfile
sudo systemctl reload caddy

# 서버 실행 계정과 폴더
sudo useradd --system --home /opt/osondoson --shell /usr/sbin/nologin osondoson
sudo mkdir -p /opt/osondoson
sudo cp env.example /opt/osondoson/.env
sudo chown -R osondoson:osondoson /opt/osondoson
sudo chmod 600 /opt/osondoson/.env
sudo nano /opt/osondoson/.env   # 값 채우기
sudo cp osondoson.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable osondoson
```

테이블은 서버가 켜질 때 Flyway가 만든다. 따로 SQL을 돌리지 않는다.

## 5. PC에서 jar 만들어 올리기

VM에서 빌드하지 않는 이유는 Gradle 빌드가 혼자 1GB 넘게 써서 e2-micro에서는 스왑으로 몇 분씩 걸리기 때문이다.

PC(PowerShell, `server` 폴더에서):

```powershell
.\gradlew.bat test        # Docker가 켜져 있어야 통합 테스트가 돈다
.\gradlew.bat bootJar     # build\libs\server.jar 하나가 나온다
gcloud compute scp build\libs\server.jar osondoson-vm:/tmp/server.jar --zone us-west1-b
gcloud compute ssh osondoson-vm --zone us-west1-b --command "sudo install -o osondoson -g osondoson -m 644 /tmp/server.jar /opt/osondoson/server.jar && sudo systemctl restart osondoson"
```

VM 이름(`osondoson-vm`)과 존(`us-west1-b`)은 1장에서 만든 값으로 바꾼다. 처음에는 `gcloud auth login`과 `gcloud config set project <프로젝트 ID>`를 한 번 해 둔다.

## 6. 잘 떴는지 보기

```sh
sudo journalctl -u osondoson -f                      # 서버 로그. 키가 빠졌으면 어떤 환경변수가 없는지 나온다.
curl -s http://127.0.0.1:8080/api/v1/app/version     # VM 안에서
curl -s https://osondoson.togetherbros.uk/api/v1/app/version # 바깥에서(HTTPS)
ps -o rss,cmd -C java                                # 서버 메모리(KB). 500MB를 넘으면 3장을 다시 본다.
free -h                                              # 스왑을 계속 쓰고 있지 않은지
```

## 7. DB 백업

```sh
sudo cp backup-db.sh /opt/osondoson/
sudo -u postgres crontab -e
# 아래 한 줄을 넣는다(매일 새벽 4시 30분). BACKUP_BUCKET은 사진 버킷과 다른 비공개 버킷.
30 4 * * * BACKUP_BUCKET=osondoson-backup /opt/osondoson/backup-db.sh
```

VM의 기본 서비스 계정에 이 버킷의 저장소 개체 생성자(roles/storage.objectCreator) 권한을 주면 gcloud가 따로 로그인하지 않고 올린다. 백업 버킷에는 14일 지난 객체를 지우는 수명 주기 규칙을 걸어 무료 5GB를 넘지 않게 한다. 되살릴 때는 `pg_restore --clean --dbname=osondoson <파일>`이다.

## 8. 사진 저장소: Cloudflare R2

처음에는 사진을 R2에 둔다. 저장 10GB까지 무료이고, 내려받기(나가는 트래픽)에 요금이 없어서 가족이 사진을 자주 열어도 비용이 늘지 않는다. 서버 코드는 S3 호환이라 환경변수만 바꾼다.

1. Cloudflare 대시보드의 R2에서 버킷을 만든다. 이름은 `osondoson-photos`, 위치는 자동(또는 아시아 태평양). 공개 접근은 켜지 않는다. 사진은 서버가 서명한 1시간짜리 주소로만 열린다.
2. R2의 API 토큰 관리에서 토큰을 만든다. 권한은 객체 읽기와 쓰기, 적용 범위는 이 버킷 하나로 한다. 만들면 액세스 키 ID와 비밀 액세스 키가 한 번만 보인다.
3. R2 첫 화면 오른쪽의 계정 ID를 확인한다.
4. `.env`를 이렇게 채운다.

```
STORAGE_TYPE=s3
S3_BUCKET=osondoson-photos
S3_REGION=auto
S3_ENDPOINT=https://<계정 ID>.r2.cloudflarestorage.com
S3_ACCESS_KEY=<액세스 키 ID>
S3_SECRET_KEY=<비밀 액세스 키>
S3_PATH_STYLE=true
```

앱은 서명된 주소로 R2에 바로 올리고 받는다. 브라우저가 아니라서 CORS 설정은 필요 없다. 웹 화면을 만들게 되면 그때 버킷 CORS에 그 도메인의 PUT과 GET을 연다.
백업 버킷(7장)과 APK 릴리스 버킷은 지금처럼 GCS에 둬도 되고 R2에 둬도 된다. R2로 옮기면 backup-db.sh의 gsutil 대신 S3 호환 도구(rclone 등)를 쓴다.
