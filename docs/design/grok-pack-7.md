# Grok パック7 — 舞台を、モダンな部屋と大きな窓に作り直す

2026-12-13 本人：「もう少し寄りたい」「背景は、ちょっとログハウス的な感じになっているが、もっとモダンでオシャレなのに。観葉植物が多くあり、窓をもっと大きくして、外は都会の高層マンションみたいに」
「クレスは高いところ、レオパはシェルターの近く、フトアゴはライトの下というのはすごくいい」

**使い方。** 1回目の昼の絵がある今は、**P1b → P2 → P3 → P4** の順に1本ずつやる（P1 は、一から作り直すときだけ）。プロンプトはどれも全文が1つの枠に入っている。枠ごとコピーして貼るだけで足りる（後ろに付け足すものは無い）。
添える絵は、プロンプトのすぐ上の直リンクから開いて保存する。
できたら、気に入った1枚（1本）ごとに Grok の共有リンクを送る。取り込み・立ち位置・寄り・奥行きの作り直しは、こちらでやる。

## ねらい

- **寄る。** 3匹を、いまの約1.2倍で見せる。寄りは絵の中で作る。いまの板（1008×1792）は、iPhone 17 の画面ですでに約1.7倍に伸びている（`Stage.plate` の計算）。アプリでさらに拡大すると、ぼける
- **モダンでおしゃれ。** 白い壁・明るいオーク・黒いスチールの窓枠・テラコッタの鉢、たくさんの観葉植物
- **大きな窓と、外の高層マンション。** 昼は光が差し込み、夜は街の灯り。窓が大きいほど、昼と夜の差が出る
- **奥行き。** 窓の外の街（いちばん奥）→ 部屋 → 手前の大きな葉。アプリは傾けると奥行きでずらすので、層が多いほど効く
- **立ち位置はいまのまま。** おぼろは高い枝、かすれはシェルターの前、とろびはライトの下

## 白い2匹を目立たせる（参考動画の分析から）

参考の札は、キャラがいちばん明るく、背景を暗く浅くして、キャラを前へ出している（[staging-reference.md](staging-reference.md) の「飛び出し」）。
かすれ・おぼろは体が白い。白い壁や明るい空の前に立たせると溶ける。
**枝の後ろと、シェルターの後ろは、濃い緑の葉か濃い木にする。** 明るい窓と青い空は、オレンジのとろびの後ろに置く（オレンジと青で、互いに映える）。

**背景の線は、面の色を暗くしたものにする**（[art-direction.md](art-direction.md) の線の規則）。3匹は焦げ茶の太い線なので、線の差でも前に出る。

## 絵の割り付け（9:16、上から）

| 高さ | 置くもの | アプリで重なるもの |
|---|---|---|
| 0–9% | 白い天井、左右の隅から垂れるポトス | 上の帯（時計・見出し） |
| 9–57% | 左から 62% まで、床から天井までの大きな窓。外は高い階から見た高層マンションの上の方と空。右側は濃いウォルナットの棚と植物の壁 | — |
| 30% | 天井から細いワイヤーで吊った黒いレールと、3つのスポットライト（石・シェルター・枝へ向ける） | — |
| 44% | 右の棚から左へ伸びる太い木の枝（48〜80%）。左端は窓の前で、後ろに濃い緑のポトスが垂れる。上は空ける → **おぼろ** | — |
| 57% | 横いっぱいの低いカウンターの天板（明るいオーク） | — |
| 57% の左 27% | 平たいスレートの石と、その上の黒いドームのヒートランプ → **とろび** | — |
| 57% の中央 52% | コルクのシェルター。入口はこちら向き、前を空ける → **かすれ** | — |
| 57–100% | カウンターの前面（縦の板）とテラゾーの床。静かに | 記録の札・ボタン |

左右の端 8% は、画面の幅と傾けで見切れる。そこには手前の大きな葉だけを置く。

---

## P1　昼の板

1. Grok で **新しいチャット** を開く。比率は **9:16**
2. 下の絵を保存して、添える（絵柄を揃えるためだけに添える。いまの板は添えない。添えると木の壁が残りやすい）
3. 下の枠をコピーして貼り、送る
4. 4枚のうち、下の「見るところ」を全部満たす1枚を選ぶ。満たすものが無ければ、同じプロンプトで作り直す
5. 選んだ1枚の共有リンクを送る

見るところ：動物・人・字が無い／石の上・シェルターの前・枝の上が空いている／枝とシェルターの後ろが濃い緑か濃い木／窓が大きく、外に高層マンション／カウンターの天板が、絵の高さの真ん中より少し下

添える絵 → [actor-bearded-idle.png](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Video/actor-bearded-idle.png)

```
Background plate for a mobile game home screen, vertical 9:16, straight front view at eye level, NO characters. A modern, stylish reptile lounge-café inside a high-rise apartment on a bright sunny day, in exactly the drawing style of the attached image. Use the attached image ONLY for the drawing style – do not draw that animal or any animal.

CAMERA: close and tight. The long counter and the three resting spots are large and fill the middle of the picture; the room continues past every edge.

LAYOUT (percent of the image, from the top and from the left):
- 0–9% from the top: a flat white ceiling with trailing pothos plants hanging down in the far left and far right corners. Keep it calm – the app's top bar covers it.
- a slim matte-black light rail hangs from the ceiling on two thin black cables at about 30% from the top, in front of the upper part of the window, with three small black spotlights angled toward the stone, the hide and the branch.
- back wall, 9–57% from the top: a HUGE floor-to-ceiling window with thin matte-black steel frames and slim mullions, covering the back wall from the left edge to about 62% of the width. Outside: we are on a very high floor, about the 40th floor – straight across we see only the UPPER floors and rooftops of other high-rise apartment towers, clean glass and white balconies, with lots of open clear blue sky and a few soft white clouds. No trees and no ground. Keep the towers simple, with few window lines. A generic city: no famous landmarks, no signs. Bright daylight pours in and falls on the counter as large hard-edged, window-shaped light patches.
- right part of the back wall, from 62% to 100% of the width: a tall dark-walnut shelf wall covered with lush deep-green plants (pothos, ferns, philodendron). From it, at about 44% from the top, a thick natural wood branch is mounted horizontally and reaches left, so that it runs from about 48% to 80% of the width and its left end sits in front of the right part of the window – a high perch, flat and wide on top. Behind its left end, a curtain of dark-green pothos vines hangs down in front of the glass. Keep the space ABOVE the branch completely empty.
- at about 57% from the top: the top surface of a long low counter in light oak, running across the whole width.
  - on the LEFT, centered at about 27% of the width: a wide flat slate basking stone, right under a sleek matte-black dome heat lamp on a slim black arm (lamp head at about 40% from the top). Keep the space ABOVE the stone completely empty.
  - in the CENTER, at about 52% of the width: a rounded cork-bark hide with its dark entrance facing the viewer, and a small flat clear area right in front of it. Keep the space ABOVE and IN FRONT of the hide completely empty.
- directly behind the hide and directly behind the branch, put DARK deep-green leaves or dark walnut – never the bright window – so that small white animals placed there later will stand out. The bright window and the blue sky sit behind the stone on the left.
- big plants: a tall monstera and a fiddle-leaf fig in matte white and terracotta pots at the far left and the far right; a few large leaves enter the picture from the left and right edges in the foreground.
- below 57% from the top: the front of the counter with calm vertical light-oak slats, and a pale terrazzo floor. Keep it calm – the app's buttons cover it.
Keep the window glass, the walls and the counter simple. No characters, no animals, no people, no text.

STYLE: original hand-drawn Japanese mobile-game background art, crisp cel shading. Every shape has a clean outline drawn in a darker shade of its own color – never black, never dark brown – thinner than the outline in the attached image, so that characters added later with thick dark-brown outlines stand in front. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Light is drawn as flat hard-edged shapes (window-shaped light patches, light cones), never blurred. A refined modern palette: warm white walls, light oak, matte black steel, terracotta, deep green and sage green, clear sky blue. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO glossy 3D render, NO pastel rainbow or holographic colors. No text, no letters, no logo, no watermark, no border.
```

---

## 1回目の昼の絵を見て（12/13）

1回目（P1 の前の版で作った絵）に3匹を立ち位置どおりに重ね、アプリと同じ式で切り取って見た。

- **切り取り。** 本人の見立て「たかだかこの辺」は合っている。見出しと記録の札の間に見えるのは、絵の横 8〜65%・縦 26〜69%（寄り 1.4倍）。画面全体では縦 19〜89% まで。シェルターの右は少し見切れる（本人「ちょっとくらい見切れてていい」）
- **トーンは合う。** 線と平塗りの型が同じ。3匹は線が太く色が暖かいぶん、前に出る。とろびは青い空の前で、いちばん映える
- **おぼろが入らない。** 枝が高く右寄り（縦 35%・横 53% から右）なので、頭が見出しの下に隠れ、右端も切れる。立つ所の後ろは白いマンションで、白い体が溶ける
- **スポットライトが入らない。** 天井（縦 0〜10%）は切り取りの外
- **街の描き込みが細かい。** 窓の格子とバルコニーが、3匹より細かい。高い階からの眺めにすると空が増えて、描き込みが減る
- この寄りでは、絵を画面で約2.1倍に伸ばす。取り込みで、アニメ絵向けの拡大（線を保つもの）をかけてから使う（まだ試していない）

## P1b　1回目の昼の絵を直す（おすすめ）

とろびの場所（石とランプ）は本人「いい感じ」なので、作り直さずに直す。

1. 1回目の昼の絵を Grok で開いて **「編集」**（または保存して添付）。比率は **9:16**
2. 下の枠をコピーして貼り、送る
3. 見るところ：石・ランプ・シェルター・カウンターが変わっていない／窓の外に木と地面が無く、空が多い／スポットライトが窓の上の方に下りている／枝が低くなり、左端が窓の前、その後ろが濃い緑
4. 選んだ1枚の共有リンクを送る。P2 はこの絵から作る

添える絵 → 1回目の昼の絵（本人の Grok にある。リポジトリには無い）

```
Edit this image. Keep the drawing style, the camera, the colors, the counter, the slate stone, the black lamp, the cork hide and all the plants exactly the same, and change only these three things:
1) the view outside the window: we are on a much higher floor, about the 40th floor. Straight across we see only the UPPER floors and rooftops of the other high-rise apartment towers, with much more open blue sky and a few soft white clouds. No trees and no ground are visible. Keep the towers simple, with fewer window lines.
2) the three black spotlights: take them down from the ceiling and hang the slim black rail on two thin black cables at about 30% from the top, in front of the upper part of the window. Angle the three spotlights toward the slate stone, the cork hide and the wooden branch.
3) the wooden branch: move it lower, to about 44% from the top, and make it reach further left, so that its left end sits in front of the right part of the window, above the cork hide. Behind its left end, add a curtain of dark-green pothos vines hanging down in front of the glass, so the area behind the branch is dark. Keep the top of the branch flat and wide, and keep the space above it completely empty.
No characters, no animals, no people, no text.
```

---

## P2　夜の板（昼の絵を夜にする）

1. 昼の絵と **同じチャットで続ける**。比率は **9:16**
2. 選んだ昼の絵（P1b の絵。作り直したときは P1 の絵）を添える（その絵を開いて「編集」、または保存して添付）。この絵には直リンクが無い（まだリポジトリに無いため）
3. 下の枠をコピーして貼り、送る
4. 昼の絵と交互に見比べて、物の位置が動いていない1枚を選ぶ。ランプが消えていて、枝とシェルターの後ろが暗いこと
5. 選んだ1枚の共有リンクを送る

添える絵 → 選んだ昼の絵（P1b の絵）

```
Edit this image. Keep the camera, the layout, every object, every outline and every position exactly the same – the stone, the heat lamp, the hide, the branch, the spotlights, the plants, the window frames and the towers do not move. Change only the time of day to a calm night:
1) outside the window: a deep navy night sky with a thin crescent moon and a few small stars; the high-rise apartment towers become dark blue silhouettes with many small flat lit windows in warm yellow and a few in cool white, and a small red aviation light on top of each tall tower;
2) the heat lamp is switched OFF – its dome is dark and there is no light under it;
3) the room is dim: the spotlight aimed at the hide and the spotlight aimed at the branch are ON and cast hard-edged cones of warm light onto the hide and onto the top of the branch; the spotlight aimed at the stone is OFF; a warm amber strip light glows under the walnut shelf; the wall and the pothos directly behind the hide and behind the branch stay dark, so small white animals placed there later will stand out;
4) cool blue moonlight from the big window falls on the counter as large hard-edged, window-shaped patches;
5) the plants become darker green with a thin cool-blue rim on their edges.
No characters, no animals, no people, no text. Same drawing style: outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone, light as flat hard-edged shapes, NO soft gradients, NO glow, NO bokeh.
```

ヒートランプを消すのは、本物のフトアゴが夜は消灯して寝るため（[grok-pack-6.md](grok-pack-6.md) の動きの約束と揃える）。
夜のスポットライトは、夜に起きている2匹（かすれ・おぼろ）の場所だけ灯す。寝ているとろびの場所は暗いまま。

---

## P3　夜の動画（アプリの夜は、この動画を流す）

アプリの夜は動画の板を使っている。P2 だけ入れると、夜は古い動画のまま出るので、これも作る。

1. P2 で選んだ夜の絵を開き、**「動画にする」**。長さ **6秒**
2. 下の枠をコピーして貼り、送る
3. カメラが動かず、部屋の物が動かず、何も現れない1本を選ぶ。最初と最後のコマが同じに見えること
4. 共有リンクを送る

添える絵 → P2 で選んだ夜の絵

```
Very subtle ambient loop of this night scene: a few of the small lit windows in the towers switch on and off slowly, the red aviation lights on top of the towers blink slowly, one tiny airplane light crosses the sky far away, the plant leaves sway a tiny bit. Camera locked. The room, the counter, the stone, the heat lamp, the hide and the branch do not move. No characters appear. Seamless loop. Keep the flat cel shading.
```

---

## P4　昼の動画（入れると、昼の舞台も生きる）

参考の札は、待っている間も絵がずっと動いている（[staging-reference.md](staging-reference.md) の4）。窓の外の雲が流れるだけで足りる。
アプリはいま昼を止め絵で出している。この動画が来たら、昼も動画の板にする。

1. 選んだ昼の絵（P1b の絵）を開き、**「動画にする」**。長さ **6秒**
2. 下の枠をコピーして貼り、送る
3. カメラが動かず、部屋の物が動かず、何も現れない1本を選ぶ
4. 共有リンクを送る

添える絵 → 選んだ昼の絵（P1b の絵）

```
Very subtle ambient loop of this day scene: soft white clouds drift slowly behind the towers, the hanging plants and the big leaves sway a tiny bit, a few dust motes float in the sunlight patches. Camera locked. The room, the counter, the stone, the heat lamp, the hide and the branch do not move. No characters appear. Seamless loop. Keep the flat cel shading.
```

---

## 取り込み（こちらでやる）

| 来るもの | 置き場 | あとでやること |
|---|---|---|
| P1b（または P1） | `Assets.xcassets/stage-day` | アニメ絵向けの拡大をかけてから入れる。立ち位置（`Stage.spot`）を測り直す。寄りは 1.4倍、見えるのは横 8〜65%・縦 26〜69%（`Stage.zoom`・`anchor`） |
| P2 | `Assets.xcassets/stage-night` | P1 と重ねて、ずれを測る |
| P3 | `Resources/Video/stage-night.mp4` | 止め絵 `stage-night` は動画の最初のコマにする |
| P4 | `Resources/Video/stage-day.mp4` | 昼も動画の板にする（アプリ側を足す） |
| — | `Resources/Depth/stage-*-depth.png` | 奥行きを作り直す（`tools/stage-depth.py`）。足元の深さ（`StageDepth`）も |

パック6（みまもりの寄り動画 W1〜W6）は、この新しい板を入れてから作る。パック6の直リンクは同じ置き場を指すので、入れ替えると新しい板になる。
「切り株の家」「壁の丸太の枝」などの呼び名は、取り込みのときに新しい板に合わせて書き直す。

## どう作ったか

割り付けは、いまの板の頼み方（[grok-pack-5.md](grok-pack-5.md) の B・C）を土台に、アプリの切り取り（`Stage.plate`：画面に見えるのは板の横 10〜79%・縦 3〜87%、記録の札の上端は板の縦 64%）から逆算して決めた。
白い2匹の後ろを濃くするのは、参考動画のコマを見て決めた（下の資料）。プロンプトは、まだ Grok で試していない。
