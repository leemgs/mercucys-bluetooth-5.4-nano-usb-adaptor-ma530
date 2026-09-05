# 패치 파일

## `0001-Bluetooth-btusb-Add-support-for-Mercusys-MA530.patch`

Mercusys MA530 USB ID `2c4e:0115`를 `BTUSB_REALTEK` 및
`BTUSB_WIDEBAND_SPEECH` 플래그와 함께 등록하는 메일 제출 형식의 패치입니다.

- 기준 소스: Linux `v7.0`
- 변경 파일: `drivers/bluetooth/btusb.c`
- 상태: **이전 커널용 참고/백포트 패치**

Linux `v7.2`와 질문에서 언급된 `v7.3-rc1`에는 동일 항목이 이미 포함되어
있으므로 이 패치를 최신 mainline에 다시 제출하면 안 됩니다. 배포판 커널 또는
이전 upstream 버전에 적용할 때만 사용하십시오.

적용 전에 반드시 대상 트리에 항목이 없는지 확인합니다.

```bash
git grep -n -i -E '0x2c4e.*0x0115|2c4e.*0115' -- \
  drivers/bluetooth/btusb.c
```

Linux `v7.0` 소스에서 적용을 검사하는 예시는 다음과 같습니다.

```bash
git switch --detach v7.0
git am /path/to/0001-Bluetooth-btusb-Add-support-for-Mercusys-MA530.patch
```

패치의 `From:`과 `Signed-off-by:`는 의도적으로 자리표시자입니다. 공개 제출 전에
`YOUR REAL NAME <you@example.com>`을 본인의 실명과 메일 주소로 바꾸고, DCO에
동의할 수 있을 때만 본인의 `Signed-off-by`를 사용하십시오. 실제 검증 환경과
결과도 커밋 메시지에 정확히 보완해야 합니다.

이 패치는 커뮤니티 저장소의
[`btusb-ma530-minimal.patch`](https://github.com/vcanonici/Mercusys-MA530-Ubuntu-Driver/blob/main/patches/btusb-ma530-minimal.patch)와
[`btusb-ma530.patch`](https://github.com/vcanonici/Mercusys-MA530-Ubuntu-Driver/blob/main/patches/btusb-ma530.patch)를
비교하여 정리했습니다. 전체 호환성 패치에 포함된 out-of-tree `Makefile` 변경,
MA530 전용 로그, 그리고 다른 커널 API 변환은 MA530 USB ID를 upstream에 등록하는 데
필요하지 않으므로 포함하지 않았습니다. 메인라인 제출용 패치는 장치 테이블 변경 하나로
유지합니다.
