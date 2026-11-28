# 이웃집냥냥이 크리스마스 상점 확장

견적서 B-1·B-2의 에셋이다. 기존 v7 팩과 함께 사용한다.

- `season-christmas-2.png`와 같은 이름의 JSON을 읽는다. 좌표는 1배 PNG의 픽셀 기준이며 발판은 16×16px 단위다. `-4x.png`는 미리보기다.
- `catalog-christmas-2.json`은 견적서의 코인 가격 제안이다. 시즌 판매 시작·종료 시각은 미정이라 `null`이며, 운영 시 확정한 뒤 등록한다.
- `sleigh`는 썰매 등받이 아래, 선물 앞쪽에 좌석 2개를 잡는다. `xmas_table`은 기존 식탁의 2인 슬롯을 바탕으로 정렬한다. `wreath_door`는 벽걸이다.
- `outfit-santa-dress-activities.png`, `outfit-reindeer-hood-activities.png`, `acc-santa-hat-activities.png`는 각각 96×384, 칸 24×32, 4열×12행이다. 기존 v7 활동 몸 시트와 같은 행·열에 그대로 올린다.
- 활동 행 순서는 cook, dish, eat, shower, bath, read, reels, type, run, squat, lat, dance다. 샤워·목욕과 미사용 칸은 투명하다. 몸 → 의상 → 모자 순으로 합성한다.

상점 등록, 판매 기간, 썰매·식탁 좌석, 활동 중 가림 순서는 데모에서 확인한다.
