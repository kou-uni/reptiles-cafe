# Grok パック7 — 舞台を、モダンな部屋と大きな窓に作り直す

> **12/13：舞台を3枚（部屋・窓の外・ダウンライト）に分けることにした。続きは [grok-pack-8.md](grok-pack-8.md)。** このパックは、1回目・2回目の昼の絵を作った記録として残す。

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

**小物を、3匹の大きさに合わせる。** 3匹はそれぞれ絵の幅の約4分の1〜3割で立つ。石は とろびより広く、シェルターは かすれより大きく、枝は おぼろが乗れる太さにする（12/13 本人「全体的にサイズが合わない」）。
寄りは絵の中で作り、アプリの寄りは約1.0倍に戻す。そのとき見出しと記録の札の間に見えるのは、絵の横 10〜90%・縦 11〜72%（`Stage.plate` の式で計算）。おぼろの頭は、この上端より下に収める。

| 場所 | 置くもの | アプリで重なるもの |
|---|---|---|
| 0–8% | 白い天井 | 上の帯（時計・見出し） |
| 8–60% | 左端から横 55% まで、床から天井までの大きな窓。外は高い階から見た高層マンションの上の方と、広い空。横 55% から右は、濃いウォルナットの棚の壁と、濃い緑のポトス・シダの幕 | — |
| 15% | 窓の左上（横 12〜45%）に細いワイヤーで吊った黒いレールと、3つのスポットライト（石・シェルター・枝へ向ける）。右上には置かない（おぼろの場所） | — |
| 31% | 右の壁から左へ伸びる太い枝（横 50% から右端まで）。上（縦 12〜31%・横 52〜88%）は空け、後ろは濃い緑だけ → **おぼろ** | — |
| 60–70% | カウンターの天板（明るいオーク）。前の縁が 70% | — |
| 天板の左 | 大きく平たいスレートの石（横 10〜48%、上面が縦 64%）。真上に黒いドームのヒートランプ（頭は横 28%・縦 40〜46%）→ **とろび** | — |
| 天板の右 | 大きなコルクのシェルター（横 60% から右端の外まで、縦 52〜65%）。その前と左（横 50〜85%）を空ける → **かすれ** | — |
| 70–100% | カウンターの前面（縦の板）。静かに | 記録の札・ボタン |

左右の端 10% は画面の幅で見切れる。そこには手前の大きな葉だけを置く。シェルターの右だけは見切れてよい（本人「ちょっとくらい見切れてていい」）。

---

## P1　昼の板

1. Grok で **新しいチャット** を開く。比率は **9:16**
2. 下の絵を保存して、添える（絵柄を揃えるためだけに添える。いまの板は添えない。添えると木の壁が残りやすい）
3. 下の枠をコピーして貼り、送る
4. 4枚のうち、下の「見るところ」を全部満たす1枚を選ぶ。満たすものが無ければ、同じプロンプトで作り直す
5. 選んだ1枚の共有リンクを送る

見るところ：動物・人・字が無い／石とシェルターが大きく、シェルターの右が絵の右端で切れている／枝が上から3割くらいの高さで、その上が空いている／枝とシェルターの後ろが濃い緑か濃い木／窓が大きく、外は高い階からの眺め／カウンターの天板が、絵の上から6〜7割の高さ

添える絵 → [actor-bearded-idle.png](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Video/actor-bearded-idle.png)

```
Background plate for a mobile game home screen, vertical 9:16, straight front view at eye level, NO characters. A modern, stylish reptile lounge-café inside a high-rise apartment on a bright sunny day, in exactly the drawing style of the attached image. Use the attached image ONLY for the drawing style – do not draw that animal or any animal.

CAMERA: very close to the counter. The stone, the lamp, the hide and the branch are big in the picture, and the room continues past every edge. The stone, the area in front of the hide and the top of the branch are three stages: the app adds a small character on each later, each about a quarter of the picture's width, so make each stage big enough for one.

LAYOUT (percent of the image, from the top and from the left):
- 0–8% from the top: a flat white ceiling. Keep it calm – the app's top bar covers it.
- back wall, 8–60% from the top: a HUGE floor-to-ceiling window with thin matte-black steel frames and slim mullions, from the left edge to about 55% of the width. Outside: we are on a very high floor, about the 40th floor – straight across we see only the UPPER floors and rooftops of other high-rise apartment towers, clean glass and white balconies, with lots of open clear blue sky and a few soft white clouds. No trees and no ground. Keep the towers simple, with few window lines. A generic city: no famous landmarks, no signs. Bright daylight pours in and falls on the counter as large hard-edged, window-shaped light patches.
- the rest of the back wall, from 55% of the width to the right edge: a dark-walnut shelf wall covered with a dense curtain of deep-green pothos, ferns and philodendron.
- at about 15% from the top, in the upper LEFT only (from about 12% to 45% of the width): a slim matte-black light rail hanging on two thin black cables in front of the window, with three small black spotlights angled toward the stone, the hide and the branch. No lights in the upper right.
- a THICK natural wood branch mounted on the right wall, running horizontally from about 50% of the width to the right edge, its top flat and wide at about 31% from the top – a high perch. Behind it, only dark-green leaves. Keep the space above it (from 12% to 31% from the top, from 52% to 88% of the width) completely empty.
- 60–70% from the top: the top surface of a long low counter in light oak, across the whole width; its front edge at about 70%.
  - on the LEFT: a big, wide, flat dark slate basking stone, from about 10% to 48% of the width, its top at about 64% from the top. Above it, a sleek matte-black dome heat lamp on a slim black arm, its head centered at about 28% of the width and 40–46% from the top. Keep the space between the lamp and the stone completely empty.
  - on the RIGHT: a big rounded cork-bark hide toward the back of the counter, from about 60% of the width to past the right edge and from 52% to 65% from the top, with its dark entrance facing the viewer. Keep a flat clear area in front of it and to its left, from about 50% to 85% of the width, completely empty.
- directly behind the hide and directly behind the branch, put DARK deep-green leaves or dark walnut – never the bright window – so that small white animals placed there later will stand out. The bright window and the blue sky sit behind the stone on the left.
- big plants: a monstera and a fiddle-leaf fig in matte white and terracotta pots stand at the far left and the far right, and their large leaves enter the picture from the left and right edges in the foreground.
- below 70% from the top: the front of the counter with calm vertical light-oak slats. Keep it calm – the app's buttons cover it.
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
- **大きさが合わない**（本人「全体的にサイズが合わない」）。石の幅がとろびと同じ、シェルターがかすれより小さい、枝がおぼろに対して細い。3匹の大きさは保ち、小物のほうを約2倍に描き直す（P1b）
- 1回目の絵をこの切り取りで使うと、画面で約2.1倍に伸びて線がぼける。カメラを寄せて描き直せば、アプリの寄りは約1.0倍・伸びは約1.5倍で済む（いまの板は約1.7倍）

## P1b　1回目の昼の絵を、寄せて描き直す（おすすめ）

本人（12/13）：「全体的にサイズが合わない」「このままだとクレスが見切れてしまう」
1回目の部屋・小物・絵柄はそのまま使い、カメラを寄せて、石・ランプ・シェルター・枝を3匹に見合う大きさに描き直す。割り付けは上の表と同じ。とろびの石とランプ（本人「いい感じ」）は、同じ物を大きくするだけ。

1. 下の絵（1回目の昼の絵）を保存する
2. Grok で **新しいチャット** を開き、保存した絵を添える（Grok の中で1回目の絵を開いて「編集」でもよい）。比率は **9:16**
3. 下の枠をコピーして貼り、送る
4. 見るところ：動物・人・字が無い／石とシェルターが1回目の約2倍に大きく、シェルターの右が絵の右端で切れている／枝が上から3割くらいの高さで、その上が空いていて、後ろが濃い緑／スポットライトが左上に吊ってある／窓の外は高い階からの眺めで、空が多い
5. 選んだ1枚の共有リンクを送る。P2 はこの絵から作る

カメラが寄らず、物が1回目と同じ大きさで出たら、同じプロンプトでもう一度送る。2回とも寄らなければ、P1 で一から作る（割り付けは同じ）。

添える絵 → [day-try1.jpg（1回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try1.jpg)

```
Redraw the attached picture as a new background plate for a mobile game home screen, vertical 9:16, straight front view at eye level, NO characters. Keep the same modern reptile lounge-café in a high-rise apartment on a bright sunny day, the same drawing style and colors, the same light-oak counter, the same flat dark slate stone, the same matte-black dome heat lamp, the same cork-bark hide and the same kinds of plants. Change only the camera, the sizes and the positions, as below.

CAMERA: move much closer to the counter. The stone, the lamp, the hide and the branch are drawn about twice as big as in the attached picture, and the room continues past every edge. The stone, the area in front of the hide and the top of the branch are three stages: the app adds a small character on each later, each about a quarter of the picture's width, so make each stage big enough for one.

LAYOUT (percent of the image, from the top and from the left):
- 0–8% from the top: the white ceiling. Keep it calm – the app's top bar covers it.
- back wall, 8–60% from the top: the huge floor-to-ceiling window with thin matte-black steel frames, from the left edge to about 55% of the width. Outside: we are now on a much higher floor, about the 40th floor – straight across we see only the UPPER floors and rooftops of the other high-rise apartment towers, with lots of open blue sky and a few soft white clouds. No trees and no ground. Keep the towers simple, with few window lines. No famous landmarks, no signs. Daylight falls on the counter as large hard-edged, window-shaped light patches.
- the rest of the back wall, from 55% of the width to the right edge: a dark-walnut shelf wall covered with a dense curtain of deep-green pothos, ferns and philodendron.
- at about 15% from the top, in the upper LEFT only (from about 12% to 45% of the width): the slim matte-black light rail, now hanging on two thin black cables in front of the window, with the three small black spotlights angled toward the stone, the hide and the branch. No lights in the upper right.
- the branch: a THICK natural wood branch mounted on the right wall, running horizontally from about 50% of the width to the right edge, its top flat and wide at about 31% from the top. Behind it, only dark-green leaves. Keep the space above it (from 12% to 31% from the top, from 52% to 88% of the width) completely empty.
- 60–70% from the top: the top surface of the light-oak counter, across the whole width; its front edge at about 70%.
  - on the LEFT: the flat dark slate stone, now big and wide – from about 10% to 48% of the width, its top at about 64% from the top. Above it, the matte-black dome heat lamp on its slim black arm, its head centered at about 28% of the width and 40–46% from the top. Keep the space between the lamp and the stone completely empty.
  - on the RIGHT: the rounded cork-bark hide, now big, toward the back of the counter – from about 60% of the width to past the right edge, and from 52% to 65% from the top – with its dark entrance facing the viewer. Keep a flat clear area in front of it and to its left, from about 50% to 85% of the width, completely empty.
- directly behind the hide and directly behind the branch, put DARK deep-green leaves or dark walnut – never the bright window – so that small white animals placed there later will stand out. The bright window and the blue sky sit behind the stone on the left.
- big monstera and fiddle-leaf fig leaves enter the picture from the left and right edges in the foreground.
- below 70% from the top: the front of the counter with calm vertical light-oak slats. Keep it calm – the app's buttons cover it.
Keep the window glass, the walls and the counter simple. No characters, no animals, no people, no text.

STYLE: exactly the drawing style of the attached picture – original hand-drawn Japanese mobile-game background art, crisp cel shading. Every shape has a clean outline drawn in a darker shade of its own color – never black, never dark brown. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Light is drawn as flat hard-edged shapes, never blurred. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO glossy 3D render. No text, no letters, no logo, no watermark, no border.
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
| P1b（または P1） | `Assets.xcassets/stage-day` | 寄り（`Stage.zoom`）を約1.0倍に戻す。立ち位置と大きさ（`Stage.spot`）を測り直す。画面での伸びは約1.5倍（いまの約1.7倍より小さい）なので、まず拡大の処理なしで入れて、実機で線を見る |
| P2 | `Assets.xcassets/stage-night` | P1 と重ねて、ずれを測る |
| P3 | `Resources/Video/stage-night.mp4` | 止め絵 `stage-night` は動画の最初のコマにする |
| P4 | `Resources/Video/stage-day.mp4` | 昼も動画の板にする（アプリ側を足す） |
| — | `Resources/Depth/stage-*-depth.png` | 奥行きを作り直す（`tools/stage-depth.py`）。足元の深さ（`StageDepth`）も |

パック6（みまもりの寄り動画 W1〜W6）は、この新しい板を入れてから作る。パック6の直リンクは同じ置き場を指すので、入れ替えると新しい板になる。
「切り株の家」「壁の丸太の枝」などの呼び名は、取り込みのときに新しい板に合わせて書き直す。

## どう作ったか

割り付けは、いまの板の頼み方（[grok-pack-5.md](grok-pack-5.md) の B・C）を土台に、アプリの切り取り（`Stage.plate`）から逆算して決めた。12/13 に、1回目の昼の絵へ3匹の立ち絵を重ね、アプリと同じ式で切り取った図を作って本人と見た。小物の大きさ・枝の高さ・スポットライトの位置は、その図から決め直した（寄り約1.0倍で、見出しと記録の札の間に見えるのは絵の横 10〜90%・縦 11〜72%）。
白い2匹の後ろを濃くするのは、参考動画のコマを見て決めた（[staging-reference.md](staging-reference.md)）。P1・P1b の今の割り付けは、まだ Grok で試していない。
