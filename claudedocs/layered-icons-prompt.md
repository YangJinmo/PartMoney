# 레이어 앱 아이콘 일괄 제작 프롬프트

아래 "프롬프트" 블록을 새 세션에 그대로 붙여 넣으면 된다. 배경과 검증된 방법은 그 아래에 정리했다.

---

## 프롬프트

```text
PartMoney의 앱 아이콘을 Icon Composer 레이어 아이콘(.icon)으로 전부 만들어줘.
기본, 라이트, 다크, 테마 색 12개(red orange yellow green mint teal cyan blue indigo purple pink brown)가 대상이야.
Home Screen의 기본/다크/투명(Clear)/틴트에서 다른 앱처럼 보여야 해.

[절대 규칙]
1. 원본 디자인을 바꾸지 마. 다시 그리거나(SVG 재작도 금지) 효과를 추가하지 마.
   전경은 기존 PNG에서 분리해서 쓰고, 유리/그림자/불투명도 조정은 하지 마(glass:false, shadow none, opacity 1).
   재작도는 이미 시도했다가 "원본에서 벗어났다"고 거절당했어.
2. 값을 추정하지 마. 모든 결과는 ictool로 Default, Dark, ClearLight, ClearDark, TintedLight,
   TintedDark를 직접 렌더링해서 원본 PNG와 나란히 놓고 눈으로 비교한 뒤에 넘어가.
3. 푸시/PR은 내가 말할 때만 해. 작업은 새 브랜치에서 하고 커밋만 해.
4. 커밋 메시지 끝: "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
5. 시뮬레이터에서 스크린샷/탭으로 검증하지 말고, 빌드 성공까지만 확인한 뒤 내가 기기에서 보게 해.

[원본 자료]
- 기본 아이콘 원본(main 브랜치): PartMoney/Assets.xcassets/AppIcon.appiconset/AppIcon-light.png, AppIcon-dark.png, AppIcon-tinted.png
  (이 브랜치에서 지워졌으면 `git show main:<경로>`로 꺼내.)
- 테마 색 원본: PartMoney/Assets.xcassets/AppIcon-<color>.appiconset/AppIcon-<color>.png (단일 이미지, 색 배경)
- 설정 화면 미리보기용 IconPreview-* 이미지셋은 건드리지 마.
- 앱 코드가 쓰는 아이콘 이름은 그대로: AppIcon, AppIcon-light, AppIcon-dark, AppIcon-<color>.

[만드는 방법]
A. 전경 분리 (기본/라이트/다크/틴트 원본 3장에서)
   같은 전경이 다른 배경 위에 그려진 이미지 쌍이라는 점을 이용해서 알파를 푼다.
   - 배경 추정: 각 이미지에서 좌우 70px 띠의 행별 median을 가로로 펼친 것(달력 바깥이 배경).
   - 알파: a = clip(1 - mean(P_light - P_dark) / mean(B_light - B_dark), 0, 1)
   - 전경색: F_x = clip((P_x - (1-a)*B_x) / max(a, 0.02), 0, 255)  (x = light, dark, tinted, 알파 a는 공통)
   - 동전 분리: F_light의 채도 sat=(max-min)/max, g = clip((sat-0.25)/0.2, 0, 1),
     g를 MaxFilter(9)+GaussianBlur(3)로 살짝 키워 sat>0.12 영역과 max.
     Coin = (F, a*g), Calendar = (F, a*(1-g)). 달력/동전 두 레이어로 나눈다.
   - 결과: Coin-{light,dark,tinted}.png, Calendar-{light,dark,tinted}.png (RGBA 1024, 투명 배경)
B. 배경 그라데이션: 배경 추정값의 윗부분 B[4,4]와 아랫부분 B[1019,4]를 "srgb:r,g,b,1.00000" 두 색으로 쓴다.
C. AppIcon.icon (기본): PartMoney/AppIcon.icon/{icon.json, Assets/*.png}
   - fill = light 그라데이션
   - fill-specializations: [{appearance:"dark",value:dark 그라데이션},{appearance:"tinted",value:tinted 그라데이션}]
   - groups: 하나. layers = [Coin, Calendar] (앞에서 뒤 순서), 각 layer는
     {"glass":false,"image-name":"<L>-light.png","name":"<L>",
      "image-name-specializations":[{"appearance":"dark","value":"<L>-dark.png"},{"appearance":"tinted","value":"<L>-tinted.png"}]}
   - group: "shadow":{"kind":"none","opacity":0}, "translucency":{"enabled":false,"value":0}
   - "supported-platforms":{"circles":["watchOS"],"squares":"shared"}
   - appearance 값은 base/light/dark/tinted만 유효하다. "clear", "mono"는 없다(Clear는 시스템이 만든다).
D. AppIcon-light.icon / AppIcon-dark.icon (고정 아이콘): 같은 레이어에서 각각 light / dark 이미지만 쓰고
   specialization 없이, fill은 light / dark 그라데이션 하나.
E. 테마 색 12개 AppIcon-<color>.icon:
   - 배경 fill: 색 원본 AppIcon-<color>.png의 위/아래 모서리 색 두 개(위 (10,10), 아래 (1010,1010) 근처 20px 평균) 그라데이션.
   - 전경: 기본 아이콘의 Calendar-light.png, Coin-light.png를 그대로 재사용(원본 색 아이콘의 달력도 같은 도안이다).
     색 원본에서 따로 뽑아 비교해 보고, 기본 전경을 올린 렌더링이 색 원본과 눈으로 같으면 재사용, 다르면 색별로 분리.
   - dark: fill-specializations dark = 테마 색 hue를 어둡게 한 그라데이션
     (기본 다크 배경의 밝기 L에 theme hue/sat*0.9를 곱한 값. 이전 PR에서 만든 AppIcon-<color>-dark.png의 배경색을 참고),
     layer dark는 Calendar-dark / Coin-dark.
   - tinted: 기본의 Calendar-tinted / Coin-tinted와 tinted fill을 모든 색이 공유.
   - 이름 규칙은 AppIcon-<color>.icon. 이미지 파일은 색 폴더 안 Assets에 복사한다.
F. 프로젝트 연결
   - 같은 이름의 appiconset과 .icon이 겹치면 안 되니, 대체되는 appiconset 폴더는 git rm.
   - .icon은 PartMoney/ 폴더에 둔다(Xcode 파일 시스템 동기화 그룹이 자동 포함).
   - project.pbxproj의 ASSETCATALOG_COMPILER_APPICON_NAME(AppIcon)과 ALTERNATE_APPICON_NAMES는 그대로 둔다.

[검증] 매번 아래를 하고 결과 이미지를 읽어서 판단해.
- ictool 경로(실제 바이너리): /Applications/Xcode-*.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool
  (usr/bin/ictool은 actool 래퍼라 옵션이 안 먹는다.)
  ictool <X>.icon --export-image --output-file out.png --platform iOS --rendition <R>
        --width 512 --height 512 --scale 1
  R: Default Dark ClearLight ClearDark TintedLight TintedDark (틴트 색은 --tint-color/--tint-strength)
- 6개 렌더링을 한 줄로 합치고, 위에 원본 light/dark/tinted를 둔 비교 이미지를 만들어 확인한다.
  12색은 한 장에 색별 Default+Dark+TintedDark를 모아 본다.
- xcodebuild build가 통과하고, Info.plist의 CFBundleAlternateIcons와 Assets.car에
  AppIcon, AppIcon-light, AppIcon-dark, AppIcon-<color> 12개 + 각 *_Assets 레이어가 들어갔는지 확인
  (xcrun assetutil --info Assets.car).
- 위가 전부 통과한 뒤 커밋(브랜치: feature/layered-icons-all).

[끝나면 보고]
- 바뀐 것 / 렌더링으로 확인한 것 / 못 확인한 것(기기에서만 보이는 Clear 등)을 구분해서 한국어로.
```

---

## 배경 (검증된 사실)

- 이미지 한 장짜리 아이콘은 Clear/Tinted에서 불투명한 유리 타일로 보인다. 배경과 전경이 분리된 `.icon`이어야 다른 앱처럼 나온다.
- Apple은 원본 레이어를 평평하고 불투명하게 만들고 효과는 시스템이 입히게 하라고 한다
  ([WWDC25 361](https://developer.apple.com/videos/play/wwdc2025/361), [HIG App icons](https://developer.apple.com/design/human-interface-guidelines/app-icons.md)).
  이 프로젝트는 **원본 디자인 보존이 우선**이라, 원본 PNG에서 전경만 분리하고 글래스·그림자·불투명도를 끈 상태로 쓴다.
  (유리 효과를 구운 PNG + 불투명도 55%는 Default가 흐려져서 실패, SVG 재작도는 원본에서 벗어나서 거절됐다.)
- 대체 아이콘(`AppIcon-*`)에 이미지 1장만 있으면 Dark/Tinted가 바뀌지 않는다.
  같은 이름에 `.icon`이나 appearance별 이미지를 넣어야 한다.
- 기기에서 확인된 결과: 기본 아이콘을 레이어로 바꾼 뒤 기본/다크/투명/틴트가 다른 앱과 같게 나왔다
  (`feature/layered-default-icon` 브랜치, 기본/라이트/다크).

## 현재 상태 메모

- `feature/layered-default-icon`: 기본/라이트/다크 `.icon` 커밋 완료, 푸시·PR 아직 없음.
- PR #11(테마 색 Dark/Tinted 이미지 추가)은 이 작업이 대체하므로, 색 12개를 `.icon`으로 바꿀 때 함께 정리한다.
- 아직 안 한 것: 테마 색 12개의 레이어 아이콘.

## 테마 색 12개 제작 결과 (feature/layered-theme-icons)

- 색별 전경은 기본 아이콘의 전경을 재사용하지 않고, **각 색 원본 PNG에서 같은 알파(a)로 분리**했다.
  색 원본의 달력이 배경 색을 받아 비치는 반투명 전경이라, 기본 전경(회색)을 올리면 원본과 달라진다.
- `ictool`로 Default를 원본과 나란히 비교했을 때 12색 모두 일치했다.
- **알려진 한계:** ictool의 Dark 렌더링은 `fill`/`fill-specializations`의 dark 색을 반영하지 않고
  시스템 기본 어두운 배경(회색)을 쓴다(solid/gradient/automatic-gradient, idiom 변형 모두 동일 확인).
  그래서 테마 색 아이콘의 Dark는 배경이 회색이고 달력만 색을 띤다. 기기에서 다르게 보이는지는 미확인.
