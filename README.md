<p align="center">
  <img src="assets/repo-logo.svg" alt="mercucys-bluetooth-5.4-nano-usb-adaptor-ma530 logo" width="100%">
</p>

# Mercusys MA530 (`2c4e:0115`) Linux 커널 패치 제출 가이드

이 문서는 **Mercusys Bluetooth 5.4 Nano USB Adapter (MA530)** 를 Linux
메인라인의 `btusb` 장치 테이블에 추가하는 작은 패치를 만들고 Linux Bluetooth
커뮤니티에 제출하는 절차를 설명합니다.

> 확인된 장치: `2c4e:0115 Mercucys INC MERCUSYS Bluetooth Adapter`  
> 확인된 칩/펌웨어 경로: Realtek RTL8761BU 계열,
> `rtl_bt/rtl8761bu_fw.bin`  
> 로컬 검증 결과: `BTUSB_REALTEK | BTUSB_WIDEBAND_SPEECH` 플래그를
> 지정하면 Ubuntu에서 펌웨어가 로드되고 주변 장치 검색이 동작함

## 제품 정보

<p align="center">
  <img src="assets/mercusys-ma530.svg" width="760" alt="Mercusys MA530 Bluetooth 5.4 Nano USB Adapter 제품 안내 이미지">
</p>

> 위 이미지는 제품 식별을 돕기 위한 일러스트이며 실제 제품 사진은 아닙니다.

| 항목 | 내용 |
| --- | --- |
| 제품명(한국어) | 머큐시스 블루투스 5.4 나노 USB 어댑터 (model: MA530) |
| 제품명(영문) | Mercusys Bluetooth 5.4 Nano USB Adapter (model: MA530) |
| USB ID | `2c4e:0115` |
| 칩셋 계열 | Realtek RTL8761BU / RTL8761BUV |
| Linux 드라이버 경로 | `btusb` + `btrtl` |
| 펌웨어 | `rtl_bt/rtl8761bu_fw.bin` (`rtl8761bu_fw`) |
| 구매 참고 | [쿠팡 제품 페이지](https://link.coupang.com/a/gNgA990JfU), 사용자 제보 가격 5,250원 |

가격과 판매 여부는 변동될 수 있으며 구매 링크는 기술 사양의 공식 근거가 아닙니다.

이 저장소의 문서는 편의를 위한 안내서입니다. 실제로 upstream에 보내는 변경은
별도의 Linux 커널 소스 트리에서 `drivers/bluetooth/btusb.c`에 작성해야 합니다.
GitHub Pull Request는 일반적인 Linux 커널 패치 접수 방법이 아니며, 담당자와
메일링 리스트에 **plain-text 이메일 패치**로 제출합니다.

## 현재 upstream 상태와 제공 패치

**중요:** Linux `v7.2` 및 질문에서 지정한 `v7.3-rc1`의 `btusb.c`에는
`2c4e:0115` 항목이 이미 포함되어 있습니다. 따라서 이 변경을 최신 mainline에
중복 제출하지 마십시오.

이 저장소의 [`patches/`](patches/) 디렉터리는 요청된 패치 파일을 보관합니다.
현재 제공하는 패치는 항목이 없었던 Linux `v7.0`을 기준으로 생성한 이전
커널용 참고/백포트 패치입니다. 적용 대상, 자리표시자 교체 및 주의사항은
[`patches/README.md`](patches/README.md)를 먼저 확인하십시오.

### 이 저장소의 MA530 전용 코드

Linux에서 MA530은 별도의 새로운 USB 전송 드라이버가 아니라 기존 `btusb`와
`btrtl`을 사용합니다. 별도 드라이버를 중복 구현하면 upstream `btusb`와 장치
binding이 충돌할 수 있으므로, 이 저장소는 다음의 최소 코드만 제공합니다.
구성 방식은 커뮤니티의
[`Mercusys-MA530-Ubuntu-Driver`](https://github.com/vcanonici/Mercusys-MA530-Ubuntu-Driver.git)를
참고했지만, 이 저장소의 검사 및 적용 스크립트는 여기에서 독립적으로 구현했습니다.

- [`patches/0001-Bluetooth-btusb-Add-support-for-Mercusys-MA530.patch`](patches/0001-Bluetooth-btusb-Add-support-for-Mercusys-MA530.patch):
  Linux `v7.0`용 장치 ID 백포트
- [`scripts/ma530-kernel-support.sh`](scripts/ma530-kernel-support.sh): 대상 커널의
  MA530 지원 상태와 두 필수 플래그를 검사하고, 지원되지 않는 `v7.0` Git 트리에
  백포트 패치를 안전하게 적용 (패치는 btusb.c만 변경해야 하며 임시 트리에서
  MA530 지원을 먼저 검증)
- [`tests/test-ma530-kernel-support.sh`](tests/test-ma530-kernel-support.sh): 미지원,
  지원, 중복 ID, 주석 안의 ID, 여러 줄의 ID와 필수 플래그 누락 사례를 검사하는 회귀 테스트

```bash
# 최신 또는 배포판 Linux 소스의 지원 상태 확인
./scripts/ma530-kernel-support.sh check /path/to/linux

# 항목이 없는 Linux v7.0 Git 소스에 제공 패치 적용
./scripts/ma530-kernel-support.sh apply /path/to/linux-v7.0

# 도구 회귀 테스트(임시 Git 소스 트리)
make test

# Bash 문법 점검
bash -n scripts/ma530-kernel-support.sh
bash -n tests/test-ma530-kernel-support.sh
```

최신 mainline에는 항목이 이미 존재하므로 `check`는 성공하면서 아무 코드도
변경하지 않습니다. 즉, 현재 필요한 upstream 결과는 이미 달성되었으며 신규
중복 패치를 보내거나 별도 DKMS 모듈로 최신 `btusb`를 교체할 필요가 없습니다.

## 1. 제출 전에 준비할 근거

단순히 판매 페이지의 모델명만으로 칩셋을 단정하지 말고, 다음 자료를 보관합니다.

```bash
lsusb -nn -d 2c4e:0115
sudo lsusb -v -d 2c4e:0115
uname -a
sudo dmesg | grep -Ei 'Bluetooth|btusb|btrtl|RTL|rtl8761'
```

패치 전후에 아래 사항을 실제 장치로 확인합니다.

1. 패치 전에는 Realtek 펌웨어 로딩 메시지가 없거나 검색이 실패하는지
2. 패치 후 `rtl8761bu_fw.bin` 및 설정 파일의 로딩 메시지가 나타나는지
3. `bluetoothctl scan on`으로 실제 주변 장치가 검색되는지
4. 가능하면 LE와 BR/EDR 장치의 pair/connect가 모두 되는지
5. suspend/resume, 장치 분리/재연결 후에도 동작하는지

USB descriptor와 전체 `dmesg`에는 serial number, MAC 주소 등 개인정보가 들어갈
수 있으므로 공개 메일에 넣기 전에 가립니다. 제품 링크와 가격은 커밋 메시지에
필요하지 않습니다. 또한 메일에는 “Ubuntu에서 검증했다”는 사실과 정확한 커널
버전/커밋을 적되, 확인하지 않은 하드웨어 리비전까지 지원한다고 주장하지 않습니다.

## 2. 최신 upstream 트리 준비

[Linus의 Linux Git 저장소](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/)
또는 공식 GitHub 미러를 사용합니다. 질문에 제시된 `v7.3-rc1`은 특정 RC
스냅샷이며 이 장치 ID가 이미 들어 있습니다. 실제 제출 시점에도 최신 `master`와
대상 배포판 트리에서 같은 USB ID가 존재하는지 먼저 확인해야 합니다.

```bash
git clone https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git
cd linux
git remote add bluetooth \
  https://git.kernel.org/pub/scm/linux/kernel/git/bluetooth/bluetooth.git
git fetch origin
git fetch bluetooth

# 제출 직전 중복 여부 확인
git grep -n -i -E '0x2c4e.*0x0115|2c4e.*0115' -- \
  drivers/bluetooth Documentation MAINTAINERS
```

이미 동일 ID가 동일 플래그로 들어갔다면 중복 패치를 보내지 않습니다. 그렇지 않다면
기준 브랜치를 선택합니다. 새 장치 지원은 보통 Bluetooth maintainer 트리의
`for-next` 또는 최신 upstream `master`를 기준으로 준비하되, **제출 직전에**
`MAINTAINERS`, 해당 트리의 브랜치와 메일링 리스트 관례를 다시 확인합니다.

```bash
# 사용 가능한 원격 브랜치 확인
git branch -r | grep -E 'bluetooth/.+(next|for-next)|origin/master'

# 예: 최신 Linus master를 기준으로 작업
git switch --create ma530-btusb origin/master
```

## 3. 코드 수정

`drivers/bluetooth/btusb.c`의 Realtek USB 장치 ID 목록에서 VID/PID 정렬을 유지하며
다음 한 항목을 추가합니다. 주변 항목의 현재 포맷을 그대로 따릅니다.

```c
{ USB_DEVICE(0x2c4e, 0x0115), .driver_info = BTUSB_REALTEK |
                                             BTUSB_WIDEBAND_SPEECH },
```

`BTUSB_REALTEK`은 장치를 `btrtl` 설정/펌웨어 경로로 보내며,
`BTUSB_WIDEBAND_SPEECH`은 실제 장치에서 검증된 경우에만 포함합니다. 플래그별 근거를
요청받을 수 있으므로 패치 전후 로그와 테스트 결과를 준비해 둡니다.

## 4. 커널 코딩 스타일과 빌드 검사

먼저 커널 빌드 도구와 이메일 도구를 설치합니다(Ubuntu 예시).

```bash
sudo apt update
sudo apt install -y build-essential bc bison flex libelf-dev libssl-dev \
  git-email
```

현재 배포판 설정을 가져오거나 적절한 기본 설정을 만든 뒤 Bluetooth 모듈을
빌드합니다. 전체 커널 트리에서 수행해야 합니다.

```bash
cp /boot/config-"$(uname -r)" .config
make olddefconfig
make -j"$(nproc)" W=1 drivers/bluetooth/
```

변경을 커밋하기 전 diff를 확인합니다.

```bash
git diff --check
git diff -- drivers/bluetooth/btusb.c
```

## 5. 커밋 메시지 작성

Linux 커널의 Developer's Certificate of Origin(DCO)에 동의할 수 있을 때만 본인의
실명과 메일 주소로 `Signed-off-by`를 추가합니다. 다른 사람의 이름을 대신 쓰면 안
됩니다.

```bash
git config user.name "YOUR REAL NAME"
git config user.email "you@example.com"
git add drivers/bluetooth/btusb.c
git commit -s
```

권장 커밋 메시지 예시는 다음과 같습니다. 실제로 확인한 커널 커밋과 결과에 맞게
문장을 고치고, 제목은 약 75자 이내로 유지합니다.

```text
Bluetooth: btusb: Add support for Mercusys MA530

The Mercusys MA530 Bluetooth adapter (2c4e:0115) uses a Realtek
RTL8761BU controller.  Without a device-table entry it does not enter
the Realtek firmware setup path, and discovery finds no devices.

Add the device with the REALTEK and WIDEBAND_SPEECH flags.  This makes
btusb load rtl_bt/rtl8761bu_fw.bin and restores discovery.

Tested on an MA530 with Ubuntu <version> and Linux <commit/version>.

Signed-off-by: YOUR REAL NAME <you@example.com>
```

커밋에 사용자에게 보이는 회귀를 고치는 성격과 적절한 최초 도입 커밋이 명확한 경우에만
`Fixes: <12자리 SHA> ("제목")`와 `Cc: stable@vger.kernel.org`를 검토합니다.
근거 없이 stable 태그를 붙이지 않습니다.

## 6. 패치 파일 생성 및 정적 검사

```bash
# 한 개 커밋을 이메일용 패치로 생성
mkdir -p outgoing
git format-patch -1 --subject-prefix='PATCH' --output-directory=outgoing HEAD

PATCH_FILE="$(find outgoing -maxdepth 1 -name '*.patch' -print -quit)"
./scripts/checkpatch.pl --strict "$PATCH_FILE"

# 패치가 현재 기준 브랜치에 깨끗하게 적용되는지 별도 worktree에서 확인
git worktree add --detach ../linux-apply-test origin/master
git -C ../linux-apply-test am "$(realpath "$PATCH_FILE")"
git -C ../linux-apply-test show --check --stat --oneline HEAD
git worktree remove ../linux-apply-test
```

`checkpatch.pl` 경고를 무조건 무시하지 말고 수정합니다. 불가피한 경고는 제출
메시지에서 이유를 설명할 준비를 합니다. 생성된 패치에는 diff뿐 아니라 커밋 메시지와
`Signed-off-by`도 포함되어야 합니다.

## 7. 정확한 수신자 찾기

수신 주소를 README에 고정해서 복사하지 말고, 제출할 **바로 그 커널 트리**의
`MAINTAINERS`와 `get_maintainer.pl` 결과를 사용합니다. 담당자가 바뀔 수 있기
때문입니다.

```bash
./scripts/get_maintainer.pl --separator=',' "$PATCH_FILE"
./scripts/get_maintainer.pl --no-n --no-rolestats "$PATCH_FILE"
```

일반적으로 Bluetooth maintainer/reviewer와 `linux-bluetooth@vger.kernel.org`가
나오지만, 실제 `To:`/`Cc:`는 위 명령의 최신 결과를 따릅니다. 리뷰와 아카이빙을
위해 maintainer **및** 메일링 리스트를 누락하지 않습니다.

## 8. 이메일 설정, 사전 전송, 실제 제출

커널 패치는 HTML이나 첨부파일이 아니라 본문이 보존되는 plain-text 메일이어야
합니다. GitHub 토큰은 필요하지 않습니다. SMTP 비밀번호/앱 비밀번호는 저장소,
쉘 히스토리 또는 패치에 기록하지 말고 credential helper나 안전한 SMTP 설정을
사용합니다.

```bash
# 예시일 뿐이며 자신의 SMTP 서비스 값으로 변경
git config --global sendemail.smtpserver smtp.example.com
git config --global sendemail.smtpserverport 587
git config --global sendemail.smtpencryption tls
git config --global sendemail.smtpuser you@example.com
git config --global sendemail.from 'YOUR REAL NAME <you@example.com>'
```

먼저 자기 자신에게 보내 포맷이 망가지지 않았는지 확인합니다.

```bash
git send-email --to you@example.com "$PATCH_FILE"
```

수신 메일에서 subject, commit message, `Signed-off-by`, 공백 및 diff가 그대로인지
확인한 뒤 실제 수신자에게 보냅니다. 아래 주소는 예시가 아니라
`get_maintainer.pl`의 출력으로 치환합니다.

```bash
git send-email \
  --to 'MAINTAINER_FROM_GET_MAINTAINER' \
  --cc 'linux-bluetooth@vger.kernel.org' \
  "$PATCH_FILE"
```

전송 전 대화형 질문에서 최종 수신자와 내용을 다시 확인합니다. 처음 제출하는 한 개짜리
패치에는 별도 cover letter가 필요하지 않습니다. 여러 패치라면
`git format-patch --cover-letter -N ...`로 numbered series와 cover letter를
만듭니다.

## 9. 리뷰 대응과 v2 제출

리뷰가 오면 공개 리스트의 해당 메일에 답하고, 인용한 문장 바로 아래에 답변합니다.
수정이 필요하면 기존 커밋을 amend하고 새 버전을 만듭니다.

```bash
# 코드/커밋 메시지를 수정한 뒤
git add drivers/bluetooth/btusb.c
git commit --amend -s
rm -rf outgoing-v2
mkdir outgoing-v2
git format-patch -1 -v2 --output-directory=outgoing-v2 HEAD
```

v2 커밋 메시지의 `---` 아래(커밋 로그에는 들어가지 않는 영역)에 다음처럼 변경
내역을 적습니다.

```text
Changes in v2:
- Keep the Realtek device table sorted by VID/PID.
- Add the requested suspend/resume test result.
```

v2는 새 스레드로 maintainer와 리스트에 보내되, `--in-reply-to`로 v1 cover letter
또는 v1 패치의 Message-ID를 연결하는 것이 좋습니다. 리뷰어가 명시적으로 준
`Reviewed-by`, `Tested-by`, `Acked-by` 태그는 정확히 보존하고, 받지 않은 태그를
임의로 추가하지 않습니다.

```bash
git send-email \
  --in-reply-to='<V1_MESSAGE_ID>' \
  --to 'MAINTAINER_FROM_GET_MAINTAINER' \
  --cc 'linux-bluetooth@vger.kernel.org' \
  outgoing-v2/*.patch
```

며칠 동안 답이 없다고 즉시 재전송하지 않습니다. 보통 합리적인 기간(예: 1~2주)을
기다린 후 원래 스레드에 짧고 정중하게 ping하며, maintainer가 요구하는 일정이
있으면 그 지침을 우선합니다. 적용 통보 후에는 Bluetooth maintainer 트리와
`linux-next`, 최종적으로 Linus 트리에 들어갔는지 확인합니다.

## 10. 최종 체크리스트

- [ ] 최신 upstream과 maintainer 트리에서 `2c4e:0115` 중복 검색
- [ ] 실제 MA530에서 firmware loading, scan, pair/connect 검증
- [ ] `git diff --check` 및 Bluetooth 모듈 빌드 통과
- [ ] `scripts/checkpatch.pl --strict` 검토
- [ ] 본인의 실명으로 DCO `Signed-off-by` 추가
- [ ] `scripts/get_maintainer.pl`로 최신 `To:`/`Cc:` 생성
- [ ] 자기 자신에게 `git send-email` 사전 전송
- [ ] HTML/첨부가 아닌 plain-text inline patch 제출
- [ ] 리뷰 태그 보존, 변경 내역과 버전을 포함해 v2/v3 제출

## 공식 참고 문서

- [Submitting patches: the essential guide to getting your code into the kernel](https://docs.kernel.org/process/submitting-patches.html)
- [Email clients info for Linux](https://docs.kernel.org/process/email-clients.html)
- [Development tools for the kernel](https://docs.kernel.org/dev-tools/index.html)
- [Linux kernel source (`MAINTAINERS`, `scripts/get_maintainer.pl`)](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/)
- [Linux Bluetooth maintainer tree](https://git.kernel.org/pub/scm/linux/kernel/git/bluetooth/bluetooth.git/)
- [Kernel external module build documentation](https://docs.kernel.org/kbuild/modules.html)

## Reference

- [Ubuntu 24.04 LTS에서 Mercusys Bluetooth Adapter 드라이버 빌드 및 사용하는 방법](https://leemgs.mooo.com/open/moniwiki/wiki.php/Ubuntu24.04LTSMercucysIncBluetoothAdapter%28rtl8761bu_fw%29%EB%94%94%EB%B0%94%EC%9D%B4%EC%8A%A4%EB%93%9C%EB%9D%BC%EC%9D%B4%EB%B2%84%EB%B9%8C%EB%93%9C/%EC%82%AC%EC%9A%A9%EB%B0%A9%EB%B2%95)
- [Mercusys Bluetooth 5.4 Nano USB Adapter MA530 제품 페이지](https://link.coupang.com/a/gNgA990JfU)
- [Linux kernel source — `v7.3-rc1`](https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/tree/?h=v7.3-rc1)

> 보안 주의: 공개된 access token은 즉시 폐기(revoke)하고 새로 발급해야 합니다.
> 토큰을 문서, 커밋, 이슈 또는 채팅에 붙여 넣지 마십시오. Linux 커널 이메일 패치
> 제출에는 GitHub access token이 필요하지 않습니다.
