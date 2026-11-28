# 이웃집냥냥이 탑다운 에셋 v7

가구·바닥(A), 고양이 활동과 옷(B), 크리스마스 가구와 옷(C)을 함께 담았다. 기존 v3 기본 고양이·상점 옷의 파일과 설명은 `base-v3/`에 포함돼 있다. 4배 이미지는 nearest-neighbor 미리보기다. 게임은 1배 PNG를 읽는다.

## A · 가구, 바닥, 벽

`furniture-{sleep,study,kitchen,bath,gym}.png`, `tiles-room.png`와 각 JSON을 사용한다. JSON의 `x,y,w,h`는 시트 안 픽셀 사각형이고, `footW,footH`는 16×16px 발판 칸 수다. 바닥에 세우는 가구는 스프라이트 맨 아래를 기준으로 둔다. 벽걸이는 벽 높이에 맞춰 별도로 배치한다.

- `bed_front`는 48×16px 이불 오버레이. 침대 그림의 이불 위쪽 `(0,25)`에 같은 크기로 올린다. 침대 → 고양이 둘 → 이불 앞 레이어 순서다.
- `shower_front`와 `bath_front`는 본체와 같은 스프라이트 원점에 놓는다. 본체 → 고양이 → 앞 레이어 순서다.
- `stove`는 `counter`와 맞춘 민트 하부장·아이보리 상판의 인덕션·오븐이다. `gym_mirror`는 홈짐 거울.
- 랫풀다운은 대기 중 `lat`, 사용 중 `lat_active`를 렌더링한다. 앞을 보는 고양이 컷에 움직이는 바와 케이블이 이미 있다. 기구 스프라이트 왼쪽 위 기준으로 고양이 프레임 원점 `(4,4)`에서 시작하면 케이블 중심 x=15와 좌석 x=16 근처에 맞는다. 실제 데모에서 좌석과 가림 순서를 확인한다.
- 타일 변형 키는 `floor_wood_dark`, `wall_mint`, `wall_blue`, `outside_snow_alt`. 각 매트는 기본 키가 가운데이며 `_n / _ne / _e / _se / _s / _sw / _w / _nw`를 붙여 테두리를 고른다.

## B · 활동 포즈

`NYANG-ACTIVITIES-V3.md`를 참고한다. 기존 무의상 기본값을 그대로 쓰며, 착용 중인 옷만 해당 ID의 활동 레이어로 올린다.

## C · 크리스마스

`season-christmas.png`와 같은 이름의 JSON을 함께 읽는다. 두 불꽃 프레임은 벽난로 본체의 상대 위치 `(8,17)`에서 번갈아 표시한다. 우편함은 편지가 있을 때 `yard_mailbox_letter`로 교체한다.

`outfit-santa-dress.png`, `outfit-reindeer-hood.png`, `acc-santa-hat.png`는 기본 v3 캐릭터와 동일한 96×320(4×10) 레이어다. 기본 몸 → 의상 → 산타 모자 순서로 합성한다. `christmas-lookbook-4x.png`는 산타 원피스, 루돌프 후드, 산타 모자 순서다.

실제 데모로의 임포트·재생·가구 좌석 정렬은 아직 검증하지 않았다.
