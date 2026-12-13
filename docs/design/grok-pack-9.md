# Grok パック9 — 舞台を全部パーツに分ける

2026-12-13 本人（2回目の昼の絵を切り貼りした、仮のはめ込みを見て）：「もう少しシェルターを工夫（もう少し大きく？）あと、レオパをもう少し左に配置」「クレスはもう少し下に配置するために、木は下の方か？」「フトアゴがライトにかかっているからライトを上のほうにしたい」「パーツ分けて、部屋、部屋の外の風景、バスクライト、およびステージ、シェルター、レオパが宿る木、スポットライト、観葉植物、全て分けよう。」

**使い方。** どれも **新しいチャット** で1つずつ作る。続けて作るのは3組だけ：R2 は R1 の絵から、O2 は O1 の絵から、B2 は B1 の絵から（同じチャットで「編集」）。動画 O3・O4 は、O1・O2 が決まってから。
プロンプトはどれも全文が1つの枠に入っている。枠ごとコピーして貼るだけで足りる（後ろに付け足すものは無い）。添える絵は、プロンプトのすぐ上の直リンクから開いて保存する。
できたら、気に入った1枚（1本）ごとに Grok の共有リンクを送る。抜く・並べる・大きさを決めるのは、こちらでやる。

| 記号 | パーツ | 元にする絵 |
|---|---|---|
| R1・R2 | 部屋（昼・夜）。物も植物も無い、空の部屋 | 2回目の昼の絵 → R1 |
| O1〜O4 | 窓の外（昼・夜・昼の動画・夜の動画） | 2回目の昼の絵（絵柄だけ） → O1 → O2 |
| S1 | スポットライト（天井のレール） | 2回目の昼の絵（絵柄だけ） |
| B1・B2 | バスクライト（点いている・消えている） | 2回目の昼の絵（絵柄だけ） → B1 |
| T1 | とろびのステージ（石） | 2回目の昼の絵（石をそのまま抜き出す） |
| H1 | かすれのシェルター | 2回目の昼の絵（絵柄だけ） |
| W1 | おぼろの木 | 2回目の昼の絵（絵柄だけ） |
| P1〜P3 | 観葉植物（垂れるポトス・大きいモンステラ・棚に置く小さい鉢4つ） | 2回目の昼の絵（絵柄だけ） |

## 全部分ける理由

- **置き場所と大きさが、アプリの数字になる。** 今回の4つ（シェルターを大きく・かすれを左へ・おぼろを下へ・ライトを上へ）は、描き直さずに数字で動く
- **1つずつ描き直せる。** 気に入らないパーツだけ、そのチャットでやり直せばよい
- **夜の絵は、部屋と窓の外だけ。** パーツは昼の1枚を、アプリが暗くする。バスクライトだけ、点いた形と消えた形の2枚
- **床の影は、アプリが描く**（平たい楕円）。だから、パーツには影を描かせない

**抜き色はマゼンタ（#FF00FF）。** パーツの背景と、部屋の窓ガラスをマゼンタ一色で塗ってもらい、こちらで抜く。緑は葉と混ざるので使わない。パーツそのものには、マゼンタやピンクを使わせない。抜けるかどうかは、まだ試していない。

## パーツの形をこう決めた

- **バスクライトは、天井から吊るす形。** 傘の高さはコードの長さで決まるので、とろびの頭の上のどこにでも置ける。コードの上の方はアプリが伸ばす
- **シェルターは、墨色の陶器のドーム。** 白いかすれが前に立つと映える（白い子には暗い背景。[art-direction.md](art-direction.md)）。石のステージと見分けがつくよう、丸く、なめらかにした。入口は大きく、上に苔とシダ
- **おぼろの木は、カウンターから立つ流木。** 枝の高さを数字で下げられる。根元はシェルターの後ろに隠れる。おぼろ（クレス）の止まり木として描く
- **観葉植物は3つに分ける。** 目立つ2つ（垂れるポトス・大きいモンステラ）は1鉢ずつ、棚に並べる小さい鉢は4つを1枚に。棚には、向きと大きさを変えて何度も置く

---

## R1　部屋・昼（2回目の絵から、物を全部どける）

1. 下の絵（2回目の昼の絵）を保存する
2. Grok で **新しいチャット** を開き、保存した絵を添える。比率は **9:16**
3. 下の枠をコピーして貼り、送る
4. 見るところ：植物・鉢・ランプ・石・シェルター・枝・天井のレールが無い／棚は空のまま残っている／窓ガラスの部分が全部マゼンタ一色／窓枠・カウンター・棚の位置が元の絵と同じ（交互に見比べる）
5. 窓がマゼンタにならなかった絵が気に入ったときは、その絵を開いて **「編集」** し、2つめの枠を送る
6. 選んだ1枚の共有リンクを送る。R2 はこの絵から作る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
Edit this image. Keep the drawing style, the camera and the room exactly the same: the ceiling, the walls, the big window with its black frames and mullions, the wooden counter with its slatted front, and the dark walnut shelf wall on the right with all of its shelves. Make the room completely EMPTY by removing all of these things, as if they were never there:
1) every plant, every leaf, every vine and every pot – on the shelves, on the counter, on the floor and beside the window;
2) the black lamp, the slate stone, the cork hide and the wooden branch;
3) the black light rail, its cables and its three spotlights.
The shelves stay, empty and clean. Where things are removed, continue the wall, the shelves and the counter naturally.
Fill all of the window glass – everything seen through the window: the sky, the clouds, the towers and the trees – with one flat, solid, pure magenta color (#FF00FF), with no texture, no shading and no reflections. Keep the black window frames and mullions.
No characters, no animals, no people, no text.
```

2つめの枠（窓だけマゼンタにする。5 のときだけ使う）：

```
Edit this image. Keep everything exactly the same. Change only this: fill all of the window glass – everything seen through the window: the sky, the clouds and the towers – with one flat, solid, pure magenta color (#FF00FF), with no texture, no shading and no reflections. Keep the black window frames and mullions. No characters, no animals, no people, no text.
```

---

## R2　部屋・夜（R1 の絵を夜にする）

1. R1 と **同じチャットで続ける**。R1 で選んだ絵を開いて **「編集」**
2. 下の枠をコピーして貼り、送る
3. 見るところ：窓ガラスがマゼンタのまま／窓枠・カウンター・棚の位置が R1 と同じ（交互に見比べる）／何も増えていない／光が固い形（ぼかし・光の輪が無い）
4. 選んだ1枚の共有リンクを送る

添える絵 → R1 で選んだ絵（Grok の中にある。まだリポジトリに無い）

```
Edit this image. Keep the camera, the layout, every outline and every position exactly the same. The magenta window glass does not change at all: it stays flat, solid, pure bright magenta (#FF00FF). The room stays empty: add nothing. Change only the time of day to a calm night inside the room:
1) the room is dim: the ceiling, the walls, the counter and the shelf wall become darker and cooler, with a thin cool-blue rim of moonlight on the edges that face the window;
2) a warm amber LED strip under each walnut shelf lights the shelf below it as one flat, hard-edged amber band;
3) cool blue moonlight from the window falls on the counter as large hard-edged, window-shaped patches.
No lamps, no lights hanging from the ceiling, no plants. No characters, no animals, no people, no text. Same drawing style: outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone, light as flat hard-edged shapes, NO soft gradients, NO glow, NO bokeh.
```

---

## O1　窓の外・昼

1. Grok で **新しいチャット** を開き、下の絵を添える（絵柄と街の感じを揃えるためだけ）。比率は **9:16**
2. 下の枠をコピーして貼り、送る
3. 見るところ：窓枠・部屋が無い／下半分にマンションの上の方、上半分が空／木と地面が無い／線と塗りが部屋と同じ型
4. 選んだ1枚の共有リンクを送る。O2 はこの絵から作る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
Background art for a mobile game, vertical 9:16, in exactly the drawing style of the attached image. Draw ONLY the city view outside its window: NO window, NO window frame, NO room, NO plants. Use the attached image only for the drawing style and for the kind of city.
The view from a very high floor, about the 40th floor, looking straight across a modern city on a bright sunny day. In the lower half of the picture: the UPPER floors and rooftops of several high-rise apartment towers, with clean glass and white balconies. The nearest tower stands on the right and is a little bigger; the others get smaller and paler toward the horizon. In the upper half: lots of open clear blue sky with a few soft white clouds. No trees and no ground. Keep the towers simple, with few window lines. A generic city: no famous landmarks, no signs.
STYLE: original hand-drawn Japanese mobile-game background art, crisp cel shading. Every shape has a clean outline drawn in a darker shade of its own color – never black. Flat colors with exactly one hard-edged shadow tone per area. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO glossy 3D render. No characters, no people, no birds, no text, no letters, no logo, no watermark, no border.
```

---

## O2　窓の外・夜（O1 の絵を夜にする）

1. O1 と **同じチャットで続ける**。O1 で選んだ絵を開いて **「編集」**
2. 下の枠をコピーして貼り、送る
3. 見るところ：マンションの形と位置が O1 と同じ／窓の灯りが小さく、平らな色
4. 選んだ1枚の共有リンクを送る。O4 はこの絵から作る

添える絵 → O1 で選んだ絵（Grok の中にある。まだリポジトリに無い）

```
Edit this image. Keep the camera, the towers, their shapes and their positions exactly the same. Change only the time to a calm night: a deep navy night sky with a thin crescent moon and a few small stars; the towers become dark blue silhouettes with many small flat lit windows in warm yellow and a few in cool white, and a small red aviation light on top of each tall tower. No characters, no people, no text. Same drawing style: outlines in a darker shade of each shape's own color, flat cel shading, hard-edged shapes, NO soft gradients, NO glow, NO bokeh.
```

---

## O3　窓の外・昼の動画（O1 が決まってから）

部屋は止め絵のまま、窓の外だけを動かす。

1. O1 で選んだ絵を開き、**「動画にする」**。長さ **6秒**
2. 下の枠をコピーして貼り、送る
3. カメラと建物が動かず、何も現れない1本を選ぶ。最初と最後のコマが同じに見えること
4. 共有リンクを送る

添える絵 → O1 で選んだ絵

```
Very subtle ambient loop of this sky view: soft white clouds drift slowly from left to right behind the towers. The towers do not move. Camera locked. No characters, no birds, no airplanes. Seamless loop. Keep the flat cel shading.
```

---

## O4　窓の外・夜の動画（O2 が決まってから）

1. O2 で選んだ絵を開き、**「動画にする」**。長さ **6秒**
2. 下の枠をコピーして貼り、送る
3. カメラと建物が動かず、何も現れない1本を選ぶ。最初と最後のコマが同じに見えること
4. 共有リンクを送る

添える絵 → O2 で選んだ絵

```
Very subtle ambient loop of this night view: a few of the small lit windows in the towers switch on and off slowly, the red aviation lights on top of the towers blink slowly, one tiny airplane light crosses the sky far away. The towers do not move. Camera locked. Seamless loop. Keep the flat cel shading.
```

---

## S1　スポットライト（天井のレール）

1. Grok で **新しいチャット** を開き、下の絵を添える（絵柄を揃えるためだけ）。比率は **16:9**
2. 下の枠をコピーして貼り、送る
3. 見るところ：背景がマゼンタ一色／レールが絵の横の真ん中3分の1ほど／ライトが3つで、消えている／光の筋が無い
4. 選んだ1枚の共有リンクを送る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
A single game sprite on a flat, solid, pure magenta background (#FF00FF), with no texture, no shadow and no floor. Horizontal 16:9. A slim matte-black ceiling light rail seen straight from the front, running horizontally across the middle of the picture, hanging from two thin black cables that go straight up to the top edge. The rail is small: it spans only the middle third of the picture's width. Three small modern black spotlights hang from the rail, evenly spaced and switched off: the left one points straight down, the middle one points down and to the right, the right one points to the right. Same drawing style as the attached image: clean outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone and one small hard highlight. Nothing else in the picture: no ceiling, no wall, no light beams, no text.
```

光の向きは、ライトの位置から見た3匹の場所に合わせた（左＝石、真ん中＝シェルター、右＝木）。見出しのすぐ下に置き、夜は光の筋をアプリが描く。

---

## B1　バスクライト・点いている

1. Grok で **新しいチャット** を開き、下の絵を添える（絵柄を揃えるためだけ）。比率は **9:16**
2. 下の枠をコピーして貼り、送る
3. 見るところ：背景がマゼンタ一色／黒い傘が1つ、まっすぐ吊るされている／コードが絵の上の端まで届いている／電球が平らな明るい色（ぼかし・光の輪・光の筋が無い）
4. 選んだ1枚の共有リンクを送る。B2 はこの絵から作る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
A single game prop sprite on a flat, solid, pure magenta background (#FF00FF) that fills the whole picture, with no texture, no gradient, no floor and no shadow. Vertical 9:16.
A modern reptile basking lamp that hangs from the ceiling, for a stylish plant-filled cafe: a wide matte-black metal dome shade with a short black socket on top, hanging on one thin straight black cable. The cable goes straight up and is cut off by the top edge of the picture; the dome hangs in the lower half of the picture, upright and perfectly still. Seen from the front and slightly from below, so the inside of the dome and the bulb are just visible. The lamp is ON: the bulb is bright warm yellow-white, drawn as one flat hard-edged shape, and the inside of the dome is lit warm orange.
Same drawing style as the attached picture: clean outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone and one small hard highlight. NO glow, NO light beam, NO halo, NO lens flare. Nothing else in the picture: no ceiling, no wall, no table, no animals, no text. No magenta or pink anywhere on the lamp.
```

---

## B2　バスクライト・消えている（B1 の絵から）

1. B1 と **同じチャットで続ける**。B1 で選んだ絵を開いて **「編集」**
2. 下の枠をコピーして貼り、送る
3. 見るところ：形・大きさ・位置が B1 と同じ（交互に見比べる）／電球が灰色で、傘の中が暗い
4. 選んだ1枚の共有リンクを送る

添える絵 → B1 で選んだ絵（Grok の中にある。まだリポジトリに無い）

```
Edit this image. Keep the lamp's shape, size, position, outline and the flat magenta background (#FF00FF) exactly the same. Change only this: the lamp is switched OFF – the bulb is pale grey and unlit, and the inside of the dome is dark grey. NO glow, NO light beam. Nothing else changes.
```

夜は B2 に替える。本物のフトアゴは夜は消灯して寝るため（[grok-pack-6.md](grok-pack-6.md) の動きの約束と揃える）。

---

## T1　とろびのステージ（石）

1. Grok で **新しいチャット** を開き、下の絵を添える。比率は **16:9**
2. 下の枠をコピーして貼り、送る
3. 見るところ：背景がマゼンタ一色／2回目の絵の石と同じ形と色／上の平らな面が見えている／影が無い
4. 選んだ1枚の共有リンクを送る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
A single game prop sprite on a flat, solid, pure magenta background (#FF00FF) that fills the whole picture, with no texture, no gradient, no floor and no cast shadow. Horizontal 16:9.
Draw ONLY the flat slate stone from the attached picture – the wide dark stone slab lying on the counter under the black lamp, on the left – alone, with the same shape, the same colors and the same drawing style. It is a wide, thick, flat slab of dark grey slate, roughly oval, with natural chipped edges and thin layer lines on its side. Seen from the front and slightly from above, at the same angle as in the attached picture, so the flat top surface shows as a wide oval. Nothing on top of it. The whole stone is inside the picture with magenta space all around it.
Clean outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone. NO soft gradients, NO glow. Nothing else in the picture: no counter, no lamp, no plants, no animals, no text. No magenta or pink anywhere on the stone.
```

---

## H1　かすれのシェルター

1. Grok で **新しいチャット** を開き、下の絵を添える（絵柄と角度を揃えるためだけ）。比率は **16:9**
2. 下の枠をコピーして貼り、送る
3. 見るところ：背景がマゼンタ一色／黒に近い墨色の、丸い陶器のドーム／入口が大きく、中が暗い／上に苔と小さいシダ／影が無い
4. 選んだ1枚の共有リンクを送る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
A single game prop sprite on a flat, solid, pure magenta background (#FF00FF) that fills the whole picture, with no texture, no gradient, no floor and no cast shadow. Horizontal 16:9.
A modern handmade ceramic cave hide for a small gecko, for a stylish plant-filled cafe: a low rounded dome, about one and a half times as wide as it is tall, with a matte deep charcoal-grey glaze like sumi ink and a few subtle darker speckles. A big round entrance at the front, a little left of center, about half as tall as the dome; the inside of the entrance is very dark. A small cushion of fresh green moss and one tiny fern grow on top. Seen from the front and slightly from above, at the same angle as the counter in the attached picture. The whole hide is inside the picture with magenta space all around it.
Same drawing style as the attached picture: clean outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone and one small hard highlight. NO soft gradients, NO glow. Nothing else in the picture: no counter, no stones, no animals, no text. No magenta or pink anywhere on the hide.
```

---

## W1　おぼろの木

1. Grok で **新しいチャット** を開き、下の絵を添える（絵柄と角度を揃えるためだけ）。比率は **9:16**
2. 下の枠をコピーして貼り、送る
3. 見るところ：背景がマゼンタ一色／幹が右寄りに立ち、絵の下の端で切れている／真ん中あたりから太い枝が左へほぼ水平に伸び、上が平ら／鉢と影が無い
4. 選んだ1枚の共有リンクを送る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
A single game prop sprite on a flat, solid, pure magenta background (#FF00FF) that fills the whole picture, with no texture, no gradient, no floor and no cast shadow. Vertical 9:16.
A natural driftwood perch tree for a crested gecko, for a stylish plant-filled cafe: one sturdy, smooth, warm dark-brown driftwood trunk stands on the right side and rises from the bottom edge of the picture. At about the middle of the picture, one long thick branch leaves the trunk and goes to the left, almost horizontal, with a fairly flat top wide enough for a small gecko to sit on. A few short thin twigs, a little green moss on the branch, and one small pothos vine with a few heart-shaped leaves winding around the trunk. The trunk is cut off by the bottom edge of the picture; everything else is inside the picture with magenta space around it. Seen from the front, at the same angle as the attached picture.
Same drawing style as the attached picture: clean outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone. NO soft gradients, NO glow. Nothing else in the picture: no pot, no counter, no animals, no text. No magenta or pink anywhere on the tree.
```

---

## P1　観葉植物・垂れるポトス

1. Grok で **新しいチャット** を開き、下の絵を添える（絵柄を揃えるためだけ）。比率は **9:16**
2. 下の枠をコピーして貼り、送る
3. 見るところ：背景がマゼンタ一色／白い鉢が上にあり、つるが下3分の1まで垂れている／棚・壁・吊り具が無い
4. 選んだ1枚の共有リンクを送る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
A single game prop sprite on a flat, solid, pure magenta background (#FF00FF) that fills the whole picture, with no texture, no gradient, no floor and no cast shadow. Vertical 9:16.
A lush golden pothos houseplant in a small round white ceramic pot, seen from the front. The pot sits near the top of the picture, and many long trailing vines with heart-shaped green leaves, some with light yellow streaks, hang down from it, gently curving, some longer and some shorter, the longest reaching the lower third of the picture. Everything is inside the picture with magenta space around it.
Same drawing style as the attached picture: clean outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone. NO soft gradients, NO glow. Nothing else in the picture: no shelf, no wall, no hook, no animals, no text. No magenta or pink anywhere on the plant or the pot.
```

---

## P2　観葉植物・大きいモンステラ

1. Grok で **新しいチャット** を開き、下の絵を添える（絵柄を揃えるためだけ）。比率は **9:16**
2. 下の枠をコピーして貼り、送る
3. 見るところ：背景がマゼンタ一色／大きな切れ込みの葉が広がっている／鉢が全部見えている／床と影が無い
4. 選んだ1枚の共有リンクを送る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
A single game prop sprite on a flat, solid, pure magenta background (#FF00FF) that fills the whole picture, with no texture, no gradient, no floor and no cast shadow. Vertical 9:16.
A large monstera deliciosa houseplant in a simple tall matte white ceramic pot, seen from the front and slightly from above. Big deep-green split leaves on long stems spread wide and high; the plant is about three times as tall as the pot. The whole plant and the whole pot are inside the picture with magenta space around them.
Same drawing style as the attached picture: clean outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone and one small hard highlight on some leaves. NO soft gradients, NO glow. Nothing else in the picture: no floor, no wall, no other plants, no animals, no text. No magenta or pink anywhere on the plant or the pot.
```

---

## P3　観葉植物・棚に置く小さい鉢4つ

1. Grok で **新しいチャット** を開き、下の絵を添える（絵柄を揃えるためだけ）。比率は **16:9**
2. 下の枠をコピーして貼り、送る
3. 見るところ：背景がマゼンタ一色／鉢が4つ、横に並び、互いに触れていない／棚と影が無い
4. 選んだ1枚の共有リンクを送る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
Four separate small houseplants in a row, as game prop sprites on a flat, solid, pure magenta background (#FF00FF) that fills the whole picture, with no texture, no gradient, no floor and no cast shadow. Horizontal 16:9. The four plants are about the same size, evenly spaced, and do NOT touch or overlap each other, with magenta space between them and around them. From left to right:
1) a bushy Boston fern in a terracotta pot;
2) a round-leaved pilea in a small white pot;
3) an upright snake plant in a charcoal-grey pot;
4) a small trailing ivy in a sage-green pot, its vines hanging over the rim.
All seen from the front and slightly from above, at the same angle as the shelves in the attached picture. Same drawing style as the attached picture: clean outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone. NO soft gradients, NO glow. Nothing else in the picture: no shelf, no table, no animals, no text. No magenta or pink anywhere on the plants or the pots.
```

---

## 取り込み（こちらでやる）

| 来るもの | 置き場 | やること |
|---|---|---|
| R1・R2 | `Assets.xcassets/stage-room-day`・`stage-room-night` | 窓ガラスのマゼンタを抜く（抜く道具を作る） |
| O1・O2 | `stage-outside-day`・`stage-outside-night` | 部屋の奥に置く。傾けたときの動きを、部屋より小さくする |
| O3・O4 | `Resources/Video/stage-outside-day.mp4`・`stage-outside-night.mp4` | 窓の外を動画にする（止め絵は動画の最初のコマ） |
| S1 | `stage-downlights` | 見出しのすぐ下に置く。夜は光の筋をアプリが描く |
| B1・B2 | `part-basklight-on`・`part-basklight-off` | コードを上へ伸ばす。夜は B2 |
| T1・H1・W1 | `part-basking-stone`・`part-shelter`・`part-perch-tree` | 置き場所と大きさを数字で持つ。床の影をアプリが描く |
| P1〜P3 | `part-plant-pothos`・`part-plant-monstera`・`part-plant-small-1`〜`4` | P3 は4つに切り分ける。棚と窓の横に並べる |
| — | `CafeStage.swift` | 重ねる順：窓の外 → 部屋 → 植物 → 木・シェルター・石・バスクライト → 3匹 → スポットライト。寄りは 1.15倍。夜はパーツに色をかけて暗くする |

**はじめの置き場**（本人の4つの指摘を数字にしたもの。パーツが届いたら、はめ込みを見て直す）

- かすれ：左へ約20pt
- シェルター：2回目の絵の約1.3倍
- おぼろ：止まり木の上を、縦42% から 46% へ（約40pt 下）
- バスクライト：傘の下の縁を、とろびの頭の約35pt 上に

パック8 の L1〜L7 は、このパックの R1・R2・O1〜O4・S1 に置き換えた（窓の外とスポットライトのプロンプトは、パック8 と同じ）。

## どう作ったか

2回目の昼の絵から天井のライトを切り出して見出しの下へ置き、枝を縦42%へ下げ、3匹を重ねて、寄り 1.15倍の画面にした（`app/tools/stage-preview.py` と同じ式で、切り貼りの仮の絵）。それを本人が見て、4つの指摘と「全部分ける」が出た。パーツの形（吊るすライト・陶器のシェルター・立つ流木・植物を3つに分ける）は、その4つを数字で動かせる形として、こちらで決めた。どのプロンプトも、まだ Grok で試していない。
